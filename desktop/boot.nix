{ config, pkgs, ... }:

let
  kernelPackages = pkgs.linuxPackages_cachyos-eac-bin;
  kernel = kernelPackages.kernel.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.kmod ];
    postInstall = (old.postInstall or "") + ''
      depmod -b "$out" ${kernelPackages.kernel.modDirVersion}
    '';
  });
  eacBootEntryCleanup = pkgs.writeShellScript "eac-boot-entry-cleanup" ''
    set -euo pipefail

    bootctl="${config.systemd.package}/bin/bootctl"
    esp="${config.boot.loader.efi.efiSysMountPoint}"

    current_entry="$(LC_ALL=C "$bootctl" --esp-path="$esp" status \
      | ${pkgs.gnused}/bin/sed -n 's/^[[:space:]]*Current Entry: //p')"
    if [ -z "$current_entry" ]; then
      echo "Unable to determine the active boot entry; refusing to prune entries" >&2
      exit 1
    fi

    eac_entry="$("$bootctl" --esp-path="$esp" list --json=short \
      | ${pkgs.jq}/bin/jq -er '
        [.[] | select((.title // "") | startswith("NixOS (eac)"))]
        | max_by(.version | tonumber)
        | .id
      ')"

    entries_to_remove="$("$bootctl" --esp-path="$esp" list --json=short \
      | ${pkgs.jq}/bin/jq -r '
        .[]
        | select(
          (.type == "type1" or .type == "type2")
          and ((.title // "") | startswith("NixOS (eac)") | not)
        )
        | .id
      ')"
    while IFS= read -r entry; do
      if [ -n "$entry" ] && [ "$entry" != "$current_entry" ]; then
        "$bootctl" --esp-path="$esp" unlink "$entry"
      fi
    done <<< "$entries_to_remove"

    "$bootctl" --esp-path="$esp" set-default "$eac_entry"
  '';
in
{
  environment.systemPackages = [
    pkgs.sbctl
    pkgs.linux_cachyos-eac-bin.enroll
  ];

  # The binary kernel ships modules without the index needed by NixOS initrds.
  boot.kernelPackages = kernelPackages.extend (_final: _prev: { inherit kernel; });
  boot.initrd.kernelModules = [ "amdgpu" ];

  services.bootvine.enable = true;
  services.bootvine.kmscon.enable = false;
  boot.consoleLogLevel = 3;
  boot.kernelParams = [
    "quiet"
    "rd.udev.log_level=3"
    "rd.systemd.show_status=auto"
  ];

  boot.loader.grub.enable = false;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.systemd-boot.extraInstallCommands = "${eacBootEntryCleanup}";

  systemd.services.eac-boot-entry-cleanup = {
    description = "Remove non-EAC systemd-boot entries";
    wantedBy = [ "multi-user.target" ];
    after = [ "local-fs.target" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = eacBootEntryCleanup;
    };
  };

  chaotic.cachyos-eac.enable = true;
  chaotic.cachyos-eac.service.enable = true;
}
