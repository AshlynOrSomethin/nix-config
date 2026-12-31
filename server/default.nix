{ lib, pkgs, ... }:

{
  imports = [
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

  users.users.ashlyn = {
    linger = true;
    openssh.authorizedKeys.keys = [
      "ssh-ed25519 AAAA... ashlyn@nixos"
    ];
    extraGroups = lib.mkAfter [ "podman" ];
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
