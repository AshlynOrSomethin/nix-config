{ config, lib, pkgs, ... }:

let
  panel = config.services.pelican-panel;
  panelSocket = config.services.phpfpm.pools.${panel.phpfpm.poolName}.socket;

  # Translate nginx's htpasswd file to a Caddy basic_auth snippet at service start.
  # Fails closed with 503 if the file is missing or lacks bcrypt hashes.
  pipeweaverAuthSync = pkgs.writeShellScript "caddy-sync-pipeweaver-auth" ''
    set -euo pipefail
    src="/var/lib/nginx/pipeweaver.htpasswd"
    dst="/run/caddy/pipeweaver-auth.caddy"
    tmp="$dst.tmp"
    mkdir -p /run/caddy
    chmod 0750 /run/caddy
    chown root:caddy /run/caddy

    : > "$tmp"
    valid=0
    if [ -r "$src" ]; then
      while IFS=: read -r user hash _; do
        case "$user" in
          ""|\#*) continue ;;
        esac
        case "$hash" in
          '$2a$'*|'$2b$'*|'$2y$'*)
            printf '\t%s %s\n' "$user" "$hash" >> "$tmp"
            valid=1
            ;;
        esac
      done < "$src"
    fi

    if [ "$valid" -eq 1 ]; then
      {
        echo "basic_auth {"
        cat "$tmp"
        echo "}"
      } > "$dst"
    else
      echo 'respond "Basic auth requires bcrypt hash in /var/lib/nginx/pipeweaver.htpasswd" 503' > "$dst"
    fi
    rm -f "$tmp"
    chown root:caddy "$dst"
    chmod 0640 "$dst"
  '';

  mkProxy = upstream: {
    extraConfig = ''
      import pulsar_tls
      import security_headers
      encode zstd gzip
      reverse_proxy ${upstream}
    '';
  };

  mkUpstreamHostProxy = upstream: {
    extraConfig = ''
      import pulsar_tls
      import security_headers
      encode zstd gzip
      reverse_proxy ${upstream} {
        header_up Host {upstream_hostport}
      }
    '';
  };

  mkInsecureHttpsProxy = upstream: {
    extraConfig = ''
      import pulsar_tls
      import security_headers
      encode zstd gzip
      reverse_proxy ${upstream} {
        transport http {
          tls_insecure_skip_verify
        }
      }
    '';
  };

  mkBrowseSite = root: {
    extraConfig = ''
      import pulsar_tls
      import security_headers
      root * ${root}
      @blocked path_regexp (?i)\.(php|cgi|pl|py|sh)$
      respond @blocked 403
      file_server browse
    '';
  };

  reactBackendPorts = [ 9697 9698 9699 9700 ];
  reactBackendForwarders = lib.listToAttrs (map (port:
    lib.nameValuePair "http://10.245.0.1:${toString port}" {
      extraConfig = ''
        bind 10.245.0.1
        reverse_proxy 192.168.1.2:${toString port}
      '';
    }
  ) reactBackendPorts);
