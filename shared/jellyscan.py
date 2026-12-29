#!/usr/bin/env python3
"""Trigger a Jellyfin library scan and stream verbose progress and discovered items."""

import argparse
import datetime as dt
import json
import os
import re
import socket
import sys
import time
import urllib.error
import urllib.parse
import urllib.request

DEFAULT_URL = "https://jellyfin.pulsar.ltd"
ITEM_TYPES = "Movie,Series,Season,Episode,Audio,MusicAlbum,Book"
ITEM_FIELDS = "Path,SeriesName,ParentIndexNumber,IndexNumber,ProductionYear"
COUNT_LABELS = [
    ("MovieCount", "Movies"),
    ("SeriesCount", "Series"),
    ("EpisodeCount", "Episodes"),
    ("AlbumCount", "Albums"),
    ("SongCount", "Songs"),
    ("BookCount", "Books"),
    ("MusicVideoCount", "Music Videos"),
    ("BoxSetCount", "Collections"),
]


class Style:
    def __init__(self, enabled: bool) -> None:
        self.enabled = enabled

    def wrap(self, code: str, text: str) -> str:
        return f"\033[{code}m{text}\033[0m" if self.enabled else text

    def bold(self, text: str) -> str:
        return self.wrap("1", text)

    def dim(self, text: str) -> str:
        return self.wrap("2", text)

    def green(self, text: str) -> str:
        return self.wrap("32", text)

    def cyan(self, text: str) -> str:
        return self.wrap("36", text)

    def yellow(self, text: str) -> str:
        return self.wrap("33", text)

    def red(self, text: str) -> str:
        return self.wrap("31", text)


def parse_jf_time(value: str | None) -> dt.datetime | None:
    if not value:
        return None
    s = value.strip()
    if s.endswith("Z"):
        s = s[:-1] + "+00:00"
    m = re.match(r"^(\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2})(\.(\d+))?(.*)$", s)
    if m:
        base, _, frac, tz = m.groups()
        if frac:
            frac = (frac + "000000")[:6]
            s = f"{base}.{frac}{tz}"
        else:
            s = f"{base}{tz}"
    try:
        parsed = dt.datetime.fromisoformat(s)
        if parsed.tzinfo is None:
            parsed = parsed.replace(tzinfo=dt.timezone.utc)
        return parsed.astimezone(dt.timezone.utc)
    except ValueError:
        return None


def load_api_key(explicit_key: str | None, key_file: str | None) -> str:
    if explicit_key:
        return explicit_key.strip()
    env_key = os.environ.get("JELLYFIN_API_KEY", "").strip()
    if env_key:
        return env_key
    path = key_file or os.environ.get("JELLYFIN_API_KEY_FILE", "")
    if path and os.path.isfile(path):
        with open(path, "r", encoding="utf-8") as handle:
            key = handle.read().strip()
        if key:
            return key
        sys.exit(
            f"Jellyfin API key file is empty: {path}\n"
            "Check `systemctl --user status sops-nix` or update secrets/jellyfin-api-key.yaml."
        )
    sys.exit(
        "No Jellyfin API key found. Set JELLYFIN_API_KEY, pass --api-key, "
        "or configure secrets/jellyfin-api-key.yaml via SOPS."
    )


