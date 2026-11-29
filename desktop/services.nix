{ pkgs, inputs, ... }:

{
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
  systemd.services."apple-superdrive-wake@" = {
    description = "Wake Apple USB SuperDrive %I";
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.sg3_utils}/bin/sg_raw /dev/%I EA 00 00 00 00 00 01";
    };
  };
  services.fprintd.enable = true;
  services.printing.enable = true;
  services.blueman.enable = true;
  services.ollama = {
    enable = true;
    environmentVariables = {
      OLLAMA_CONTEXT_LENGTH = "32768";
      OLLAMA_KEEP_ALIVE = "3h";
    };
  };
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  networking.firewall.allowedTCPPorts = [ 14565 ];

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
}