in
{
  # Keep the nginx group (GID 60) so /etc/ssl/pulsar.ltd remains readable by Caddy and Wings.
  users.groups.nginx.gid = config.ids.gids.nginx;
  users.users.caddy.extraGroups = [ "nginx" ];

  security.acme = {
    acceptTerms = true;
    certs."pulsar.ltd".webroot = "/var/lib/acme/acme-challenge";
  };

  systemd.services.caddy.serviceConfig = {
    RuntimeDirectory = "caddy";
    RuntimeDirectoryMode = "0750";
    ExecStartPre = [ "+${pipeweaverAuthSync}" ];
  };

  # Allow Caddy to bind 10.245.0.1 (pelican-pod0) before the first Wings container creates the bridge.
  boot.kernel.sysctl."net.ipv4.ip_nonlocal_bind" = 1;

  services.caddy = {
    enable = true;

    # Reusable snippets for the wildcard Cloudflare Origin cert and default security headers.
    extraConfig = ''
      (pulsar_tls) {
        tls /etc/ssl/pulsar.ltd/pulsar.ltd.pem /etc/ssl/pulsar.ltd/pulsar.ltd.key
      }

      (security_headers) {
        header {
          X-Frame-Options "SAMEORIGIN"
          X-Content-Type-Options "nosniff"
          X-XSS-Protection "1; mode=block"
          Referrer-Policy "no-referrer-when-downgrade"
        }
      }
    '';

    virtualHosts = reactBackendForwarders // {
      # --- pulsar apex (Let's Encrypt via security.acme so it gets its own cert tag) ---
      "http://pulsar.ltd".extraConfig = ''
        handle /.well-known/acme-challenge/* {
          root * /var/lib/acme/acme-challenge
          file_server
        }
        handle {
          redir https://{host}{uri} 308
        }
      '';

      "pulsar.ltd" = {
        useACMEHost = "pulsar.ltd";
        extraConfig = ''
          redir https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcROutSM0llXeSMRUPCenshNjvJGChk61g8mVvzImzRYGefpYRQDul6WMgg&s=10 302
        '';
      };

      # --- Core Active Services ---
      "audiobookshelf.pulsar.ltd" = mkProxy "127.0.0.1:13378";
      "authentik.pulsar.ltd" = mkProxy "127.0.0.1:9180";
      "bitmagnet.pulsar.ltd" = mkProxy "127.0.0.1:3333";
      "freshrss.pulsar.ltd" = mkProxy "127.0.0.1:9900";
      "git.pulsar.ltd" = mkProxy "127.0.0.1:3005";
      "grimmory.pulsar.ltd" = mkProxy "127.0.0.1:6060";
      "iqbit.pulsar.ltd" = mkProxy "127.0.0.1:8082";
      "jellyfin.pulsar.ltd" = mkProxy "127.0.0.1:8096";
      "jenkins.pulsar.ltd" = mkProxy "127.0.0.1:8081";
      "qbittorrent.pulsar.ltd" = mkProxy "127.0.0.1:8085";
      "react.pulsar.ltd" = mkProxy "192.168.1.2:9696";
      "vuetorrent.pulsar.ltd" = mkProxy "127.0.0.1:8085";
      "search.pulsar.ltd" = mkProxy "127.0.0.1:8842";
      "uptime.pulsar.ltd" = mkProxy "127.0.0.1:3001";

      # --- Pelican Panel (HTTPS + local :8080 for Gatus health check) ---
      "panel.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        encode zstd gzip
        root * ${panel.runtimeLocation}/public
        @dotfiles {
          path /.* */.*
          not path /.well-known/*
        }
        respond @dotfiles 403
        php_fastcgi unix/${panelSocket}
        file_server
        header {
          X-Content-Type-Options "nosniff"
          X-XSS-Protection "1; mode=block"
          X-Robots-Tag "none"
          X-Frame-Options "DENY"
          Referrer-Policy "same-origin"
          Content-Security-Policy "frame-ancestors 'self'"
        }
      '';

      ":8080".extraConfig = ''
        root * ${panel.runtimeLocation}/public
        php_fastcgi unix/${panelSocket}
        file_server
      '';

      # --- Pipeweaver (desktop audio UI with basic auth) ---
      "pipeweaver.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        import security_headers
        import /run/caddy/pipeweaver-auth.caddy
        reverse_proxy 192.168.1.3:14565 {
          header_up -Authorization
          flush_interval -1
        }
      '';

      # --- Additional Reverse Proxies ---
      "adguard.pulsar.ltd" = mkUpstreamHostProxy "127.0.0.1:79";
      "cah.pulsar.ltd" = mkUpstreamHostProxy "127.0.0.1:8819";
      "catbin.pulsar.ltd" = mkProxy "127.0.0.1:8042";
      "cockpit.pulsar.ltd" = mkInsecureHttpsProxy "https://127.0.0.1:9090";
      "code.pulsar.ltd" = mkProxy "127.0.0.1:8443";
      "dashy.pulsar.ltd" = mkUpstreamHostProxy "127.0.0.1:8090";
      "flaresolverr.pulsar.ltd" = mkProxy "127.0.0.1:8191";
      "fullrss.pulsar.ltd" = mkUpstreamHostProxy "127.0.0.1:8050";
      "gokapi.pulsar.ltd" = mkProxy "127.0.0.1:53842";
      "heimdall.pulsar.ltd" = mkUpstreamHostProxy "127.0.0.1:8090";
      "homarr.pulsar.ltd" = mkProxy "127.0.0.1:7575";
      "jellyseerr.pulsar.ltd" = mkProxy "127.0.0.1:5055";
      "jellyvue.pulsar.ltd" = mkProxy "127.0.0.1:8084";
      "kasm.pulsar.ltd" = mkInsecureHttpsProxy "https://127.0.0.1:8443";
      "lidarr.pulsar.ltd" = mkProxy "127.0.0.1:8686";
      "map.pulsar.ltd" = mkProxy "127.0.0.1:8100";
      "mealie.pulsar.ltd" = mkProxy "127.0.0.1:9000";
      "monopoly.pulsar.ltd" = mkInsecureHttpsProxy "https://127.0.0.1:6904";
      "paste.pulsar.ltd" = mkProxy "127.0.0.1:8042";
      "plex.pulsar.ltd" = mkProxy "127.0.0.1:32400";
      "portainer.pulsar.ltd" = mkInsecureHttpsProxy "https://127.0.0.1:9444";
      # "proxmox.pulsar.ltd" = mkInsecureHttpsProxy "https://127.0.0.1:8006";
      "radarr.pulsar.ltd" = mkProxy "127.0.0.1:7878";
      "send.pulsar.ltd" = mkProxy "127.0.0.1:1443";
      "sonarr.pulsar.ltd" = mkProxy "127.0.0.1:8989";
      "speedtest.pulsar.ltd" = mkUpstreamHostProxy "127.0.0.1:3000";
      "ssh.pulsar.ltd" = mkProxy "127.0.0.1:8888";
      "webmin.pulsar.ltd" = mkProxy "127.0.0.1:10000";
      "wizarr.pulsar.ltd" = mkProxy "127.0.0.1:5690";
      "zipline.pulsar.ltd" = {
        extraConfig = ''
          import pulsar_tls
          encode zstd gzip
          header {
            X-Frame-Options "SAMEORIGIN"
            X-Content-Type-Options "nosniff"
            Referrer-Policy "strict-origin-when-cross-origin"
            X-XSS-Protection "1; mode=block"
          }
          reverse_proxy 127.0.0.1:3000
        '';
      };

      "vaultwarden.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        encode zstd gzip
        header {
          X-Frame-Options "DENY"
          X-Content-Type-Options "nosniff"
          Referrer-Policy "no-referrer"
          X-XSS-Protection "1; mode=block"
        }
        reverse_proxy 127.0.0.1:1225
      '';

      # --- Static, Browse & Redirect Sites ---
      "archive.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        import security_headers
        encode zstd gzip

        handle /lunar* {
          root * /var/www/lunar.exe
          try_files {path} {path}/ /lunar.exe
          file_server
        }

        handle {
          root * /var/www/cloudgang
          try_files {path} {path}/ {path}.html /index.html
          file_server
        }
      '';

      "forumtestsite.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        redir https://www.youtube.com/watch?v=dQw4w9WgXcQ 302
      '';

      "media.pulsar.ltd" = mkBrowseSite "/media";
      "repo.pulsar.ltd" = mkBrowseSite "/var/www/repo";

      "roam.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        import security_headers
        encode zstd gzip
        root * /var/www/roam/dist/tmdb-streamer

        @nocache path_regexp (?i)\.(manifest|appcache|html?|xml|json)$
        header @nocache Cache-Control "no-cache"

        @assets path_regexp (?i)\.(css|js|woff2?|ttf|otf|eot|svg|jpg|jpeg|png|gif|ico)$
        header @assets Cache-Control "max-age=31536000, public"

        try_files {path} {path}/ /index.html
        file_server
      '';

      "spacebar.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        import security_headers

        handle /.well-known/spacebar {
          header Access-Control-Allow-Origin "*"
          header Content-Type "application/json"
          respond `{"api": "https://api.spacebar.chat/api/v9"}` 200
        }

        handle {
          respond 410
        }
      '';

      # --- Matrix ---
      "matrix.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        import security_headers

        @matrix path /_matrix* /_synapse/client*
        handle @matrix {
          reverse_proxy 127.0.0.1:8008
        }

        handle /.well-known/* {
          header Access-Control-Allow-Origin "*"
          header Access-Control-Allow-Methods "GET, POST, OPTIONS"
          header Access-Control-Allow-Headers "Content-Type, Authorization"
          @options method OPTIONS
          handle @options {
            header Access-Control-Max-Age "3600"
            respond 204
          }
          root * /usr/share/nginx/html
          file_server
        }
      '';

      "http://matrix.pulsar.ltd:8448".extraConfig = ''
        import security_headers
        @matrix path /_matrix* /_synapse/client*
        handle @matrix {
          reverse_proxy 127.0.0.1:8008
        }
      '';

      # --- Spotify (multi-upstream) ---
      "spotify.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        import security_headers
        encode zstd gzip
        header {
          X-Spotify-Vhost "1"
          Content-Security-Policy "default-src 'self' https: data: blob:; script-src 'self' 'unsafe-inline' 'unsafe-eval' https:; style-src 'self' 'unsafe-inline' https:; img-src 'self' https: data: blob:; font-src 'self' https: data:; connect-src 'self' https: wss:; frame-ancestors 'none';"
        }

        redir /api /api/ 301

        handle_path /api/* {
          reverse_proxy 127.0.0.1:2942
        }

        @api path /oauth/* /me /version /accounts* /spotify/* /global/* /users/* /socket.io/*
        handle @api {
          reverse_proxy 127.0.0.1:2942
        }

        handle {
          reverse_proxy 127.0.0.1:4685
        }
      '';

      # --- Legacy PHP Sites ---
      "auth.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        encode zstd gzip
        root * /var/www/2fauth/public
        @dotfiles {
          path /.* */.*
          not path /.well-known/*
        }
        respond @dotfiles 403
        php_fastcgi 127.0.0.1:9900
        file_server
        header {
          X-Frame-Options "DENY"
          X-Content-Type-Options "nosniff"
          Referrer-Policy "strict-origin-when-cross-origin"
          Permissions-Policy "geolocation=(), microphone=(), camera=()"
          X-XSS-Protection "1; mode=block"
        }
      '';

      "php.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        import security_headers
        encode zstd gzip
        root * /var/www/localhost/htdocs/phpmyadmin
        @blocked path /setup/* /doc/* /examples/* /sql/* /vendor/* /libraries/* /templates/* /.* */.*
        respond @blocked 403
        php_fastcgi 127.0.0.1:9900
        file_server
      '';

      "nextcloud.pulsar.ltd".extraConfig = ''
        import pulsar_tls
        import security_headers
        encode zstd gzip
        root * /usr/share/webapps/nextcloud

        redir /.well-known/carddav /remote.php/dav/ 301
        redir /.well-known/caldav /remote.php/dav/ 301
        redir /.well-known/* /index.php{uri} 301
        redir /remote /remote.php{uri} 301

        @blocked path /build/* /tests/* /config/* /lib/* /3rdparty/* /templates/* /data/* /.* /autotest* /occ* /issue* /indie* /db_* /console*
        respond @blocked 404

        php_fastcgi unix//run/php-fpm-legacy/nextcloud.sock {
          env front_controller_active true
          env modHeadersAvailable true
        }
        file_server
      '';
    };
  };
}
