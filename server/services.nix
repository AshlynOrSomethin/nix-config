{ config, lib, pkgs, inputs, ... }:

let
  # --- Native Services Migration Guards ---
  ready = "/var/lib/native-services-migration/ready";
  guarded = oldUnits: {
    unitConfig.ConditionPathExists = ready;
    conflicts = oldUnits;
    after = oldUnits;
  };
  postgresClient = {
    unitConfig.ConditionPathExists = ready;
    requires = [ "postgresql.target" ];
    after = [ "postgresql.target" ];
  };

  # --- Gatus Monitoring Endpoints ---
  httpChecks = {
    Audiobookshelf = "http://127.0.0.1:13378/healthcheck";
    Authentik = "http://127.0.0.1:9180/-/health/ready/";
    Bitmagnet = "http://127.0.0.1:3333/";
    Chiyogami = "http://127.0.0.1:8000/";
    Forgejo = "http://127.0.0.1:3005/api/healthz";
    FreshRSS = "http://127.0.0.1:9900/";
    Grimmory = "http://127.0.0.1:6060/api/v1/healthcheck";
    iQbit = "http://127.0.0.1:8082/";
    Jenkins = "http://127.0.0.1:8081/login";
    "Pelican Panel" = "http://127.0.0.1:8080/";
    SearXNG = "http://127.0.0.1:8842/healthz";
  };

  # --- Proxmox VE Helpers (disabled) ---
  # proxmoxPkgs = inputs.proxmox-nixos.inputs.nixpkgs-stable.legacyPackages.${config.nixpkgs.hostPlatform.system};
  # pamModule = name: lib.mkForce "${proxmoxPkgs.pam}/lib/security/pam_${name}.so";

  # --- Vaultwarden Backup Scripts ---
  vaultwardenBackupDir = "${config.users.users.ashlyn.home}/Vaultwarden backups";
  vaultwardenSshOptions = [
    "-o" "BatchMode=yes"
    "-o" "StrictHostKeyChecking=yes"
    "-o" "UserKnownHostsFile=${config.users.users.ashlyn.home}/.ssh/known_hosts"
    "-o" "IdentitiesOnly=yes"
    "-o" "IdentityAgent=none"
    "-o" "ConnectTimeout=15"
    "-o" "ServerAliveInterval=15"
    "-o" "ServerAliveCountMax=3"
    "-i" "${config.users.users.ashlyn.home}/.ssh/id_ed25519"
  ];
  vaultwardenSshArgs = lib.escapeShellArgs vaultwardenSshOptions;
  vaultwardenBackupSetup = pkgs.writeShellApplication {
    name = "vaultwarden-backup-setup";
    runtimeInputs = [ pkgs.openssh ];
    text = ''
      ssh ${vaultwardenSshArgs} ashlyn@xali.host \
        'mkdir -p ~/.cache/vaultwarden-backup-setup && chmod 700 ~/.cache/vaultwarden-backup-setup'
      scp ${vaultwardenSshArgs} \
        ${./vaultwarden-backup/vaultwarden-backup-setup.sh} \
        ashlyn@xali.host:.cache/vaultwarden-backup-setup/setup.sh
      scp ${vaultwardenSshArgs} \
        ${./vaultwarden-backup/vaultwarden-backup-export.sh} \
        ashlyn@xali.host:.cache/vaultwarden-backup-setup/export.sh
      ssh -t ${vaultwardenSshArgs} ashlyn@xali.host \
        'sudo bash ~/.cache/vaultwarden-backup-setup/setup.sh'
    '';
  };
  vaultwardenBackup = pkgs.writeShellApplication {
    name = "vaultwarden-backup";
    runtimeInputs = [ pkgs.openssh pkgs.coreutils pkgs.findutils pkgs.gnutar pkgs.gzip ];
    text = ''
      umask 077
      destination=${lib.escapeShellArg vaultwardenBackupDir}
      mkdir -p "$destination"
      chown root:root "$destination"
      chmod 0700 "$destination"
      partial=$(mktemp "$destination/.vaultwarden-XXXXXXXX.partial")
      trap 'rm -f -- "$partial"' EXIT
      ssh ${vaultwardenSshArgs} ashlyn@xali.host \
        'sudo -n /usr/local/sbin/vaultwarden-backup-export' > "$partial"
      tar -tzf "$partial" >/dev/null
      name="vaultwarden-$(date -u +%Y%m%dT%H%M%S)-$(basename "$partial" .partial).tar.gz"
      mv -- "$partial" "$destination/$name"
      find "$destination" -maxdepth 1 -type f -name 'vaultwarden-*.tar.gz' -mmin +43200 -delete
      printf 'Saved backup: %s\n' "$destination/$name"
    '';
  };

  # --- qBittorrent Config & Password Helper ---
  qbittorrentPasswordHashFile = "/var/lib/secrets/qbittorrent-password-hash";
  qbittorrentBaseConfig = pkgs.writeText "qBittorrent.conf" (lib.generators.toINI { } {
    LegalNotice.Accepted = true;
    BitTorrent."Session\\DefaultSavePath" = "/media/sda/Downloads";
    Preferences = {
      "WebUI\\Address" = "127.0.0.1";
      "WebUI\\Port" = 8085;
      "WebUI\\Username" = "ashlyn";
      "WebUI\\AlternativeUIEnabled" = true;
      "WebUI\\RootFolder" = "${pkgs.vuetorrent}/share/vuetorrent";
    };
  });
  qbittorrentRenderConfig = pkgs.writeShellApplication {
    name = "qbittorrent-render-config";
    runtimeInputs = [ pkgs.coreutils pkgs.python3 ];
    text = ''
      umask 077
      if [ ! -d /media/sda/Downloads ]; then
        install -d -o ashlyn -g users /media/sda/Downloads
      fi

      config_dir=/var/lib/qBittorrent/qBittorrent/config
      install -d -m 755 -o ashlyn -g users "$config_dir"

      python3 - \
        ${lib.escapeShellArg qbittorrentBaseConfig} \
        ${lib.escapeShellArg qbittorrentPasswordHashFile} \
        "$config_dir/qBittorrent.conf" <<'EOF'
      import grp
      import os
      import pwd
      import re
      import sys
      import tempfile

      base_path, secret_path, dest_path = sys.argv[1:4]
      with open(base_path, "r", encoding="utf-8") as handle:
          lines = handle.read().splitlines()

      password_line = None
      if os.path.exists(secret_path):
          with open(secret_path, "r", encoding="utf-8") as handle:
              raw = handle.read().strip()
          if raw.startswith("WebUI\\Password_PBKDF2="):
              raw = raw.split("=", 1)[1].strip()
          if len(raw) >= 2 and raw[0] == '"' and raw[-1] == '"':
              raw = raw[1:-1]
          if not re.fullmatch(r"@ByteArray\([A-Za-z0-9+/=]+:[A-Za-z0-9+/=]+\)", raw):
              sys.exit(
                  f"Invalid qBittorrent PBKDF2 hash in {secret_path}; "
                  "expected @ByteArray(<base64-salt>:<base64-hash>). "
                  "Run 'sudo qbittorrent-set-password' to regenerate it."
              )
          password_line = f'WebUI\\Password_PBKDF2="{raw}"'
      else:
          print(
              f"WARNING: {secret_path} does not exist; starting qBittorrent without a persistent WebUI password. "
              "Run 'sudo qbittorrent-set-password' to configure one.",
              file=sys.stderr,
          )

      output = []
      inserted = False
      for line in lines:
          output.append(line)
          if password_line is not None and not inserted and line.strip() == "[Preferences]":
              output.append(password_line)
              inserted = True

      if password_line is not None and not inserted:
          output.extend(["", "[Preferences]", password_line])

      uid = pwd.getpwnam("ashlyn").pw_uid
      gid = grp.getgrnam("users").gr_gid
      dest_dir = os.path.dirname(dest_path)
      fd, tmp_path = tempfile.mkstemp(prefix=".qBittorrent.conf.", dir=dest_dir)
      try:
          os.fchmod(fd, 0o600)
          os.fchown(fd, uid, gid)
          with os.fdopen(fd, "w", encoding="utf-8") as handle:
              handle.write("\n".join(output) + "\n")
          os.replace(tmp_path, dest_path)
      except Exception:
          os.unlink(tmp_path)
          raise
      EOF
    '';
  };
  qbittorrentSetPassword = pkgs.writeShellApplication {
    name = "qbittorrent-set-password";
    runtimeInputs = [ pkgs.coreutils pkgs.python3 pkgs.systemd ];
    text = ''
      if [ "$(id -u)" -ne 0 ]; then
        echo "Run as root: sudo qbittorrent-set-password" >&2
        exit 1
      fi

      python3 - ${lib.escapeShellArg qbittorrentPasswordHashFile} <<'EOF'
      import base64
      import getpass
      import hashlib
      import os
      import sys
      import tempfile

      target = sys.argv[1]
      password = getpass.getpass("New qBittorrent WebUI password: ")
      if not password:
          sys.exit("Password cannot be empty.")
      confirm = getpass.getpass("Confirm password: ")
      if password != confirm:
          sys.exit("Passwords do not match.")

      salt = os.urandom(16)
      dk = hashlib.pbkdf2_hmac("sha512", password.encode("utf-8"), salt, 100000)
      value = f"@ByteArray({base64.b64encode(salt).decode()}:{base64.b64encode(dk).decode()})\n"

      parent = os.path.dirname(target)
      os.makedirs(parent, mode=0o700, exist_ok=True)
      fd, tmp_path = tempfile.mkstemp(prefix=".qbittorrent-password-hash.", dir=parent)
      try:
          os.fchmod(fd, 0o600)
          with os.fdopen(fd, "w", encoding="utf-8") as handle:
              handle.write(value)
          os.replace(tmp_path, target)
      except Exception:
          os.unlink(tmp_path)
          raise

      print(f"Wrote PBKDF2 password hash to {target}")
      EOF

      if systemctl is-active --quiet qbittorrent.service; then
        systemctl restart qbittorrent.service
        echo "Restarted qbittorrent.service"
      else
        echo "Start or restart qbittorrent.service to apply the new password."
      fi
    '';
  };

  postgresSslSync = pkgs.writeShellScript "postgresql-sync-ssl" ''
    set -euo pipefail
    src="/var/lib/acme/pulsar.ltd"
    dst="/var/lib/postgresql/ssl"
    ${pkgs.coreutils}/bin/install -d -m 700 -o postgres -g postgres "$dst"
    ${pkgs.coreutils}/bin/install -m 644 -o postgres -g postgres "$src/fullchain.pem" "$dst/server.crt"
    ${pkgs.coreutils}/bin/install -m 600 -o postgres -g postgres "$src/key.pem" "$dst/server.key"
  '';
