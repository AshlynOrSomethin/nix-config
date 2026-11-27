{ lib, pkgs, ... }:

{
  environment.systemPackages = [ pkgs.sbctl ];

  boot.initrd.kernelModules = [ "amdgpu" ];

  # The ASUS doesn't show up as connected when amdgpu first probes it in the initrd, so
  # the boot console (and bootvine) skipped it until the display manager started.
  # Force the connector on and give it the monitor's own EDID (copied from sysfs) so
  # the kernel doesn't need to read it from the monitor. The EDID is copied into the initrd.
  hardware.display = {
    edid.packages = [
      (pkgs.runCommand "edid-asus-vg27v" { } ''
        install -Dm444 ${./edid/asus-vg27v.bin} $out/lib/firmware/edid/asus-vg27v.bin
      '')
    ];
    outputs."HDMI-A-1" = {
      edid = "asus-vg27v.bin";
      mode = "e";
    };
    # The boot console uses the smallest screen on the GPU, and the 1280x1024
    # ViewSonic would shrink bootvine on the ASUS and Dell. Keep it off during boot...
    outputs."DVI-D-1".mode = "d";
  };

  # ...and turn it back on just before the display manager starts. Writing "detect"
  # clears the kernel's forced-off state. Stopping this at shutdown turns it off again,
  # so the shutdown bootvine is also full 1080p.
  systemd.services.restore-dvi-output = {
    description = "Re-enable the DVI monitor after the boot console";
    wantedBy = [ "multi-user.target" ];
    before = [ "display-manager.service" "greetd.service" ];
    # Restarting would black out the DVI monitor in a running session.
    restartIfChanged = false;
    serviceConfig = {
      Type = "oneshot";
      RemainAfterExit = true;
      ExecStart = "${pkgs.bash}/bin/bash -c 'for s in /sys/class/drm/card*-DVI-D-1/status; do echo detect > \"$s\"; done'";
      ExecStop = "${pkgs.bash}/bin/bash -c 'for s in /sys/class/drm/card*-DVI-D-1/status; do echo off > \"$s\"; done'";
    };
  };

  services.bootvine.enable = true;
  boot.consoleLogLevel = 3;
  boot.kernelParams = [
    "quiet"
    "rd.udev.log_level=3"
    "rd.systemd.show_status=auto"
  ];

  boot.loader.grub.enable = false;
  boot.loader.systemd-boot.enable = lib.mkForce false;
  boot.loader.efi.canTouchEfiVariables = true;

  boot.lanzaboote = {
    enable = true;
    pkiBundle = "/var/lib/sbctl";
    # The ESP is only 1 GiB; without a limit every generation piles up there until it's full.
    configurationLimit = 10;
  };
}
