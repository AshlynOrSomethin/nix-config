{ config, lib, pkgs, inputs, ... }:

let
  kernelPackages = pkgs.linuxPackages_cachyos-eac-bin;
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
  imports = [
    ../shared
    ../shared/puressh.nix
    ./hardware-configuration.nix
    ./packages.nix
  ];

  # --- Boot & Kernel ---
  boot.kernelPackages = kernelPackages;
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

  chaotic.cachyos-eac.enable = true;
  chaotic.cachyos-eac.service.enable = true;

  # --- Shells ---
  programs.bash.enable = true;

  # --- Display, Audio & Hardware Services ---
  services.kmscon = {
    enable = true;
    useXkbConfig = true;
    config = {
      font-name = "Terminus";
      hwaccel = true;
    };
  };

  services.displayManager.cosmic-greeter = {
    enable = true;
    package = inputs.cosmic-greeter.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      # The installer requires the daemon binary from the Cargo workspace.
      cargoBuildFlags = (old.cargoBuildFlags or []) ++ [ "--workspace" ];
    });
  };
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.cosmic-greeter.enableGnomeKeyring = true;
  security.polkit.enablePkexecWrapper = true;
  services.udisks2.enable = true;
  services.input-remapper.enable = true;
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="block", KERNEL=="sr*", ENV{ID_VENDOR_ID}=="05ac", ENV{ID_MODEL_ID}=="1500", TAG+="systemd", ENV{SYSTEMD_WANTS}+="apple-superdrive-wake@%k.service"
  '';
  services.fprintd.enable = true;
  services.printing.enable = true;
  services.blueman.enable = true;
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  networking.firewall.allowedTCPPorts = [ 14565 ];

  systemd.services = {
    eac-boot-entry-cleanup = {
      description = "Remove non-EAC systemd-boot entries";
      wantedBy = [ "multi-user.target" ];
      after = [ "local-fs.target" ];
      serviceConfig = {
        Type = "oneshot";
        ExecStart = eacBootEntryCleanup;
      };
    };

    "apple-superdrive-wake@" = {
      description = "Wake Apple USB SuperDrive %I";
      serviceConfig = {
        Type = "oneshot";
        ExecStart = "${pkgs.sg3_utils}/bin/sg_raw /dev/%I EA 00 00 00 00 00 01";
      };
    };
  };

  systemd.user.services.pipeweaver = {
    description = "Pipeweaver audio routing and web UI (port 14565)";
    wantedBy = [ "pipewire.service" ];
    after = [ "pipewire.service" "wireplumber.service" ];
    requires = [ "pipewire.service" ];
    # Keep audio routes intact on switch; new versions apply on the next start.
    restartIfChanged = false;
    serviceConfig = {
      ExecStart = "${pkgs.pipeweaver}/bin/pipeweaver-daemon --background";
      Restart = "on-failure";
      RestartSec = 5;
    };
  };

  # --- Virtualization ---
  virtualisation.libvirtd = {
    enable = true;
  };

  programs.virt-manager.enable = true;

  users.users.ashlyn.extraGroups = [ "libvirtd" "kvm" ];

  virtualisation.podman = {
    enable = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  environment.systemPackages = [
    pkgs.sbctl
    pkgs.linux_cachyos-eac-bin.enroll
    pkgs.distrobox
  ];

  # --- Activation Scripts ---
  # uutils mv otherwise prompts before replacing symlinks to read-only store paths.
  system.activationScripts.binsh = lib.mkForce (lib.stringAfter [ "stdio" ] ''
    mkdir -p /bin
    chmod 0755 /bin
    ln -sfn ${lib.escapeShellArg config.environment.binsh} /bin/.sh.tmp
    mv -f /bin/.sh.tmp /bin/sh
  '');

  system.activationScripts.usrbinenv = lib.mkForce (
    if config.environment.usrbinenv != null then ''
      mkdir -p /usr/bin
      chmod 0755 /usr/bin
      ln -sfn ${lib.escapeShellArg config.environment.usrbinenv} /usr/bin/.env.tmp
      mv -f /usr/bin/.env.tmp /usr/bin/env
    '' else ''
      rm -f /usr/bin/env
    ''
  );
}