class JellyfinClient:
    def __init__(self, base_url: str, api_key: str, timeout: float = 30.0) -> None:
        self.base_url = base_url.rstrip("/")
        self.timeout = timeout
        host = socket.gethostname()
        self.auth_header = (
            f'MediaBrowser Client="jellyscan", Device="{host}", '
            f'DeviceId="jellyscan-{host}", Version="1.0.0", Token="{api_key}"'
        )

    def request(
        self,
        method: str,
        path: str,
        params: dict[str, str | int | bool] | None = None,
    ):
        url = f"{self.base_url}{path}"
        if params:
            encoded = urllib.parse.urlencode(
                {k: ("true" if v is True else "false" if v is False else str(v)) for k, v in params.items()}
            )
            url = f"{url}?{encoded}"
        req = urllib.request.Request(
            url,
            method=method,
            headers={
                "Authorization": self.auth_header,
                "User-Agent": "jellyscan/1.0",
                "Accept": "application/json",
            },
        )
        try:
            with urllib.request.urlopen(req, timeout=self.timeout) as resp:
                raw = resp.read()
                if not raw:
                    return None
                return json.loads(raw.decode("utf-8"))
        except urllib.error.HTTPError as exc:
            body = exc.read().decode("utf-8", errors="replace").strip()
            if exc.code in (401, 403):
                sys.exit(
                    f"Authentication failed ({exc.code}) against {self.base_url}: "
                    "verify your Jellyfin API key in secrets/jellyfin-api-key.yaml."
                )
            raise RuntimeError(f"HTTP {exc.code} {method} {path}: {body or exc.reason}") from exc
        except urllib.error.URLError as exc:
            raise RuntimeError(f"Failed to reach {self.base_url}: {exc.reason}") from exc

    def public_info(self) -> dict:
        return self.request("GET", "/System/Info/Public") or {}

    def libraries(self) -> list[dict]:
        media_folders = (self.request("GET", "/Library/MediaFolders") or {}).get("Items", [])
        locations_by_name: dict[str, list[str]] = {}
        try:
            for vf in self.request("GET", "/Library/VirtualFolders") or []:
                name = vf.get("Name")
                if name:
                    locations_by_name[name] = vf.get("Locations") or []
        except RuntimeError:
            pass

        result = []
        for folder in media_folders:
            name = folder.get("Name", "<unnamed>")
            result.append(
                {
                    "Id": folder.get("Id", ""),
                    "Name": name,
                    "CollectionType": folder.get("CollectionType") or "mixed",
                    "Locations": locations_by_name.get(name, []),
                }
            )
        return result

    def item_counts(self) -> dict:
        return self.request("GET", "/Items/Counts") or {}

    def scheduled_tasks(self) -> list[dict]:
        return self.request("GET", "/ScheduledTasks") or []

    def refresh_task(self) -> dict | None:
        tasks = self.scheduled_tasks()
        for task in tasks:
            if task.get("Key") == "RefreshLibrary":
                return task
        for task in tasks:
            if task.get("Name") == "Scan Media Library":
                return task
        return None

    def start_task(self, task_id: str) -> None:
        self.request("POST", f"/ScheduledTasks/Running/{urllib.parse.quote(task_id)}")

    def refresh_all(self) -> None:
        self.request("POST", "/Library/Refresh")

    def refresh_item(self, item_id: str, replace_metadata: bool, replace_images: bool) -> None:
        mode = "FullRefresh" if (replace_metadata or replace_images) else "Default"
        self.request(
            "POST",
            f"/Items/{urllib.parse.quote(item_id)}/Refresh",
            params={
                "Recursive": True,
                "MetadataRefreshMode": mode,
                "ImageRefreshMode": mode,
                "ReplaceAllMetadata": replace_metadata,
                "ReplaceAllImages": replace_images,
            },
        )

    def all_items(self, parent_ids: list[str] | None = None) -> dict[str, dict]:
        targets = parent_ids if parent_ids else [None]
        items: dict[str, dict] = {}
        page_size = 500
        for parent_id in targets:
            start_index = 0
            while True:
                params: dict[str, str | int | bool] = {
                    "Recursive": True,
                    "IncludeItemTypes": ITEM_TYPES,
                    "Limit": page_size,
                    "StartIndex": start_index,
                    "Fields": ITEM_FIELDS,
                    "EnableImages": False,
                    "EnableUserData": False,
                }
                if parent_id:
                    params["ParentId"] = parent_id
                data = self.request("GET", "/Items", params=params) or {}
                batch = data.get("Items", [])
                for item in batch:
                    item_id = item.get("Id")
                    if item_id:
                        items[item_id] = item
                total = data.get("TotalRecordCount", 0)
                start_index += len(batch)
                if not batch or start_index >= total or len(batch) < page_size:
                    break
        return items

    def activity_entries(self, min_date: dt.datetime | None = None, limit: int = 50) -> list[dict]:
        params: dict[str, str | int | bool] = {"Limit": limit}
        if min_date is not None:
            params["MinDate"] = min_date.strftime("%Y-%m-%dT%H:%M:%SZ")
        data = self.request("GET", "/System/ActivityLog/Entries", params=params) or {}
        return data.get("Items", [])