in
{
  # --- Proxmox VE Module, Overlay & Cache (disabled) ---
  # imports = [
  #   inputs.proxmox-nixos.nixosModules.proxmox-ve
  # ];
  #
  # nixpkgs.overlays = [
  #   inputs.proxmox-nixos.overlays.${config.nixpkgs.hostPlatform.system}
  # ];
  #
  # nix.settings = {
  #   extra-substituters = [ "https://cache.saumon.network/proxmox-nixos" ];
  #   extra-trusted-public-keys = [
  #     "proxmox-nixos:D9RYSWpQQC/msZUWphOY2I5RLH5Dd6yQcaHIuug7dWM="
  #   ];
  # };

  environment.systemPackages = [
    pkgs.jellyfin-ffmpeg
    qbittorrentSetPassword
    vaultwardenBackupSetup
    vaultwardenBackup
  ];

  # --- Core Host Services (SSH, Audio, Redis/Valkey, VS Code Server) ---

  services.udisks2.enable = true;
  services.fprintd.enable = true;
  services.printing.enable = true;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = true;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      # Every regular account, but no service accounts.
      AllowUsers = lib.attrNames (lib.filterAttrs (_: user: user.isNormalUser) config.users.users);
      MaxAuthTries = 5;
      PerSourcePenalties = "crash:3600s authfail:3600s max:86400s";
    };
    # SSH key only, no passwords.
    extraConfig = ''
      Match User ashlyn,audi
        PasswordAuthentication no
    '';
  };

  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  services.redis = {
    package = pkgs.valkey;
    servers."pelican" = {
      enable = true;
      port = 6379;
      bind = "127.0.0.1";
      requirePassFile = "/var/lib/secrets/pelican-redis-password";
      settings = {
        maxmemory = "256mb";
        maxmemory-policy = "allkeys-lru";
        appendonly = "yes";
      };
    };
  };

  services.vscode-server.enable = true;

  # --- PostgreSQL & Backups (Shared Native Services, Gatus, LuckPerms) ---
  services.postgresql = {
    enable = true;
    package = pkgs.postgresql_16;
    dataDir = "/var/lib/postgresql/16";
    enableTCPIP = true;
    initdbArgs = [ "--locale=en_US.UTF-8" ];
    settings = {
      # Bind explicitly to avoid colliding with luckperms-podman-postgresql.socket (10.245.0.1:5432).
      listen_addresses = lib.mkForce "127.0.0.1,192.168.1.2";
      port = 5432;
      ssl = true;
      ssl_cert_file = "/var/lib/postgresql/ssl/server.crt";
      ssl_key_file = "/var/lib/postgresql/ssl/server.key";
      ssl_min_protocol_version = "TLSv1.2";
      max_connections = 250;
      timezone = "UTC";
      log_timezone = "UTC";
    };
    ensureDatabases = [
      "authentik"
      "bitmagnet"
      "forgejo"
      "freshrss"
      "gatus"
      "pelican"
      "s14_minecraft"
    ];
    ensureUsers = map (name: {
      inherit name;
      ensureDBOwnership = true;
    }) [
      "authentik"
      "bitmagnet"
      "forgejo"
      "freshrss"
      "gatus"
      "s14_minecraft"
    ] ++ [
      { name = "pelican-panel"; }
    ];
    authentication = lib.mkBefore ''
      local authentik authentik scram-sha-256
      local bitmagnet bitmagnet scram-sha-256
      local freshrss freshrss scram-sha-256
      local s14_minecraft s14_minecraft scram-sha-256
      hostssl all all 0.0.0.0/0 scram-sha-256
      hostssl all all ::/0 scram-sha-256
    '';
  };

  security.acme.certs."pulsar.ltd".postRun = ''
    ${postgresSslSync}
    systemctl try-reload-or-restart postgresql.service || true
  '';

  services.postgresqlBackup = {
    enable = true;
    databases = [
      "authentik"
      "bitmagnet"
      "forgejo"
      "freshrss"
      "gatus"
      "pelican"
      "s14_minecraft"
    ];
    compression = "zstd";
  };

  # --- Media & Application Services (Jellyfin, Audiobookshelf, Forgejo, SearXNG, qBittorrent) ---
  services.jellyfin = {
    enable = true;
    package = pkgs.symlinkJoin {
      name = "jellyfin-${pkgs.jellyfin.version}";
      paths = [ pkgs.jellyfin ];
      meta.mainProgram = "jellyfin";
      postBuild = ''
        rm "$out/bin/jellyfin"
        substitute ${pkgs.jellyfin}/bin/jellyfin "$out/bin/jellyfin" \
          --replace-fail "--webdir=${pkgs.jellyfin-web}/share/jellyfin-web" "--webdir=/var/lib/jellyfin/web"
        chmod +x "$out/bin/jellyfin"
      '';
    };
    openFirewall = true;
    dataDir = "/var/lib/jellyfin/data";
    configDir = "/var/lib/jellyfin";
    cacheDir = "/var/lib/jellyfin/cache";
    logDir = "/var/lib/jellyfin/log";
  };

  services.audiobookshelf = {
    enable = true;
    port = 13378;
    host = "0.0.0.0";
  };

  services.forgejo = {
    enable = true;
    package = pkgs.forgejo;
    # Keep the complete imported configuration, including SMTP and signing secrets.
    useWizard = true;
    secrets = lib.mkForce { };
    customDir = "/var/lib/forgejo/gitea";
    repositoryRoot = "/var/lib/forgejo/git/repositories";
    database = {
      type = "postgres";
      socket = "/run/postgresql";
    };
    lfs = {
      enable = true;
      contentDir = "/var/lib/forgejo/git/lfs";
    };
    settings.server.START_SSH_SERVER = true;
  };

  services.searx = {
    enable = true;
    configureUwsgi = true;
    environmentFile = "/var/lib/native-services-migration/searx.env";
    redisCreateLocally = true;
    settings = {
      general.instance_name = "Pulse Search";
      server = {
        secret_key = "$SEARX_SECRET_KEY";
        base_url = "https://search.pulsar.ltd/";
        limiter = true;
        image_proxy = true;
      };
    };
    limiterSettings.botdetection.trusted_proxies = [ "127.0.0.1" "::1" ];
    uwsgiConfig = {
      http = "0.0.0.0:8842";
      disable-logging = true;
      workers = 2;
      threads = 2;
    };
  };

  services.qbittorrent = {
    enable = true;
    user = "ashlyn";
    group = "users";
    webuiPort = 8085;
  };

  services.jenkins = {
    enable = true;
    listenAddress = "127.0.0.1";
    port = 8081;
    javaPackage = pkgs.zulu25;
    plugins = import ./jenkins-plugins.nix { inherit (pkgs) fetchurl; };
    packages = with pkgs; [
      bash
      coreutils
      curl
      gh
      git
      gnutar
      gradle
      gzip
      jq
      maven
      nix
      nodejs
      openssh
      stdenv
      unzip
      yarn
      zip
      zulu25
    ];
  };

  # --- Monitoring (Gatus) ---
  services.gatus = {
    enable = true;
    settings = {
      web = {
        address = "127.0.0.1";
        port = 3001;
      };
      storage = {
        type = "postgres";
        path = "postgres://gatus@/gatus?host=/run/postgresql&sslmode=disable";
      };
      ui = {
        title = "Pulsar Uptime";
        header = "Pulsar Uptime";
        description = "Local application health checks";
      };
      endpoints = lib.mapAttrsToList (name: url: {
        inherit name url;
        group = "Applications";
        interval = "1m";
        client.timeout = "10s";
        conditions = [ "[STATUS] == 200" ];
      }) httpChecks ++ [{
        name = "SSH";
        group = "Infrastructure";
        url = "tcp://127.0.0.1:22";
        interval = "1m";
        conditions = [ "[CONNECTED] == true" ];
      }];
    };
  };

  # --- Proxmox VE (disabled) ---
  # services.proxmox-ve = {
  #   enable = true;
  #   ipAddress = "192.168.1.2";
  #   bridges = [ "vmbr0" ];
  #   package = pkgs.proxmox-ve.override {
  #     pve-manager = pkgs.pve-manager.overrideAttrs (old: {
  #       postFixup = (old.postFixup or "") + ''
  #         substituteInPlace "$out/${proxmoxPkgs.perl.libPrefix}/${proxmoxPkgs.perl.version}/PVE/API2/Nodes.pm" --replace-fail \
  #           "['login'" "['${lib.getBin pkgs.util-linux}/bin/login'"
  #       '';
  #     });
  #   };
  # };
  #
  # # Proxmox's stable runtime cannot load PAM modules built against the host's newer glibc.
  # security.pam.services.proxmox-ve-auth = {
  #   fprintAuth = false;
  #   rules = {
  #     account.unix.modulePath = pamModule "unix";
  #     auth = {
  #       faillock.modulePath = pamModule "faillock";
  #       unix.modulePath = pamModule "unix";
  #       deny.modulePath = pamModule "deny";
  #     };
  #     password.unix.modulePath = pamModule "unix";
  #     session = {
  #       env.modulePath = pamModule "env";
  #       unix.modulePath = pamModule "unix";
  #       limits.modulePath = pamModule "limits";
  #     };
  #   };
  # };

  # --- Service Users, Groups & Tmpfiles ---
  users.groups.gatus = { };
  users.users = {
    jellyfin = {
      # Keep access to media-side trickplay files created by the old container.
      uid = 980;
      extraGroups = [ "render" "video" ];
    };
    audiobookshelf.extraGroups = [ "users" ];
    gatus = {
      isSystemUser = true;
      group = "gatus";
    };
  };

  systemd.tmpfiles.rules = [
    "Z /var/lib/jellyfin - jellyfin jellyfin -"
  ];

  # --- Systemd Units, Sockets & Timers ---
  systemd.sockets.luckperms-podman-postgresql = {
    description = "PostgreSQL access on the Wings Podman bridge";
    wantedBy = [ "sockets.target" ];
    requires = [ "podman-pelican-network.service" ];
    after = [ "podman-pelican-network.service" ];
    socketConfig = {
      ListenStream = "10.245.0.1:5432";
      BindToDevice = "pelican-pod0";
      NoDelay = true;
    };
  };

  systemd.services = {
    # Keep the directory inode stable for containers binding the Unix socket directory.
    postgresql.serviceConfig = {
      RuntimeDirectoryPreserve = "yes";
      ExecStartPre = lib.mkBefore [ "+${postgresSslSync}" ];
    };

    jellyfin = {
      conflicts = [ "docker-jellyfin.service" ];
      after = [ "docker-jellyfin.service" ];
      unitConfig.RequiresMountsFor = [ "/media/sda" "/media/md" ];
      preStart = ''
        ${pkgs.rsync}/bin/rsync -rlt --delete --chmod=Du=rwx,Dgo=rx,Fu=rw,Fgo=r \
          ${pkgs.jellyfin-web}/share/jellyfin-web/ /var/lib/jellyfin/web/
      '';
      # Preserve absolute paths stored by the container without creating /config on the host.
      serviceConfig.BindPaths = [ "/var/lib/jellyfin:/config" ];
      serviceConfig.BindReadOnlyPaths = [
        "${pkgs.jellyfin-ffmpeg}/bin:/usr/lib/jellyfin-ffmpeg"
      ];
    };

    audiobookshelf = lib.mkMerge [
      (guarded [ "docker-audiobookshelf-audiobookshelf-1.service" ])
      {
        unitConfig.RequiresMountsFor = [ "/media/sda" "/Books/AudioBooks" "/Podcasts" ];
        environment = {
          CONFIG_PATH = "/var/lib/audiobookshelf/config";
          METADATA_PATH = "/var/lib/audiobookshelf/metadata";
          TZ = "America/Chicago";
        };
        serviceConfig.BindPaths = [
          "/var/lib/audiobookshelf/config:/config"
          "/var/lib/audiobookshelf/metadata:/metadata"
          "/Books/AudioBooks:/audiobooks"
          "/Podcasts:/podcasts"
        ];
      }
    ];

    forgejo = lib.mkMerge [
      (guarded [ "docker-forgejo.service" ])
      {
        environment = {
          FORGEJO_WORK_DIR = lib.mkForce "/data/gitea";
          HOME = lib.mkForce "/data/git";
        };
        serviceConfig = {
          BindPaths = [ "/var/lib/forgejo:/data" ];
          # The retained SSH port 222 requires a capability in the host user namespace.
          AmbientCapabilities = [ "CAP_NET_BIND_SERVICE" ];
          CapabilityBoundingSet = lib.mkForce [ "CAP_NET_BIND_SERVICE" ];
          PrivateUsers = lib.mkForce false;
        };
      }
    ];

    uwsgi = guarded [ "docker-searxng.service" ];

    podman-authentik-server-1 = postgresClient;
    podman-authentik-worker-1 = postgresClient;
    podman-bitmagnet = postgresClient;
    postgresqlBackup-authentik.unitConfig.ConditionPathExists = ready;
    postgresqlBackup-bitmagnet.unitConfig.ConditionPathExists = ready;
    postgresqlBackup-forgejo.unitConfig.ConditionPathExists = ready;
    postgresqlBackup-freshrss.unitConfig.ConditionPathExists =
      "/var/lib/shared-mariadb-migration/ready";
    postgresqlBackup-pelican.unitConfig.ConditionPathExists =
      "/var/lib/shared-mariadb-migration/ready";
    podman-freshrss = {
      unitConfig.ConditionPathExists = "/var/lib/shared-mariadb-migration/ready";
      requires = [ "postgresql.target" ];
      after = [ "postgresql.target" ];
    };

    gatus = {
      requires = [ "postgresql.target" "postgresql-setup.service" ];
      after = [ "postgresql.target" "postgresql-setup.service" ];
      serviceConfig.DynamicUser = lib.mkForce false;
    };

    luckperms-podman-postgresql = {
      description = "Forward Wings Podman PostgreSQL connections to the native Unix socket";
      requires = [ "postgresql.target" ];
      after = [ "postgresql.target" ];
      serviceConfig = {
        ExecStart = "${pkgs.systemd}/lib/systemd/systemd-socket-proxyd /run/postgresql/.s.PGSQL.5432";
        DynamicUser = true;
        PrivateTmp = true;
        ProtectHome = true;
      };
    };

    # proxmox-admin = {
    #   description = "Configure the Proxmox administrator account";
    #   wantedBy = [ "multi-user.target" ];
    #   requires = [ "pve-cluster.service" ];
    #   after = [ "pve-cluster.service" ];
    #   path = [ config.services.proxmox-ve.package pkgs.jq ];
    #   serviceConfig = {
    #     Type = "oneshot";
    #     RemainAfterExit = true;
    #   };
    #   script = ''
    #     set -euo pipefail
    #     users=$(pveum user list --output-format json)
    #     existing=$(printf '%s' "$users" | jq -r '.[] | select(.userid == "ashlyn@pam") | .userid')
    #     if [ -z "$existing" ]; then
    #       pveum user add ashlyn@pam --enable 1
    #     else
    #       pveum user modify ashlyn@pam --enable 1
    #     fi
    #     pveum acl modify / --users ashlyn@pam --roles Administrator --propagate 1
    #   '';
    # };

    media-access = {
      description = "Grant ashlyn recursive access to media";
      wantedBy = [ "multi-user.target" ];
      before = [ "qbittorrent.service" ];
      unitConfig.RequiresMountsFor = [ "/media/sda" "/media/md" ];
      path = [ pkgs.acl pkgs.findutils ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
      };
      script = ''
        set -euo pipefail
        setfacl -R -P -m u:ashlyn:rwx /media
        find -P /media -type d -exec setfacl -m d:u:ashlyn:rwx {} +
      '';
    };

    qbittorrent = {
      requires = [ "media-access.service" ];
      after = [ "media-access.service" ];
      restartTriggers = [
        qbittorrentBaseConfig
        qbittorrentRenderConfig
      ];
      serviceConfig.ExecStartPre = [
        "+${lib.getExe qbittorrentRenderConfig}"
      ];
    };

    vaultwarden-backup = {
      description = "Back up Vaultwarden from xali.host over SSH";
      wants = [ "network-online.target" ];
      after = [ "network-online.target" ];
      serviceConfig = {
        User = "root";
        Group = "root";
        Type = "oneshot";
        ExecStart = lib.getExe vaultwardenBackup;
        UMask = "0077";
        TimeoutStartSec = "2h";
      };
    };
  };

  systemd.timers.vaultwarden-backup = {
    description = "Back up Vaultwarden every 12 hours";
    timerConfig = {
      OnCalendar = "*-*-* 00,12:00:00";
      Persistent = true;
      RandomizedDelaySec = "5min";
    };
    wantedBy = [ "timers.target" ];
  };
}
