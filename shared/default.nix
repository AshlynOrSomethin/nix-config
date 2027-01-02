{ pkgs, lib, ... }:

let
  coreutilsFullReplacementName =
    "coreuutils-full"
    + builtins.concatStringsSep "" (builtins.genList (_: "_") (builtins.stringLength pkgs.coreutils-full.version));
  coreutilsReplacementName =
    "coreuutils"
    + builtins.concatStringsSep "" (builtins.genList (_: "_") (builtins.stringLength pkgs.coreutils.version));
  findutilsReplacementName =
    "finduutils"
    + builtins.concatStringsSep "" (builtins.genList (_: "_") (builtins.stringLength pkgs.findutils.version));
  diffutilsReplacementName =
    "diffuutils"
    + builtins.concatStringsSep "" (builtins.genList (_: "_") (builtins.stringLength pkgs.diffutils.version));
  sshfsOptions = [
    "_netdev"
    "noauto"
    "x-systemd.automount"
    "x-systemd.idle-timeout=10min"
    "x-systemd.mount-timeout=30s"
    "IdentityFile=/home/ashlyn/.ssh/id_ed25519"
    "UserKnownHostsFile=/home/ashlyn/.ssh/known_hosts"
    "StrictHostKeyChecking=yes"
    "BatchMode=yes"
    "IdentitiesOnly=yes"
    "IdentityAgent=none"
    "ConnectTimeout=15"
    "ServerAliveInterval=15"
    "ServerAliveCountMax=3"
    "reconnect"
    "allow_other"
    "default_permissions"
    "uid=1000"
    "gid=100"
    "umask=077"
    "nodev"
    "nosuid"
    "noexec"
  ];
in
{
  # --- System, Nix & Overlays ---
  boot.supportedFilesystems.zfs = lib.mkForce false;
  boot.supportedFilesystems.ntfs = true;
  boot.kernelPackages = lib.mkDefault pkgs.linuxPackages_cachyos-lto-znver4;

  nixpkgs.overlays = [ (final: prev: {
    inherit (prev.lixPackageSets.stable)
      nixpkgs-review
      nix-eval-jobs
      nix-fast-build
      colmena;

    # Work around upstream uutils-findutils 0.11.0 exec_unit_tests failure.
    uutils-findutils = prev.uutils-findutils.overrideAttrs (_: {
      doCheck = false;
    });

    # Work around nettle-sys v2.3.1 bindgen failure under clang 23.
    sequoia-chameleon-gnupg = prev.sequoia-chameleon-gnupg.overrideAttrs (old: {
      nativeBuildInputs = map (p:
        if (p.name or "") == prev.rustPlatform.bindgenHook.name
        then final.rustPlatform.bindgenHook.override { clang = final.llvmPackages_19.clang; }
        else p
      ) (old.nativeBuildInputs or [ ]);
    });

    # Work around assert_cmd CARGO_BIN_EXE_sq unit test failure under rustc 1.100.
    sequoia-sq = prev.sequoia-sq.overrideAttrs (_: {
      doCheck = false;
    });
  }) ];
  nixpkgs.config.allowUnfree = true;

  systemd.user.services = {
    pipewire.restartIfChanged = false;
    pipewire-pulse.restartIfChanged = false;
    wireplumber.restartIfChanged = false;
  };

  nix.package = pkgs.lixPackageSets.stable.lix;
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  users.users."ashlyn" = {
    isNormalUser = true;
    description = "ashlyn";
    extraGroups = [ "networkmanager" "wheel" ];
    shell = pkgs.zsh;
  };

  system.stateVersion = lib.mkDefault "26.05";

  # --- Locale & Time ---
  time.timeZone = lib.mkDefault "America/Chicago";
  i18n.defaultLocale = lib.mkDefault "en_US.UTF-8";

  # --- Networking ---
  networking.networkmanager.enable = lib.mkDefault true;
  networking.networkmanager.dns = lib.mkDefault "none";
  networking.dhcpcd.extraConfig = "nohook resolv.conf";
  networking.resolvconf.enable = lib.mkDefault true;
  networking.nameservers = lib.mkDefault [
    "40.160.23.89"
    "1.1.1.1"
    "8.8.8.8"
  ];

  # --- Shells ---
  programs.zsh.enable = true;

  # --- Common Tools ---
  environment.systemPackages = [ pkgs.usbutils ]; # provides lsusb

  # --- Remote Mounts (SSHFS) ---
  fileSystems."/mount/xali" = {
    device = "ashlyn@xali.host:/home/ashlyn";
    fsType = "fuse.sshfs";
    options = sshfsOptions;
  };

  fileSystems."/mount/pulsar" = {
    device = "ashlyn@pulsar.ltd:/home/ashlyn";
    fsType = "fuse.sshfs";
    options = sshfsOptions;
  };

  fileSystems."/mount/PulsarProxy" = {
    device = "ashlyn.ae52fc19@pulsar.ltd:/";
    fsType = "fuse.sshfs";
    options = sshfsOptions ++ [ "port=2022" ];
  };

  fileSystems."/mount/PulsarKitPvP" = {
    device = "ashlyn.f1bc778c@pulsar.ltd:/";
    fsType = "fuse.sshfs";
    options = sshfsOptions ++ [ "port=2022" ];
  };

  fileSystems."/mount/PulsarHub" = {
    device = "ashlyn.d8899e2b@pulsar.ltd:/";
    fsType = "fuse.sshfs";
    options = sshfsOptions ++ [ "port=2022" ];
  };

  fileSystems."/mount/PulsarBedwars" = {
    device = "ashlyn.bf3c01df@pulsar.ltd:/";
    fsType = "fuse.sshfs";
    options = sshfsOptions ++ [ "port=2022" ];
  };

  fileSystems."/mount/PulsarCreative" = {
    device = "ashlyn.26f6c618@pulsar.ltd:/";
    fsType = "fuse.sshfs";
    options = sshfsOptions ++ [ "port=2022" ];
  };

  # --- Rust Coreutils & sudo-rs ---
  security.sudo.enable = false;
  security.sudo-rs.enable = true;

  system.replaceDependencies.replacements = [
    {
      oldDependency = pkgs.coreutils-full;
      newDependency = pkgs.symlinkJoin {
        name = coreutilsFullReplacementName;
        paths = [ pkgs.uutils-coreutils-noprefix ];
      };
    }
    {
      oldDependency = pkgs.coreutils;
      newDependency = pkgs.symlinkJoin {
        name = coreutilsReplacementName;
        paths = [ pkgs.uutils-coreutils-noprefix ];
      };
    }
    {
      oldDependency = pkgs.findutils;
      newDependency = pkgs.symlinkJoin {
        name = findutilsReplacementName;
        paths = [ pkgs.uutils-findutils ];
      };
    }
    {
      oldDependency = pkgs.diffutils;
      newDependency = pkgs.symlinkJoin {
        name = diffutilsReplacementName;
        paths = [ pkgs.uutils-diffutils ];
      };
    }
  ];
}
