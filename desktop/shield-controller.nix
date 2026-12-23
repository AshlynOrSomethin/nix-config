{ pkgs, ... }:

let
  # Grabs the NVIDIA SHIELD controller (P2920, 0955:7214) and re-exposes it as
  # an Xbox 360 pad through uinput. See ./shield-xbox.py for the full mapping.
  shield-xbox = pkgs.writers.writePython3Bin "shield-xbox" {
    libraries = [ pkgs.python3Packages.evdev ];
    doCheck = false;
  } (builtins.readFile ./shield-xbox.py);
in
{
  # Provides /dev/uinput (loads the module at boot).
  hardware.uinput.enable = true;

  # Hide the raw SHIELD controller from unprivileged programs (Steam, games,
  # SDL). Only the root service below can open it; everything else sees just the
  # virtual Xbox pad, so nothing ends up with two copies of the controller.
  # Ordered at 71: after 70-uaccess adds the tag, before 73-seat-late turns it
  # into a user ACL (99-local.rules, i.e. extraRules, would be too late).
  services.udev.packages = [
    (pkgs.writeTextDir "lib/udev/rules.d/71-shield-controller-hide.rules" ''
      SUBSYSTEM=="input", KERNEL=="event[0-9]*|js[0-9]*", ATTRS{id/vendor}=="0955", ATTRS{id/product}=="7214", TAG-="uaccess"
    '')
  ];

  systemd.services.shield-xbox = {
    description = "Remap NVIDIA SHIELD controller to an Xbox 360 layout";
    wantedBy = [ "multi-user.target" ];
    after = [ "systemd-udevd.service" ];

    serviceConfig = {
      ExecStart = "${shield-xbox}/bin/shield-xbox";
      # The script waits for the controller itself, so this only restarts on crashes.
      Restart = "always";
      RestartSec = 2;

      # Needs root for /dev/uinput and the exclusive grab; lock down the rest.
      NoNewPrivileges = true;
      ProtectHome = true;
      ProtectSystem = "strict";
      PrivateTmp = true;
      ProtectKernelModules = true;
      ProtectControlGroups = true;
      RestrictNamespaces = true;
      LockPersonality = true;
    };
  };
}
