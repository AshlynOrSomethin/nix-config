{ pkgs, inputs, ... }:

let
  chatBodyLogger = pkgs.buildGoModule {
    pname = "llama-chat-body-logger";
    version = "1.0.0";
    src = ./chat-body-logger;
    vendorHash = null;
  };
  sillyTavernConfig = pkgs.writeText "sillytavern-config.yaml" ''
    listen: false
    port: 36532
    whitelistMode: false
    enableUserAccounts: true
    enableDiscreetLogin: true
    sessionTimeout: 86400
    sso:
      authentikAuth: true
      trustedProxies:
        - 127.0.0.1
        - ::1
    hostWhitelist:
      enabled: true
      scan: true
      hosts:
        - tavern.pulsar.ltd
    forwardedHeaders:
      xRealIp: true
      xForwardedFor: true
    rateLimiting:
      preferRealIpHeader: true
    privateAddressWhitelist:
      enabled: true
      allowUnresolvedHosts: false
      allowedRanges:
        - '127.0.0.0/8'
        - '::1/128'
  '';
in
{
  imports = [
    ./nginx/nginx.nix
    ./nginx/sillytavern.nix
  ];

  services.nginx.enable = true;

  services.jellyfin = {
    enable = true;
    package = pkgs.jellyfin.overrideAttrs (old: {
      makeWrapperArgs = map (arg:
        if arg == "--webdir=${pkgs.jellyfin-web}/share/jellyfin-web"
        then "--webdir=/var/lib/jellyfin/web"
        else arg
      ) old.makeWrapperArgs;
    });
    openFirewall = true;
    dataDir = "/var/lib/jellyfin/data";
    configDir = "/var/lib/jellyfin";
    cacheDir = "/var/lib/jellyfin/cache";
    logDir = "/var/lib/jellyfin/log";
  };
  environment.systemPackages = [ pkgs.jellyfin-ffmpeg ];
  users.users.jellyfin = {
    # Keep access to media-side trickplay files created by the old container.
    uid = 980;
    extraGroups = [ "render" "video" ];
  };
  systemd.tmpfiles.rules = [
    "Z /var/lib/jellyfin - jellyfin jellyfin -"
  ];
  systemd.services.jellyfin = {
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

  services.udisks2.enable = true;
  services.fprintd.enable = true;
  services.printing.enable = true;

  services.openssh = {
    enable = true;
    settings = {
      PasswordAuthentication = true;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
      AllowUsers = [ "ashlyn" ];
      MaxAuthTries = 5;
      PerSourcePenalties = "crash:3600s authfail:3600s max:86400s";
    };
  };

  systemd.services.llama-gemma4 = {
    description = "llama.cpp Gemma4 26B-A4B Balanced";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      Type = "simple";
      WorkingDirectory = "/var/lib/strata/models/gemma4-balanced";
      User = "ashlyn";
      Group = "users";
      ExecStart = "${pkgs.llama-cpp}/bin/llama-server --model /var/lib/strata/models/gemma4-balanced/Gemma4-26B-A4B-Uncensored-HauhauCS-Balanced-Q8_K_P.gguf --mmproj /var/lib/strata/models/gemma4-balanced/mmproj-Gemma4-26B-A4B-Uncensored-HauhauCS-Balanced-f16.gguf --jinja --chat-template-kwargs '{\"enable_thinking\":false}' --ctx-size 32768 --host 127.0.0.1 --port 36530 --alias gemma4-26b-a4b --n-gpu-layers 0 --threads 32 --threads-batch 32 --parallel 1 --n-predict 8192 --no-webui";
      Restart = "on-failure";
      RestartSec = "10";
      LimitNOFILE = "1048576";
    };
  };

  systemd.services.llama-chat-body-logger = {
    description = "OpenAI-compatible chat body logger";
    wantedBy = [ "multi-user.target" ];
    after = [ "llama-gemma4.service" ];
    requires = [ "llama-gemma4.service" ];
    serviceConfig = {
      Type = "simple";
      User = "ashlyn";
      Group = "users";
      ExecStart = "${chatBodyLogger}/bin/chat-body-logger";
      Restart = "on-failure";
      RestartSec = "2";
      LogsDirectory = "strata-chat";
      LogsDirectoryMode = "0700";
      Environment = "CHAT_BODY_LOG_DIR=/var/log/strata-chat";
      UMask = "0077";
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
    };
  };

  users.groups.sillytavern = { };
  users.users.sillytavern = {
    isSystemUser = true;
    group = "sillytavern";
    home = "/var/lib/sillytavern";
    createHome = true;
  };

  systemd.services.sillytavern = {
    description = "SillyTavern roleplay web interface";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      Type = "simple";
      User = "sillytavern";
      Group = "sillytavern";
      StateDirectory = "sillytavern";
      StateDirectoryMode = "0700";
      WorkingDirectory = "/var/lib/sillytavern";
      Environment = [
        "HOME=/var/lib/sillytavern"
        "NODE_ENV=production"
      ];
      ExecStartPre = "${pkgs.coreutils}/bin/install -D -m 0600 ${sillyTavernConfig} /var/lib/sillytavern/.local/share/SillyTavern/config.yaml";
      ExecStart = "${pkgs.sillytavern}/bin/sillytavern";
      Restart = "on-failure";
      RestartSec = "5";
      UMask = "0077";
      NoNewPrivileges = true;
      PrivateTmp = true;
      ProtectSystem = "strict";
      ProtectHome = true;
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

}