def item_label(item: dict) -> str:
    item_type = item.get("Type", "Item")
    name = item.get("Name", "<unnamed>")
    year = item.get("ProductionYear")

    if item_type == "Episode":
        series = item.get("SeriesName") or ""
        season = item.get("ParentIndexNumber")
        ep_num = item.get("IndexNumber")
        if season is not None and ep_num is not None:
            return f"{series} S{season:02d}E{ep_num:02d} - {name}".strip()
        return f"{series} - {name}" if series else name
    if item_type == "Season":
        series = item.get("SeriesName") or ""
        return f"{series} - {name}" if series else name
    if year and item_type in ("Movie", "Series"):
        return f"{name} ({year})"
    return name


def sort_key(item: dict) -> tuple:
    return (
        item.get("Type", ""),
        item.get("SeriesName") or item.get("Name") or "",
        item.get("ParentIndexNumber") if item.get("ParentIndexNumber") is not None else -1,
        item.get("IndexNumber") if item.get("IndexNumber") is not None else -1,
        item.get("Name") or "",
    )


def format_item_event(symbol: str, item: dict, style: Style, show_paths: bool, detail: str | None = None) -> str:
    item_type = item.get("Type", "Item")
    badge = style.cyan(f"[{item_type}]")
    if symbol == "+":
        sym = style.green("+")
    elif symbol == "-":
        sym = style.red("-")
    else:
        sym = style.yellow("~")

    line = f"  {sym} {badge} {item_label(item)}"
    if detail:
        line += f"  {style.dim(detail)}"
    elif show_paths and item.get("Path"):
        line += f"  {style.dim(item['Path'])}"
    return line


def format_duration(seconds: float) -> str:
    if seconds < 60:
        return f"{seconds:.1f}s"
    mins, secs = divmod(int(seconds), 60)
    return f"{mins}m {secs:02d}s"


def resolve_libraries(client: JellyfinClient, requested: list[str]) -> list[dict]:
    folders = client.libraries()
    resolved = []
    for query in requested:
        q = query.strip().lower()
        exact = [f for f in folders if (f.get("Name") or "").lower() == q]
        matches = exact or [f for f in folders if q in (f.get("Name") or "").lower()]
        if not matches:
            available = ", ".join(f.get("Name", "?") for f in folders) or "(none)"
            sys.exit(f"Library not found: {query!r}. Available libraries: {available}")
        if len(matches) > 1:
            names = ", ".join(f.get("Name", "?") for f in matches)
            sys.exit(f"Library query {query!r} is ambiguous: {names}")
        resolved.append(matches[0])
    return resolved


def print_libraries(client: JellyfinClient, style: Style) -> None:
    folders = client.libraries()
    if not folders:
        print("No libraries configured.")
        return
    print(style.bold("Jellyfin Libraries:"))
    for folder in folders:
        name = folder["Name"]
        ctype = folder["CollectionType"]
        item_id = folder["Id"]
        locs = ", ".join(folder["Locations"])
        print(f"  - {style.cyan(name)} ({ctype}) {style.dim(item_id)}")
        if locs:
            print(f"      {style.dim(locs)}")


def print_summary(
    style: Style,
    elapsed: float,
    status: str,
    before_counts: dict,
    after_counts: dict,
    added_count: int,
    updated_count: int,
    removed_count: int,
    error_message: str | None = None,
) -> None:
    print()
    status_fmt = style.green(status) if status.lower() == "completed" else style.yellow(status)
    parts = [f"{added_count} added"]
    if updated_count:
        parts.append(f"{updated_count} moved/renamed")
    if removed_count:
        parts.append(f"{removed_count} removed")
    print(f"{style.bold('Scan finished:')} {status_fmt} in {format_duration(elapsed)} ({', '.join(parts)})")
    if error_message:
        print(style.red(f"Error: {error_message}"))

    deltas = []
    for key, label in COUNT_LABELS:
        before = before_counts.get(key)
        after = after_counts.get(key)
        if before is None or after is None:
            continue
        diff = after - before
        if diff != 0 or after > 0:
            sign = f"+{diff}" if diff > 0 else str(diff)
            delta_txt = style.green(f"({sign})") if diff > 0 else (style.yellow(f"({sign})") if diff < 0 else style.dim("(+0)"))
            deltas.append(f"  {label:<14} {before} -> {after} {delta_txt}")
    if deltas:
        print(style.bold("Library counts:"))
        for line in deltas:
            print(line)


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="jellyscan",
        description="Trigger a Jellyfin library scan and stream verbose progress and newly found items.",
    )
    parser.add_argument(
        "-l",
        "--library",
        action="append",
        default=[],
        help="Scan only the named library (repeatable, case-insensitive). Default: scan all libraries.",
    )
    parser.add_argument("--list", action="store_true", help="List available Jellyfin libraries and exit.")
    parser.add_argument("--url", default=os.environ.get("JELLYFIN_URL", DEFAULT_URL), help=f"Jellyfin base URL (default: {DEFAULT_URL}).")
    parser.add_argument("--api-key", help="Jellyfin API key (overrides JELLYFIN_API_KEY and SOPS secret).")
    parser.add_argument("--api-key-file", help="Path to a file containing the Jellyfin API key.")
    parser.add_argument("--interval", type=float, default=1.0, help="Polling interval in seconds (default: 1.0).")
    parser.add_argument("--settle", type=float, default=6.0, help="Seconds of quiet after targeted --library refresh when global task stays idle (default: 6.0).")
    parser.add_argument("--replace-metadata", action="store_true", help="Force metadata replacement (with --library).")
    parser.add_argument("--replace-images", action="store_true", help="Force image replacement (with --library).")
    parser.add_argument("--no-wait", action="store_true", help="Trigger the scan and exit without waiting.")
    parser.add_argument("--no-paths", action="store_true", help="Omit filesystem paths from item output.")
    parser.add_argument("-q", "--quiet", action="store_true", help="Hide individual discovered items; show progress and summary only.")
    return parser


