"""Present an NVIDIA SHIELD controller (2017, P2920, 0955:7214) as an Xbox 360 pad.

The physical controller is grabbed exclusively and every control is translated
onto a virtual "Microsoft X-Box 360 pad" (045e:028e) created through uinput:

  face buttons / bumpers / stick clicks / Back / Start / Home  -> same Xbox buttons
  NVIDIA button                                                -> KEY_RECORD (Xbox "Share")
  analog triggers (16-bit)                                     -> ABS_Z / ABS_RZ (8-bit)
  sticks (unsigned 16-bit)                                     -> signed 16-bit
  rumble (FF_RUMBLE)                                           -> forwarded to the SHIELD haptics device
  volume slider / play-pause                                   -> separate virtual media keyboard

The service waits for the controller, so it handles hot-plug and reconnects.
"""

import asyncio
import contextlib
import sys
import time

from evdev import AbsInfo, InputDevice, UInput, ecodes as e, ff, list_devices

SHIELD_VENDOR = 0x0955
SHIELD_PRODUCT = 0x7214
MEDIA_PRODUCT = 0x72FF  # id of our virtual media-keys device (must differ)
POLL_SECONDS = 2.0

# Shield evdev button -> Xbox 360 (xpad) button
BUTTON_MAP = {
    e.BTN_SOUTH: e.BTN_A,
    e.BTN_EAST: e.BTN_B,
    e.BTN_NORTH: e.BTN_X,  # BTN_NORTH == BTN_X, BTN_WEST == BTN_Y in evdev
    e.BTN_WEST: e.BTN_Y,
    e.BTN_TL: e.BTN_TL,
    e.BTN_TR: e.BTN_TR,
    e.BTN_THUMBL: e.BTN_THUMBL,
    e.BTN_THUMBR: e.BTN_THUMBR,
    e.BTN_SELECT: e.BTN_SELECT,  # Back
    e.BTN_START: e.BTN_START,
    e.BTN_MODE: e.BTN_MODE,  # Home -> Xbox guide
    e.BTN_Z: e.KEY_RECORD,  # NVIDIA button -> Share
}

MEDIA_KEYS = (e.KEY_VOLUMEUP, e.KEY_VOLUMEDOWN, e.KEY_PLAYPAUSE)

# Shield axis -> (Xbox axis, kind)
AXIS_MAP = {
    e.ABS_X: (e.ABS_X, "stick"),
    e.ABS_Y: (e.ABS_Y, "stick"),
    e.ABS_Z: (e.ABS_RX, "stick"),  # right stick X
    e.ABS_RZ: (e.ABS_RY, "stick"),  # right stick Y
    e.ABS_RX: (e.ABS_Z, "trigger"),  # left trigger
    e.ABS_RY: (e.ABS_RZ, "trigger"),  # right trigger
    e.ABS_HAT0X: (e.ABS_HAT0X, "hat"),
    e.ABS_HAT0Y: (e.ABS_HAT0Y, "hat"),
}
# ABS_BRAKE / ABS_GAS duplicate the trigger axes and are ignored.

STICK = AbsInfo(0, -32768, 32767, 16, 128, 0)
TRIGGER = AbsInfo(0, 0, 255, 0, 0, 0)
HAT = AbsInfo(0, -1, 1, 0, 0, 0)

XBOX_CAPS = {
    e.EV_KEY: [
        e.BTN_A, e.BTN_B, e.BTN_X, e.BTN_Y, e.BTN_TL, e.BTN_TR,
        e.BTN_SELECT, e.BTN_START, e.BTN_MODE, e.BTN_THUMBL, e.BTN_THUMBR,
        e.KEY_RECORD,
    ],
    e.EV_ABS: [
        (e.ABS_X, STICK), (e.ABS_Y, STICK),
        (e.ABS_RX, STICK), (e.ABS_RY, STICK),
        (e.ABS_Z, TRIGGER), (e.ABS_RZ, TRIGGER),
        (e.ABS_HAT0X, HAT), (e.ABS_HAT0Y, HAT),
    ],
    e.EV_FF: [e.FF_RUMBLE],
}


def log(message):
    print(message, flush=True)


def find_devices():
    """Return (gamepad, haptics) for the Shield, or (None, None)."""
    gamepad = haptics = None
    for path in list_devices():
        try:
            dev = InputDevice(path)
        except OSError:
            continue
        keep = False
        if dev.info.vendor == SHIELD_VENDOR and dev.info.product == SHIELD_PRODUCT:
            caps = dev.capabilities()
            if e.EV_ABS in caps and gamepad is None:
                gamepad, keep = dev, True
            elif e.EV_FF in caps and e.EV_ABS not in caps and haptics is None:
                haptics, keep = dev, True
        if not keep:
            dev.close()
    return gamepad, haptics


