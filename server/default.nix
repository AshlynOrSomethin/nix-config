{ config, lib, pkgs, inputs, ... }:

let
  # Full sudo access and the same home configuration as ashlyn, without ashlyn's age key.
  additionalUsers = [ "audi" "ryan" "outer" ];
  additionalUserKeys = {
    audi = [ "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJwMTJI6zn7bPkSHQ0fRNfLi8Jd5wonI4QPHxTqSy5ct audi@idotbox" ];
  };
in
{
  imports = [
    inputs.sops-nix.nixosModules.sops
    ../shared
    ../shared/puressh.nix
    ./hardware-configuration.nix
    ./services.nix
    ./caddy.nix
    ./docker.nix
    ./pelican.nix
    ./github-runners.nix
  ];

  # --- Boot & Users ---
  boot.loader = {
    grub = {
      enable = true;
      efiSupport = true;
      device = "nodev";
    };
    systemd-boot.enable = false;
    efi.canTouchEfiVariables = true;
  };

  users.users = {
    ashlyn = {
      linger = true;
      openssh.authorizedKeys.keys = [
        "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIA/KwZXt3xZDwFaOS2PGeU7EtRyATAyCWaQCwVuWTKLV ashlyn@pulsar.ltd"
      ];
      extraGroups = lib.mkAfter [ "podman" ];
    };
  } // lib.genAttrs additionalUsers (user: {
    isNormalUser = true;
    openssh.authorizedKeys.keys = additionalUserKeys.${user} or [ ];
    extraGroups = [ "wheel" ];
    shell = pkgs.zsh;
  });

  home-manager.users = lib.genAttrs additionalUsers (_: {
    imports = [ ./home/home.nix ];
    home.sessionVariables.JELLYFIN_API_KEY_FILE = config.sops.secrets.jellyfin-api-key.path;
  });

  # Shares only the Jellyfin key with the additional users; the GitHub token stays ashlyn's.
  sops = {
    age.keyFile = "${config.users.users.ashlyn.home}/.config/sops/age/keys.txt";
    age.sshKeyPaths = [ ];
    gnupg.sshKeyPaths = [ ];
    secrets.jellyfin-api-key = {
      sopsFile = ../secrets/jellyfin-api-key.yaml;
      group = "wheel";
      mode = "0440";
    };
  };

  # --- Graphics ---
  hardware.graphics.enable = true;

  # --- Storage, RAID & Mounts ---
  boot.swraid = {
    enable = true;
    mdadmConf = ''
      MAILADDR root
      ARRAY /dev/md/jellyraid UUID=28738c53:c223ee60:527baf92:b4ce484f
    '';
  };

  fileSystems."/media/sda" = {
    device = "/dev/disk/by-uuid/c49c46b9-8989-4177-b62a-cb51496c90c2";
    fsType = "xfs";
  };

  fileSystems."/media/md" = {
    device = "/dev/disk/by-uuid/9e53479a-4eda-494c-bd25-b6b542822568";
    fsType = "xfs";
    options = [ "nofail" ];
  };

  systemd.tmpfiles.rules = [
    "d /etc/nixos 0755 ashlyn users -"
  ];

  # --- Networking ---
  networking.firewall.enable = false;
  networking.hostName = "server";
  networking.networkmanager.ensureProfiles.profiles = {
    vmbr0 = {
      connection = {
        id = "vmbr0";
        type = "bridge";
        interface-name = "vmbr0";
        autoconnect = true;
        autoconnect-ports = 1;
        autoconnect-priority = 100;
      };
      bridge = {
        mac-address = "04:7c:16:db:b5:66";
        stp = false;
      };
      ipv4 = {
        method = "manual";
        address1 = "192.168.1.2/24,192.168.1.1";
      };
      ipv6.method = "auto";
    };
    vmbr0-uplink = {
      connection = {
        id = "vmbr0-uplink";
        type = "ethernet";
        interface-name = "enp4s0";
        controller = "vmbr0";
        port-type = "bridge";
        autoconnect = true;
        autoconnect-priority = 100;
      };
    };
  };

  # --- Virtualization ---
  virtualisation.podman = {
    enable = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  # --- Programs & System Packages ---
  programs.java = {
    enable = true;
    package = pkgs.zulu25;
  };

  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = [
    pkgs.fontconfig
    pkgs.freetype
    pkgs.openssl
  ];

  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-curses;
  };

  environment.systemPackages = with pkgs; [
    atuin
    bitwarden-cli
    btop
    cargo
    comma
    direnv
    distrobox
    doggo
    duf
    dust
    efibootmgr
    eza
    fastfetch
    fresh-editor
    fuzzel
    gh
    ghostty
    git
    gitoxide
    gping
    grim
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-ugly
    gst_all_1.gstreamer
    hyfetch
    inotify-tools
    jq
    jujutsu
    killall
    lazygit
    libargon2
    libinput
    libsecret
    nh
    nix-direnv
    nix-tree
    nodejs
    nvd
    opencode
    pay-respects
    procs
    python3
    ripgrep
    rustc
    sequoia-chameleon-gnupg
    sequoia-sq
    sequoia-sqv
    sshfs
    systemctl-tui
    tealdeer
    valkey
    wget
    wl-clipboard
    xh
    xwayland-satellite
    yarn
    zoxide
  ];
}