def main() -> int:
    parser = build_parser()
    args = parser.parse_args()
    style = Style(enabled=sys.stdout.isatty() and not os.environ.get("NO_COLOR"))

    api_key = load_api_key(args.api_key, args.api_key_file)
    client = JellyfinClient(args.url, api_key)

    try:
        info = client.public_info()
    except RuntimeError as exc:
        sys.exit(str(exc))

    server_name = info.get("ServerName", "Jellyfin")
    version = info.get("Version", "unknown")
    print(f"{style.bold('Connected:')} {server_name} (Jellyfin {version}) at {client.base_url}")

    if args.list:
        print_libraries(client, style)
        return 0

    selected_libraries: list[dict] = []
    parent_ids: list[str] | None = None
    if args.library:
        selected_libraries = resolve_libraries(client, args.library)
        parent_ids = [lib["Id"] for lib in selected_libraries if lib.get("Id")]

    before_counts = {}
    try:
        before_counts = client.item_counts()
    except RuntimeError:
        pass

    before_items: dict[str, dict] = {}
    try:
        before_items = client.all_items(parent_ids=parent_ids)
    except RuntimeError as exc:
        print(style.yellow(f"Warning: could not snapshot existing items ({exc})"), file=sys.stderr)

    known_items: dict[str, dict] = dict(before_items)

    seen_activity_ids: set[int] = set()
    scan_start_utc = dt.datetime.now(dt.timezone.utc)
    cutoff_utc = scan_start_utc - dt.timedelta(seconds=5)
    try:
        for entry in client.activity_entries(limit=20):
            if entry.get("Id") is not None:
                seen_activity_ids.add(entry["Id"])
    except RuntimeError:
        pass

    task = None
    try:
        task = client.refresh_task()
    except RuntimeError:
        pass

    prev_end_utc = parse_jf_time((task or {}).get("LastExecutionResult", {}).get("EndTimeUtc"))

    if selected_libraries:
        names = ", ".join(lib["Name"] for lib in selected_libraries)
        print(f"{style.bold('Triggering library scan:')} {names}")
        for lib in selected_libraries:
            client.refresh_item(lib["Id"], args.replace_metadata, args.replace_images)
    else:
        if task and task.get("State") == "Running":
            print(style.yellow("A library scan is already running; attaching to progress..."))
        elif task and task.get("Id"):
            print(f"{style.bold('Triggering full library scan')} (task: {task.get('Name', 'Scan Media Library')})...")
            client.start_task(task["Id"])
        else:
            print(f"{style.bold('Triggering full library scan')}...")
            client.refresh_all()

    if args.no_wait:
        print("Scan triggered (--no-wait).")
        return 0

    start_mono = time.monotonic()
    last_activity_mono = start_mono
    saw_running = bool(task and task.get("State") == "Running")
    last_progress_line = None
    added_count = 0
    updated_count = 0
    final_status = "Completed"
    error_message = None
    latest_items: dict[str, dict] = dict(before_items)

    def diff_and_report() -> bool:
        nonlocal added_count, updated_count, latest_items
        try:
            current = client.all_items(parent_ids=parent_ids)
        except RuntimeError:
            return False
        latest_items = current
        changed = False

        new_items = [item for item_id, item in current.items() if item_id not in known_items]
        if new_items:
            changed = True
            new_items.sort(key=sort_key)
            for item in new_items:
                known_items[item["Id"]] = item
                added_count += 1
                if not args.quiet:
                    print(format_item_event("+", item, style, show_paths=not args.no_paths), flush=True)

        moved_items = []
        for item_id, item in current.items():
            prev = known_items.get(item_id)
            if prev is not None and prev.get("Path") and item.get("Path") and prev.get("Path") != item.get("Path"):
                moved_items.append((prev["Path"], item))
                known_items[item_id] = item
        if moved_items:
            changed = True
            moved_items.sort(key=lambda pair: sort_key(pair[1]))
            for old_path, item in moved_items:
                updated_count += 1
                if not args.quiet:
                    detail = f"{old_path} -> {item['Path']}" if not args.no_paths else None
                    print(format_item_event("~", item, style, show_paths=not args.no_paths, detail=detail), flush=True)

        return changed

    try:
        while True:
            time.sleep(max(0.2, args.interval))
            elapsed = time.monotonic() - start_mono

            if diff_and_report():
                last_activity_mono = time.monotonic()

            try:
                entries = client.activity_entries(min_date=cutoff_utc, limit=30)
            except RuntimeError:
                entries = []
            for entry in reversed(entries):
                eid = entry.get("Id")
                if eid is not None and eid in seen_activity_ids:
                    continue
                if eid is not None:
                    seen_activity_ids.add(eid)
                severity = entry.get("Severity", "")
                msg = entry.get("Name") or entry.get("ShortOverview") or ""
                if msg and (severity in ("Error", "Warning") or "scan" in msg.lower() or "library" in msg.lower()):
                    tag = style.red(f"[{severity}]") if severity == "Error" else style.yellow(f"[{severity or 'Log'}]")
                    print(f"  {tag} {msg}", flush=True)

            current_task = None
            try:
                current_task = client.refresh_task()
            except RuntimeError:
                pass

            if current_task:
                state = current_task.get("State", "Idle")
                pct = current_task.get("CurrentProgressPercentage")
                if state == "Running":
                    saw_running = True
                    last_activity_mono = time.monotonic()
                    pct_str = f"{pct:5.1f}%" if isinstance(pct, (int, float)) else "  ...%"
                    progress_line = f"[{pct_str}] Scanning media library... ({format_duration(elapsed)})"
                    if progress_line != last_progress_line:
                        print(style.dim(progress_line), flush=True)
                        last_progress_line = progress_line
                    continue

                last_res = current_task.get("LastExecutionResult") or {}
                end_utc = parse_jf_time(last_res.get("EndTimeUtc"))
                completed_new_run = end_utc is not None and (
                    (prev_end_utc is None and end_utc >= cutoff_utc)
                    or (prev_end_utc is not None and end_utc > prev_end_utc)
                )

                if saw_running or (not selected_libraries and completed_new_run):
                    final_status = last_res.get("Status") or "Completed"
                    error_message = last_res.get("ErrorMessage")
                    break

            if selected_libraries:
                if not saw_running and (time.monotonic() - last_activity_mono) >= args.settle:
                    break
            elif elapsed >= 15.0 and not saw_running:
                break
    except KeyboardInterrupt:
        print(style.yellow("\nInterrupted (scan continues on the Jellyfin server)."))
        final_status = "Interrupted"

    diff_and_report()

    removed_items = [item for item_id, item in before_items.items() if item_id not in latest_items]
    removed_items.sort(key=sort_key)
    if removed_items and not args.quiet:
        for item in removed_items:
            print(format_item_event("-", item, style, show_paths=not args.no_paths), flush=True)

    after_counts = {}
    try:
        after_counts = client.item_counts()
    except RuntimeError:
        pass

    print_summary(
        style=style,
        elapsed=time.monotonic() - start_mono,
        status=final_status,
        before_counts=before_counts,
        after_counts=after_counts,
        added_count=added_count,
        updated_count=updated_count,
        removed_count=len(removed_items),
        error_message=error_message,
    )
    return 0 if final_status in ("Completed", "Interrupted") else 1


if __name__ == "__main__":
    raise SystemExit(main())