def scale_axis(kind, value):
    if kind == "stick":
        return max(-32768, min(32767, value - 32768))
    if kind == "trigger":
        return max(0, min(255, value >> 8))
    return value


async def pump_input(src, pad, media):
    async for ev in src.async_read_loop():
        if ev.type == e.EV_SYN:
            if ev.code == e.SYN_REPORT:
                pad.syn()
                media.syn()
        elif ev.type == e.EV_KEY:
            if ev.code in BUTTON_MAP:
                pad.write(e.EV_KEY, BUTTON_MAP[ev.code], ev.value)
            elif ev.code in MEDIA_KEYS:
                media.write(e.EV_KEY, ev.code, ev.value)
        elif ev.type == e.EV_ABS and ev.code in AXIS_MAP:
            axis, kind = AXIS_MAP[ev.code]
            pad.write(e.EV_ABS, axis, scale_axis(kind, ev.value))


async def pump_rumble(pad, haptics):
    """Forward rumble effects from the virtual pad to the Shield haptics device.

    Without a haptics device the FF requests are still answered (and dropped) so
    games never block waiting on the virtual pad.
    """
    effects = {}  # virtual effect id -> real effect id

    def translate(effect_id, upload_effect):
        rumble = upload_effect.u.ff_rumble_effect
        return ff.Effect(
            e.FF_RUMBLE,
            effects.get(effect_id, -1),
            0,
            ff.Trigger(0, 0),
            ff.Replay(upload_effect.replay.length, upload_effect.replay.delay),
            ff.EffectType(
                ff_rumble_effect=ff.Rumble(
                    strong_magnitude=rumble.strong_magnitude,
                    weak_magnitude=rumble.weak_magnitude,
                )
            ),
        )

    async for ev in pad.async_read_loop():
        if ev.type == e.EV_UINPUT:
            if ev.code == e.UI_FF_UPLOAD:
                upload = pad.begin_upload(ev.value)
                upload.retval = 0
                if haptics is not None:
                    try:
                        real_id = haptics.upload_effect(translate(upload.effect_id, upload.effect))
                        effects[upload.effect_id] = real_id
                    except OSError as exc:
                        log(f"rumble upload failed: {exc}")
                        upload.retval = -5
                pad.end_upload(upload)
            elif ev.code == e.UI_FF_ERASE:
                erase = pad.begin_erase(ev.value)
                erase.retval = 0
                real_id = effects.pop(erase.effect_id, None)
                if real_id is not None and haptics is not None:
                    with contextlib.suppress(OSError):
                        haptics.erase_effect(real_id)
                pad.end_erase(erase)
        elif ev.type == e.EV_FF and haptics is not None:
            if ev.code == e.FF_GAIN:
                haptics.write(e.EV_FF, e.FF_GAIN, ev.value)
            elif ev.code in effects:
                haptics.write(e.EV_FF, effects[ev.code], ev.value)


async def run_session(src, haptics):
    # Grab first: if another program already holds the controller this fails
    # with EBUSY before any virtual device exists (no flapping pads).
    src.grab()
    pad = media = None
    try:
        pad = UInput(
            XBOX_CAPS,
            name="Microsoft X-Box 360 pad",
            vendor=0x045E,
            product=0x028E,
            version=0x0114,
            bustype=e.BUS_USB,
        )
        # Deliberately NOT 0955:7214: the udev rule hiding the real controller
        # from unprivileged programs matches that id, and the media keys must
        # stay usable by the desktop session.
        media = UInput(
            {e.EV_KEY: list(MEDIA_KEYS)},
            name="SHIELD Controller Media Keys",
            vendor=SHIELD_VENDOR,
            product=MEDIA_PRODUCT,
            bustype=e.BUS_USB,
        )
        log(f"remapping {src.name} ({src.path}) -> Xbox 360 pad ({pad.device.path})")
        tasks = [
            asyncio.ensure_future(pump_input(src, pad, media)),
            asyncio.ensure_future(pump_rumble(pad, haptics)),
        ]
        try:
            # The first task to finish (device unplugged) ends the session.
            done, _ = await asyncio.wait(tasks, return_when=asyncio.FIRST_COMPLETED)
            for task in done:
                task.result()
        finally:
            for task in tasks:
                task.cancel()
    finally:
        with contextlib.suppress(OSError):
            src.ungrab()
        if pad is not None:
            pad.close()
        if media is not None:
            media.close()


def main():
    while True:
        gamepad, haptics = find_devices()
        if gamepad is None:
            time.sleep(POLL_SECONDS)
            continue
        try:
            asyncio.run(run_session(gamepad, haptics))
        except OSError as exc:
            log(f"controller session ended: {exc}")
        finally:
            gamepad.close()
            if haptics is not None:
                haptics.close()
        time.sleep(POLL_SECONDS)


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
