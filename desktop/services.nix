{ pkgs, inputs, ... }:

let
  # Monitor layout for the login screen, kept in sync with desktop/home/umbriel.nix.
  # cosmic-greeter runs on cosmic-comp, which reads this from the greeter user's
  # $XDG_STATE_HOME. The key has to list every connected output, sorted by connector,
  # with make/model exactly as the EDID reports them, or cosmic-comp ignores it.
  greeterOutputs = pkgs.writeText "cosmic-greeter-outputs.ron" ''
    (
        config: {
            [
                (connector: "DP-3", make: "Dell Inc.", model: "DELL P2414H"),
                (connector: "DVI-D-1", make: "ViewSonic Corporation", model: "VG932 SERIES"),
                (connector: "HDMI-A-1", make: "ASUSTek COMPUTER INC", model: "ASUS VG27V"),
                (connector: "HDMI-A-2", make: "VIZIO, Inc", model: "E231-B1"),
            ]: [
                (mode: ((1920, 1080), Some(60000)), scale: 1.0, transform: _90, position: (1280, 420)),
                (mode: ((1280, 1024), Some(75025)), scale: 1.0, transform: Normal, position: (0, 0)),
                (mode: ((1920, 1080), Some(164990)), scale: 1.0, transform: Normal, position: (2360, 1024), xwayland_primary: true),
                (mode: ((1360, 768), Some(60015)), scale: 1.0, transform: Normal, position: (4280, 1336)),
            ],
        },
    )
  '';
in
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
  # Read-only symlink: if the greeter changes the layout, cosmic-comp logs a write error and moves on.
  systemd.tmpfiles.rules = [
    "d /var/lib/cosmic-greeter/.local 0755 cosmic-greeter cosmic-greeter -"
    "d /var/lib/cosmic-greeter/.local/state 0755 cosmic-greeter cosmic-greeter -"
    "d /var/lib/cosmic-greeter/.local/state/cosmic-comp 0755 cosmic-greeter cosmic-greeter -"
    "L+ /var/lib/cosmic-greeter/.local/state/cosmic-comp/outputs.ron - - - - ${greeterOutputs}"
  ];
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.cosmic-greeter.enableGnomeKeyring = true;
  security.polkit.enablePkexecWrapper = true;
  services.udisks2.enable = true;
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
