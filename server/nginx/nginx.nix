{ config, lib, pkgs, ... }:

{
  # Vhosts retain the backup's web roots and upstreams; restore those separately.
  # Pelican uses the existing NixOS runtime directory and PHP-FPM pool.
  security.acme.acceptTerms = true;

  # Nginx waits for ACME certificates and ACME reloads it directly.
  systemd.services.nginx-config-reload.wantedBy = lib.mkForce [ ];

  services.nginx = {
    # TLS files stay outside the Nix store; nginx needs read access to them.
    additionalModules = [ pkgs.nginxModules.fancyindex ];
    mapHashBucketSize = 128;
    workerProcesses = "auto";
    eventsConfig = ''
      worker_connections 1024;
      multi_accept on;
    '';
    logError = "/var/log/nginx/error.log warn";
    defaultMimeTypes = "${pkgs.nginx}/conf/mime.types";
    typesHashMaxSize = 4096;
    serverNamesHashBucketSize = 128;
    clientMaxBodySize = "1m";
    serverTokens = true;
    recommendedOptimisation = true;
    sslProtocols = "TLSv1.2 TLSv1.3";
    sslCiphers = null;

    commonHttpConfig = ''
      variables_hash_max_size 2048;
      variables_hash_bucket_size 128;

      access_log /var/log/nginx/access.log combined;

      gzip on;
      gzip_comp_level 5;
      gzip_min_length 256;
      gzip_proxied any;
      gzip_vary on;
      gzip_types text/plain text/css text/javascript application/javascript
        application/json application/xml application/xml+rss font/woff2 image/svg+xml;

      ssl_prefer_server_ciphers on;
      ssl_session_cache shared:SSL:50m;
      ssl_session_timeout 1d;

      add_header X-Frame-Options SAMEORIGIN;
      add_header X-Content-Type-Options nosniff;
      add_header X-XSS-Protection "1; mode=block";
      add_header Referrer-Policy no-referrer-when-downgrade;
    '';

    virtualHosts = {
      # --- adguard ---
      "adguard.pulsar.ltd-http" = {
        serverName = "adguard.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = adguard.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://pulsar.ltd$request_uri;
        '';
      };
      "adguard.pulsar.ltd" = {
        serverName = "adguard.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:79/";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host 127.0.0.1:79;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $http_host;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Real-IP $remote_addr;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/pulsar.ltd.access.log;
        '';
      };

      # --- archive ---
      "archive.pulsar.ltd" = {
        serverName = "archive.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        root = "/var/www/cloudgang";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          tryFiles = "$uri $uri/ /index.html";
        };
        locations."~ \"^/(admin_chat|announcements|rules|ticket_support|welcoming|roles|close_friends|quotes|general|games|bot_commands|therapy_session|no_mic|tiktok|poems|scrunchie_talk|foodies|pet_appreciation|boba|alcohol_spam|anime|face_reveal|music|fan_arts|marriage_proposals|memes|media|movie_suggestion|admin_commands|tickets|caught_in_4k|dyno_updates)$\"" = {
          priority = 101;
          tryFiles = "$uri $uri/ /$1.html";
        };
        locations."/lunar" = {
          priority = 102;
          root = "/var/www/lunar.exe";
          index = "lunar.exe";
          tryFiles = "$uri $uri/ /lunar.exe";
        };
        extraConfig = ''
          index index.html;
        '';
      };
      "archive.pulsar.ltd-http" = {
        serverName = "archive.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = archive.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://archive.pulsar.ltd$request_uri;
        '';
      };

      # --- audiobookshelf ---
      "audiobookshelf.pulsar.ltd" = {
        http2 = true;
        serverName = "audiobookshelf.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:13378";
          extraConfig = ''
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header Host $host;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_http_version 1.1;
            proxy_redirect http:// https://;
            client_max_body_size 10240M;
          '';
        };
        extraConfig = ''
          ssl_protocols TLSv1.2 TLSv1.3;
          access_log /var/log/nginx/audiobookshelf.access.log;
          error_log /var/log/nginx/audiobookshelf.error.log;
        '';
      };

      # --- auth ---
      "auth.pulsar.ltd-http" = {
        serverName = "auth.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "auth.pulsar.ltd" = {
        http2 = true;
        serverName = "auth.pulsar.ltd";
        root = "/var/www/2fauth/public";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          tryFiles = "$uri $uri/ /index.php?$query_string";
        };
        locations."~ \\.php$" = {
          priority = 101;
          extraConfig = ''
            include ${pkgs.nginx}/conf/fastcgi_params;
            fastcgi_param SCRIPT_FILENAME $realpath_root$fastcgi_script_name;
            fastcgi_param DOCUMENT_ROOT $realpath_root;
            fastcgi_pass 127.0.0.1:9900;
            fastcgi_read_timeout 300;
          '';
        };
        locations."~ /\\.(?!well-known).*" = {
          priority = 102;
          extraConfig = ''
            deny all;
          '';
        };
        locations."= /favicon.ico" = {
          priority = 103;
          extraConfig = ''
            access_log off;
            log_not_found off;
          '';
        };
        locations."= /robots.txt" = {
          priority = 104;
          extraConfig = ''
            access_log off;
            log_not_found off;
          '';
        };
        extraConfig = ''
          index index.php;
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_prefer_server_ciphers off;
          charset utf-8;
          add_header X-Frame-Options "DENY" always;
          add_header X-Content-Type-Options "nosniff" always;
          add_header Referrer-Policy "strict-origin-when-cross-origin" always;
          add_header Permissions-Policy "geolocation=(), microphone=(), camera=()" always;
          add_header X-XSS-Protection "1; mode=block";
        '';
      };

      # --- authentik ---
      "authentik.pulsar.ltd-http" = {
        serverName = "authentik.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "authentik.pulsar.ltd" = {
        http2 = true;
        serverName = "authentik.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."^~ /outpost.goauthentik.io/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:9180";
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_http_version 1.1;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
          '';
        };
        locations."/" = {
          priority = 101;
          proxyPass = "http://127.0.0.1:9180";
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_http_version 1.1;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
          '';
        };
        extraConfig = ''
          client_max_body_size 50M;
        '';
      };

      # --- bitmagnet ---
      "bitmagnet.pulsar.ltd-http" = {
        serverName = "bitmagnet.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "bitmagnet.pulsar.ltd" = {
        http2 = true;
        serverName = "bitmagnet.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:3333";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
          '';
        };
        extraConfig = ''
          client_max_body_size 50M;
        '';
      };

      # --- cah ---
      "cah.pulsar.ltd-http" = {
        serverName = "cah.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = cah.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          if ($host = heimdall.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://cah.pulsar.ltd$request_uri;
        '';
      };
      "cah.pulsar.ltd" = {
        serverName = "cah.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8819/";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host 127.0.0.1:8819;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $http_host;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Real-IP $remote_addr;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/heimdall.pulsar.ltd.access.log;
        '';
      };

      # --- catbin ---
      "catbin.pulsar.ltd-http" = {
        serverName = "catbin.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "catbin.pulsar.ltd" = {
        http2 = true;
        serverName = "catbin.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8042";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_read_timeout 300;
            proxy_send_timeout 300;
          '';
        };
        extraConfig = ''
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_prefer_server_ciphers off;
          add_header X-Frame-Options SAMEORIGIN always;
          add_header X-Content-Type-Options nosniff always;
          add_header Referrer-Policy strict-origin-when-cross-origin always;
          client_max_body_size 50M;
          add_header X-XSS-Protection "1; mode=block";
        '';
      };

      # --- cockpit ---
      "cockpit.pulsar.ltd" = {
        serverName = "cockpit.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "https://127.0.0.1:9090";
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_http_version 1.1;
            proxy_buffering off;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection $connection_upgrade;
            gzip off;
          '';
        };
        extraConfig = ''
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_prefer_server_ciphers on;
          ssl_ciphers HIGH:!aNULL:!MD5;
        '';
      };

      # --- code ---
      "code.pulsar.ltd-http" = {
        serverName = "code.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "code.pulsar.ltd" = {
        serverName = "code.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8443";
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto https;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection $connection_upgrade;
            proxy_http_version 1.1;
            proxy_buffering off;
            proxy_request_buffering off;
          '';
        };
        extraConfig = ''
          gzip off;
          client_max_body_size 0;
          proxy_set_header Upgrade $http_upgrade;
          proxy_set_header Connection $connection_upgrade;
          proxy_http_version 1.1;
          proxy_read_timeout 3600s;
          proxy_send_timeout 3600s;
          proxy_buffering off;
        '';
      };

      # --- dashy ---
      "dashy.pulsar.ltd-http" = {
        serverName = "dashy.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = dashy.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://dashy.pulsar.ltd$request_uri;
        '';
      };
      "dashy.pulsar.ltd" = {
        serverName = "dashy.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8090/";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host 127.0.0.1:8090;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $http_host;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Real-IP $remote_addr;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/dashy.pulsar.ltd.access.log;
        '';
      };

      # --- flaresolverr ---
      "flaresolverr.pulsar.ltd-http" = {
        serverName = "flaresolverr.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = flaresolverr.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://flaresolverr.pulsar.ltd$request_uri;
        '';
      };
      "flaresolverr.pulsar.ltd" = {
        serverName = "flaresolverr.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8191";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_read_timeout 300;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Real-PORT $remote_port;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/heimdall.pulsar.ltd.access.log;
        '';
      };

      # --- forum ---
      "forumtestsite.pulsar.ltd-http" = {
        serverName = "forumtestsite.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = forumtestsite.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://$host$request_uri;
        '';
      };
      "forumtestsite.pulsar.ltd" = {
        http2 = true;
        serverName = "forumtestsite.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
        ];
        extraConfig = ''
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_prefer_server_ciphers on;
          ssl_ciphers HIGH:!aNULL:!MD5;
          return 302 https://www.youtube.com/watch?v=dQw4w9WgXcQ;
          access_log /var/log/nginx/forumtestsite.pulsar.ltd.access.log;
          error_log /var/log/nginx/forumtestsite.pulsar.ltd.error.log;
        '';
      };

      # --- freshrss ---
      "freshrss.pulsar.ltd" = {
        http2 = true;
        serverName = "freshrss.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        root = "/usr/share/webapps/freshrss/1.28.1/htdocs";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          tryFiles = "$uri $uri/ /index.php?$query_string";
        };
        locations."~ \\.php$" = {
          priority = 101;
          extraConfig = ''
            include ${pkgs.nginx}/conf/fastcgi_params;
            fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
            fastcgi_index index.php;
            fastcgi_pass 127.0.0.1:9900;
          '';
        };
        extraConfig = ''
          index index.php index.html;
        '';
      };

      # --- fullrss ---
      "fullrss.pulsar.ltd-http" = {
        serverName = "fullrss.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = fullrss.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://fullrss.pulsar.ltd$request_uri;
        '';
      };
      "fullrss.pulsar.ltd" = {
        serverName = "fullrss.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8050/";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host 127.0.0.1:8050;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $http_host;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Real-IP $remote_addr;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/fullrss.pulsar.ltd.access.log;
        '';
      };

      # --- git ---
      "git.pulsar.ltd" = {
        http2 = true;
        serverName = "git.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:3005";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_read_timeout 300;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto https;
            proxy_redirect off;
          '';
        };
        extraConfig = ''
          client_max_body_size 512M;
        '';
      };

      # --- gokapi ---
      "gokapi.pulsar.ltd-http" = {
        serverName = "gokapi.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = gokapi.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://$server_name$request_uri;
        '';
      };
      "gokapi.pulsar.ltd" = {
        http2 = true;
        serverName = "gokapi.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:53842";
        };
        extraConfig = ''
          proxy_set_header Referer $http_referer;
          proxy_set_header Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Real-Port $remote_port;
          proxy_set_header X-Forwarded-Host $host:$remote_port;
          proxy_set_header X-Forwarded-Server $host;
          proxy_set_header X-Forwarded-Port $remote_port;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_set_header X-Forwarded-Ssl on;
        '';
      };

      # --- grimmory ---
      "grimmory.pulsar.ltd" = {
        http2 = true;
        serverName = "grimmory.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:6060";
          extraConfig = ''
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header Host $host;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_http_version 1.1;
            proxy_redirect http:// https://;
            client_max_body_size 10240M;
          '';
        };
        extraConfig = ''
          ssl_protocols TLSv1.2 TLSv1.3;
          access_log /var/log/nginx/grimmory.access.log;
          error_log /var/log/nginx/grimmory.error.log;
        '';
      };

      # --- heimdall ---
      "heimdall.pulsar.ltd-http" = {
        serverName = "heimdall.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = heimdall.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://heimdall.pulsar.ltd$request_uri;
        '';
      };
      "heimdall.pulsar.ltd" = {
        serverName = "heimdall.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8090/";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host 127.0.0.1:8090;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $http_host;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Real-IP $remote_addr;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/heimdall.pulsar.ltd.access.log;
        '';
      };

      # --- homarr ---
      "homarr.pulsar.ltd-http" = {
        serverName = "homarr.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = homarr.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          if ($host = pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://pulsar.ltd$request_uri;
        '';
      };
      "homarr.pulsar.ltd" = {
        serverName = "homarr.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:7575";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_read_timeout 300;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Real-PORT $remote_port;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/heimdall.pulsar.ltd.access.log;
        '';
      };

      # --- iqbit ---
      "iqbit.pulsar.ltd-http" = {
        serverName = "iqbit.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = iqbit.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://qbittorrent.pulsar.ltd$request_uri;
        '';
      };
      "iqbit.pulsar.ltd" = {
        serverName = "iqbit.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8082/";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $http_host;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Real-IP $remote_addr;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/qbittorrent.pulsar.ltd.access.log;
        '';
      };

      # --- jellyfin ---
      "jellyfin.pulsar.ltd-http" = {
        serverName = "jellyfin.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = jellyfin.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://jellyfin.pulsar.ltd$request_uri;
        '';
      };
      "jellyfin.pulsar.ltd" = {
        serverName = "jellyfin.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8096";
        };
      };

      # --- jellyseer ---
      "jellyseerr.pulsar.ltd-http" = {
        serverName = "jellyseerr.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = jellyseerr.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://$server_name$request_uri;
        '';
      };
      "jellyseerr.pulsar.ltd" = {
        http2 = true;
        serverName = "jellyseerr.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:5055";
        };
        extraConfig = ''
          proxy_set_header Referer $http_referer;
          proxy_set_header Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Real-Port $remote_port;
          proxy_set_header X-Forwarded-Host $host:$remote_port;
          proxy_set_header X-Forwarded-Server $host;
          proxy_set_header X-Forwarded-Port $remote_port;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_set_header X-Forwarded-Ssl on;
        '';
      };

      # --- jellyvue ---
      "jellyvue.pulsar.ltd-http" = {
        serverName = "jellyvue.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = jellyvue.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://jellyvue.pulsar.ltd$request_uri;
        '';
      };
      "jellyvue.pulsar.ltd" = {
        serverName = "jellyvue.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8084";
        };
      };

      # --- kasm ---
      "kasm.pulsar.ltd" = {
        serverName = "kasm.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "https://127.0.0.1:8443";
          extraConfig = ''
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_http_version 1.1;
            proxy_read_timeout 1800s;
            proxy_send_timeout 1800s;
            proxy_connect_timeout 1800s;
            proxy_buffering off;
            client_max_body_size 10M;
          '';
        };
      };

      # --- lidarr ---
      "lidarr.pulsar.ltd-http" = {
        serverName = "lidarr.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = lidarr.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://lidarr.pulsar.ltd$request_uri;
        '';
      };
      "lidarr.pulsar.ltd" = {
        serverName = "lidarr.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8686";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_read_timeout 300;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Real-PORT $remote_port;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/heimdall.pulsar.ltd.access.log;
        '';
      };

      # --- localhost ---
      "localhost-http" = {
        serverName = "localhost";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        default = true;
        locations."/" = {
          priority = 100;
          root = "${pkgs.nginx}/html";
          index = "index.html index.htm";
        };
        locations."= /50x.html" = {
          priority = 101;
          root = "${pkgs.nginx}/html";
        };
        extraConfig = ''
          error_page 500 502 503 504 /50x.html;
        '';
      };

      # --- map ---
      "map.pulsar.ltd-http" = {
        serverName = "map.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = map.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://map.pulsar.ltd$request_uri;
        '';
      };
      "map.pulsar.ltd" = {
        serverName = "map.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8100";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_read_timeout 300;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Real-PORT $remote_port;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/heimdall.pulsar.ltd.access.log;
        '';
      };

      # --- matrix ---
      "matrix.pulsar.ltd" = {
        serverName = "matrix.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 8448; ssl = false; extraParameters = [ "default_server" ]; }
          { addr = "[::]"; port = 8448; ssl = false; extraParameters = [ "default_server" ]; }
          { addr = "[::]"; port = 443; ssl = true; extraParameters = [ "ipv6only=on" ]; }
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."~ ^(/_matrix|/_synapse/client)" = {
          priority = 100;
          proxyPass = "http://localhost:8008";
          extraConfig = ''
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header Host $host:$server_port;
            client_max_body_size 50M;
            proxy_http_version 1.1;
          '';
        };
        locations."^~ /.well-known/" = {
          priority = 101;
          root = "/usr/share/nginx/html";
          tryFiles = "$uri $uri/ =404";
          extraConfig = ''
            add_header 'Access-Control-Allow-Origin' '*';
            add_header 'Access-Control-Allow-Methods' 'GET, POST, OPTIONS';
            add_header 'Access-Control-Allow-Headers' 'Content-Type, Authorization';
            if ($request_method = 'OPTIONS') {
              add_header 'Access-Control-Allow-Origin' '*';
              add_header 'Access-Control-Allow-Methods' 'GET, POST, OPTIONS';
              add_header 'Access-Control-Allow-Headers' 'Content-Type, Authorization';
              add_header 'Content-Length' 0;
              add_header 'Access-Control-Max-Age' 3600;
              return 204;
              add_header X-Frame-Options SAMEORIGIN;
              add_header X-Content-Type-Options nosniff;
              add_header X-XSS-Protection "1; mode=block";
              add_header Referrer-Policy no-referrer-when-downgrade;
            }
            add_header X-Frame-Options SAMEORIGIN;
            add_header X-Content-Type-Options nosniff;
            add_header X-XSS-Protection "1; mode=block";
            add_header Referrer-Policy no-referrer-when-downgrade;
          '';
        };
      };

      # --- mealie ---
      "mealie.pulsar.ltd-http" = {
        serverName = "mealie.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = mealie.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://mealie.pulsar.ltd$request_uri;
        '';
      };
      "mealie.pulsar.ltd" = {
        serverName = "mealie.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:9000";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_read_timeout 300;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Real-PORT $remote_port;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/heimdall.pulsar.ltd.access.log;
        '';
      };

      # --- media ---
      "media.pulsar.ltd-http" = {
        serverName = "media.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = media.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://$host$request_uri;
        '';
      };
      "media.pulsar.ltd" = {
        serverName = "media.pulsar.ltd";
        root = "/media";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          extraConfig = ''
            autoindex off;
            fancyindex on;
            fancyindex_exact_size off;
            fancyindex_localtime on;
            fancyindex_header "/Nginx-Fancyindex/header.html";
            fancyindex_footer "/Nginx-Fancyindex/footer.html";
            fancyindex_ignore "Nginx-Fancyindex";
            fancyindex_ignore "examplefile.html";
          '';
        };
        locations."~* \\.(php|cgi|pl|py|sh)$" = {
          priority = 101;
          extraConfig = ''
            deny all;
          '';
        };
        extraConfig = ''
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_prefer_server_ciphers on;
          ssl_ciphers HIGH:!aNULL:!MD5;
          access_log /var/log/nginx/media.pulsar.ltd.access.log;
          error_log /var/log/nginx/media.pulsar.ltd.error.log;
        '';
      };

      # --- monopoly ---
      "monopoly.pulsar.ltd-http" = {
        serverName = "monopoly.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = monopoly.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://$server_name$request_uri;
        '';
      };
      "monopoly.pulsar.ltd" = {
        http2 = true;
        serverName = "monopoly.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "https://127.0.0.1:6904";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header Referer $http_referer;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
          '';
        };
        extraConfig = ''
          proxy_set_header Referer $http_referer;
          proxy_set_header Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Real-Port $remote_port;
          proxy_set_header X-Forwarded-Host $host:$remote_port;
          proxy_set_header X-Forwarded-Server $host;
          proxy_set_header X-Forwarded-Port $remote_port;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_set_header X-Forwarded-Ssl on;
        '';
      };

      # --- nextcloud ---
      "nextcloud.pulsar.ltd-http" = {
        serverName = "nextcloud.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = nextcloud.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://$server_name$request_uri;
        '';
      };
      "nextcloud.pulsar.ltd" = {
        http2 = true;
        serverName = "nextcloud.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        root = "/usr/share/webapps/nextcloud";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
        ];
        locations."= /" = {
          priority = 100;
          extraConfig = ''
            if ( $http_user_agent ~ ^DavClnt ) {
              return 302 /remote.php/webdav/$is_args$args;
            }
          '';
        };
        locations."= /robots.txt" = {
          priority = 101;
          extraConfig = ''
            allow all;
            log_not_found off;
            access_log off;
          '';
        };
        locations."^~ /.well-known" = {
          priority = 102;
          extraConfig = ''
            location = /.well-known/carddav {
              return 301 /remote.php/dav/;
            }
            location = /.well-known/caldav {
              return 301 /remote.php/dav/;
            }
            location /.well-known/acme-challenge {
              try_files $uri $uri/ =404;
            }
            location /.well-known/pki-validation {
              try_files $uri $uri/ =404;
            }
            return 301 /index.php$request_uri;
          '';
        };
        locations."~ ^/(?:build|tests|config|lib|3rdparty|templates|data)(?:$|/)" = {
          priority = 103;
          extraConfig = ''
            return 404;
          '';
        };
        locations."~ ^/(?:\\.|autotest|occ|issue|indie|db_|console)" = {
          priority = 104;
          extraConfig = ''
            return 404;
          '';
        };
        locations."~ \\.php(?:$|/)" = {
          priority = 105;
          tryFiles = "$fastcgi_script_name =404";
          extraConfig = ''
            fastcgi_pass unix:/run/php-fpm-legacy/nextcloud.sock;
            rewrite ^/(?!index|remote|public|cron|core\/ajax\/update|status|ocs\/v[12]|updater\/.+|oc[ms]-provider\/.+|.+\/richdocumentscode\/proxy) /index.php$request_uri;
            fastcgi_split_path_info ^(.+?\.php)(/.*)$;
            set $path_info $fastcgi_path_info;
            include ${pkgs.nginx}/conf/fastcgi_params;
            fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
            fastcgi_param PATH_INFO $path_info;
            fastcgi_param HTTPS on;
            fastcgi_param modHeadersAvailable true;
            fastcgi_param front_controller_active true;
            fastcgi_intercept_errors on;
            fastcgi_request_buffering off;
            fastcgi_max_temp_file_size 0;
          '';
        };
        locations."~ \\.(?:css|js|svg|gif|map)$" = {
          priority = 106;
          tryFiles = "$uri /index.php$request_uri";
          extraConfig = ''
            expires 6M;
            access_log off;
          '';
        };
        locations."~ \\.woff2?$" = {
          priority = 107;
          tryFiles = "$uri /index.php$request_uri";
          extraConfig = ''
            expires 7d;
            access_log off;
          '';
        };
        locations."/remote" = {
          priority = 108;
          extraConfig = ''
            return 301 /remote.php$request_uri;
          '';
        };
        locations."/" = {
          priority = 109;
          tryFiles = "$uri $uri/ /index.php$request_uri";
        };
        extraConfig = ''
          client_max_body_size 512M;
          fastcgi_buffers 64 4K;
          include ${config.services.nginx.defaultMimeTypes};
          types {
            application/javascript mjs;
          }
          gzip on;
          gzip_vary on;
          gzip_comp_level 4;
          gzip_min_length 256;
          gzip_proxied expired no-cache no-store private no_last_modified no_etag auth;
          gzip_types application/atom+xml application/javascript application/json application/ld+json application/manifest+json application/rss+xml application/vnd.geo+json application/vnd.ms-fontobject application/x-font-ttf application/x-web-app-manifest+json application/xhtml+xml application/xml font/opentype image/bmp image/svg+xml image/x-icon text/cache-manifest text/css text/plain text/vcard text/vnd.rim.location.xloc text/vtt text/x-component text/x-cross-domain-policy;
          add_header Referrer-Policy "no-referrer" always;
          add_header X-Content-Type-Options "nosniff" always;
          add_header X-Download-Options "noopen" always;
          add_header X-Frame-Options "SAMEORIGIN" always;
          add_header X-Permitted-Cross-Domain-Policies "none" always;
          add_header X-Robots-Tag "none" always;
          add_header X-XSS-Protection "1; mode=block" always;
          fastcgi_hide_header X-Powered-By;
          index index.php index.html /index.php$request_uri;
        '';
      };

      # --- paste ---
      "paste.pulsar.ltd-http" = {
        serverName = "paste.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "paste.pulsar.ltd" = {
        http2 = true;
        serverName = "paste.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8042";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_read_timeout 300;
            proxy_send_timeout 300;
          '';
        };
        extraConfig = ''
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_prefer_server_ciphers off;
          add_header X-Frame-Options SAMEORIGIN always;
          add_header X-Content-Type-Options nosniff always;
          add_header Referrer-Policy strict-origin-when-cross-origin always;
          client_max_body_size 50M;
          add_header X-XSS-Protection "1; mode=block";
        '';
      };

      # --- pelican ---
      "panel.pulsar.ltd-http" = {
        serverName = "panel.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = panel.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://$server_name$request_uri;
        '';
      };
      "panel.pulsar.ltd" = {
        serverName = "panel.pulsar.ltd";
        root = config.services.pelican-panel.runtimeLocation + "/public";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          tryFiles = "$uri $uri/ /index.php?$query_string";
        };
        locations."~ \\.php$" = {
          priority = 101;
          extraConfig = ''
            include ${pkgs.nginx}/conf/fastcgi_params;
            fastcgi_pass unix:${config.services.phpfpm.pools.${config.services.pelican-panel.phpfpm.poolName}.socket};
            fastcgi_index index.php;
            fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
            fastcgi_param PHP_VALUE "upload_max_filesize = 100M\n post_max_size = 100M";
            fastcgi_param HTTP_PROXY "";
            fastcgi_connect_timeout 300;
            fastcgi_send_timeout 300;
            fastcgi_read_timeout 300;
            fastcgi_buffer_size 16k;
            fastcgi_buffers 4 16k;
            fastcgi_intercept_errors off;
          '';
        };
        locations."~ /\\.(?!well-known).*" = {
          priority = 102;
          extraConfig = ''
            deny all;
          '';
        };
        extraConfig = ''
          index index.php;
          access_log /var/log/nginx/pelican.app-access.log;
          error_log /var/log/nginx/pelican.app-error.log warn;
          add_header X-Content-Type-Options "nosniff";
          add_header X-XSS-Protection "1; mode=block";
          add_header X-Robots-Tag "none";
          add_header X-Frame-Options "DENY";
          add_header Referrer-Policy "same-origin";
          add_header Content-Security-Policy "frame-ancestors 'self'";
          client_max_body_size 100m;
          client_body_timeout 120s;
          sendfile off;
        '';
      };

      # --- php ---
      "php.pulsar.ltd-http" = {
        serverName = "php.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        locations."^~ /.well-known/acme-challenge/" = {
          priority = 100;
          root = "/var/www/localhost/htdocs";
        };
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "php.pulsar.ltd" = {
        http2 = true;
        serverName = "php.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        root = "/var/www/localhost/htdocs/phpmyadmin";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
        ];
        locations."~* ^/(?:setup|doc|examples|sql)/" = {
          priority = 100;
          extraConfig = ''
            deny all;
          '';
        };
        locations."~* ^/(?:vendor|libraries|templates)/" = {
          priority = 101;
          extraConfig = ''
            deny all;
          '';
        };
        locations."/" = {
          priority = 102;
          tryFiles = "$uri $uri/ /index.php?$args";
        };
        locations."~ \\.php$" = {
          priority = 103;
          extraConfig = ''
            include ${pkgs.nginx}/conf/fastcgi_params;
            fastcgi_param SCRIPT_FILENAME $document_root$fastcgi_script_name;
            fastcgi_index index.php;
            fastcgi_pass 127.0.0.1:9900;
          '';
        };
        locations."~ /\\." = {
          priority = 104;
          extraConfig = ''
            deny all;
          '';
        };
        extraConfig = ''
          index index.php;
          access_log /var/log/nginx/php.pulsar.ltd.access.log;
          error_log /var/log/nginx/php.pulsar.ltd.error.log;
          client_max_body_size 64m;
        '';
      };

      # --- pipeweaver ---
      "pipeweaver.pulsar.ltd-http" = {
        serverName = "pipeweaver.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };

      "pipeweaver.pulsar.ltd" = {
        serverName = "pipeweaver.pulsar.ltd";
        http2 = true;
        onlySSL = true;
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        basicAuthFile = "/var/lib/nginx/pipeweaver.htpasswd";
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://192.168.1.3:14565";
          proxyWebsockets = true;
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header Authorization "";
            proxy_buffering off;
            proxy_read_timeout 3600s;
            proxy_send_timeout 3600s;
          '';
        };
      };

      # --- plex ---
      "plex.pulsar.ltd-http" = {
        serverName = "plex.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = plex.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://plex.pulsar.ltd$request_uri;
        '';
      };
      "plex.pulsar.ltd" = {
        serverName = "plex.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:32400";
        };
      };

      # --- portainer ---
      "portainer.pulsar.ltd-http" = {
        serverName = "portainer.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "portainer.pulsar.ltd" = {
        http2 = true;
        serverName = "portainer.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "https://127.0.0.1:9444";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto https;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection $connection_upgrade;
            proxy_ssl_verify off;
            proxy_ssl_server_name on;
            proxy_read_timeout 3600s;
            proxy_send_timeout 3600s;
          '';
        };
        extraConfig = ''
          client_max_body_size 128M;
        '';
      };

      # --- proxmox (disabled) ---
      # "proxmox.pulsar.ltd-http" = {
      #   serverName = "proxmox.pulsar.ltd";
      #   http2 = false;
      #   listen = [
      #     { addr = "0.0.0.0"; port = 80; ssl = false; }
      #     { addr = "[::]"; port = 80; ssl = false; }
      #   ];
      #   extraConfig = ''
      #     return 301 https://$host$request_uri;
      #   '';
      # };
      #
      # "proxmox.pulsar.ltd" = {
      #   serverName = "proxmox.pulsar.ltd";
      #   http2 = true;
      #   onlySSL = true;
      #   sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
      #   sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
      #   listen = [
      #     { addr = "0.0.0.0"; port = 443; ssl = true; }
      #     { addr = "[::]"; port = 443; ssl = true; }
      #   ];
      #   locations."/" = {
      #     priority = 100;
      #     proxyPass = "https://127.0.0.1:8006";
      #     proxyWebsockets = true;
      #     extraConfig = ''
      #       proxy_set_header Host $host;
      #       proxy_set_header X-Real-IP $remote_addr;
      #       proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
      #       proxy_set_header X-Forwarded-Proto https;
      #       # Proxmox generates its own backend certificate.
      #       proxy_ssl_verify off;
      #       proxy_buffering off;
      #       proxy_request_buffering off;
      #       proxy_read_timeout 3600s;
      #       proxy_send_timeout 3600s;
      #     '';
      #   };
      #   extraConfig = ''
      #     client_max_body_size 0;
      #   '';
      # };

      # --- pulsar ---
      "pulsar.ltd" = {
        serverName = "pulsar.ltd";
        forceSSL = true;
        enableACME = true;
        locations."/".return = "302 https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcROutSM0llXeSMRUPCenshNjvJGChk61g8mVvzImzRYGefpYRQDul6WMgg&s=10";
      };

      # --- qbittorrent ---
      "qbittorrent.pulsar.ltd-http" = {
        serverName = "qbittorrent.pulsar.ltd";
        serverAliases = [ "vuetorrent.pulsar.ltd" ];
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "qbittorrent.pulsar.ltd" = {
        serverName = "qbittorrent.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8085/";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $http_host;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Real-IP $remote_addr;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/qbittorrent.pulsar.ltd.access.log;
        '';
      };
      "vuetorrent.pulsar.ltd" = {
        serverName = "vuetorrent.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8085/";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $http_host;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Real-IP $remote_addr;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/vuetorrent.pulsar.ltd.access.log;
        '';
      };

      # --- radarr ---
      "radarr.pulsar.ltd-http" = {
        serverName = "radarr.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = radarr.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://radarr.pulsar.ltd$request_uri;
        '';
      };
      "radarr.pulsar.ltd" = {
        serverName = "radarr.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:7878";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_read_timeout 300;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Real-PORT $remote_port;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/heimdall.pulsar.ltd.access.log;
        '';
      };

      # --- repo ---
      "repo.pulsar.ltd-http" = {
        serverName = "repo.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = repo.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://$host$request_uri;
        '';
      };
      "repo.pulsar.ltd" = {
        serverName = "repo.pulsar.ltd";
        root = "/var/www/repo";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          extraConfig = ''
            autoindex off;
            fancyindex on;
            fancyindex_exact_size off;
            fancyindex_localtime on;
            fancyindex_header "/Nginx-Fancyindex/header.html";
            fancyindex_footer "/Nginx-Fancyindex/footer.html";
            fancyindex_ignore "Nginx-Fancyindex";
            fancyindex_ignore "examplefile.html";
          '';
        };
        locations."~* \\.(php|cgi|pl|py|sh)$" = {
          priority = 101;
          extraConfig = ''
            deny all;
          '';
        };
        extraConfig = ''
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_prefer_server_ciphers on;
          ssl_ciphers HIGH:!aNULL:!MD5;
          access_log /var/log/nginx/repo.pulsar.ltd.access.log;
          error_log /var/log/nginx/repo.pulsar.ltd.error.log;
        '';
      };

      # --- roam ---
      "roam.pulsar.ltd-http" = {
        serverName = "roam.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = roam.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://$host$request_uri;
        '';
      };
      "roam.pulsar.ltd" = {
        serverName = "roam.pulsar.ltd";
        root = "/var/www/roam/dist/tmdb-streamer";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          tryFiles = "$uri $uri/ /index.html";
        };
        locations."~* \\.(?:manifest|appcache|html?|xml|json)$" = {
          priority = 101;
          extraConfig = ''
            add_header Cache-Control "no-cache";
            add_header X-Frame-Options SAMEORIGIN;
            add_header X-Content-Type-Options nosniff;
            add_header X-XSS-Protection "1; mode=block";
            add_header Referrer-Policy no-referrer-when-downgrade;
          '';
        };
        locations."~* \\.(?:css|js|woff2?|ttf|otf|eot|svg|jpg|jpeg|png|gif|ico)$" = {
          priority = 102;
          extraConfig = ''
            add_header Cache-Control "max-age=31536000, public";
            add_header X-Frame-Options SAMEORIGIN;
            add_header X-Content-Type-Options nosniff;
            add_header X-XSS-Protection "1; mode=block";
            add_header Referrer-Policy no-referrer-when-downgrade;
          '';
        };
        extraConfig = ''
          index index.html;
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_ciphers HIGH:!aNULL:!MD5;
          auth_basic "Restricted Area";
          auth_basic_user_file /etc/nginx/.htpasswd;
          access_log /var/log/nginx/roam.pulsar.ltd.access.log;
          error_log /var/log/nginx/roam.pulsar.ltd.error.log;
        '';
      };

      # --- search ---
      "search.pulsar.ltd-http" = {
        serverName = "search.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "search.pulsar.ltd" = {
        http2 = true;
        serverName = "search.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8842";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_read_timeout 300;
            proxy_send_timeout 300;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto https;
            proxy_set_header X-Forwarded-Host $host;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection $connection_upgrade;
          '';
        };
        extraConfig = ''
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_prefer_server_ciphers on;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/search.pulsar.ltd.access.log;
          error_log /var/log/nginx/search.pulsar.ltd.error.log warn;
          client_max_body_size 512M;
        '';
      };

      # --- send ---
      "send.pulsar.ltd" = {
        serverName = "send.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:1443";
          extraConfig = ''
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection $connection_upgrade;
            proxy_http_version 1.1;
          '';
        };
        extraConfig = ''
          keepalive_timeout 70;
        '';
      };

      # --- sonarr ---
      "sonarr.pulsar.ltd-http" = {
        serverName = "sonarr.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = sonarr.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://sonarr.pulsar.ltd$request_uri;
        '';
      };
      "sonarr.pulsar.ltd" = {
        serverName = "sonarr.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8989";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_read_timeout 300;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Real-PORT $remote_port;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/heimdall.pulsar.ltd.access.log;
        '';
      };

      # --- spacebar ---
      "spacebar.pulsar.ltd" = {
        serverName = "spacebar.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          return = "410";
        };
        locations."/.well-known/spacebar" = {
          priority = 101;
          extraConfig = ''
            add_header Access-Control-Allow-Origin *;
            return 200 '{"api": "https://api.spacebar.chat/api/v9"}';
            add_header X-Frame-Options SAMEORIGIN;
            add_header X-Content-Type-Options nosniff;
            add_header X-XSS-Protection "1; mode=block";
            add_header Referrer-Policy no-referrer-when-downgrade;
          '';
        };
      };
      "spacebar.pulsar.ltd-http" = {
        serverName = "spacebar.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = spacebar.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 404;
        '';
      };

      # --- speedtest ---
      "speedtest.pulsar.ltd-http" = {
        serverName = "speedtest.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = speedtest.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://speedtest.pulsar.ltd$request_uri;
        '';
      };
      "speedtest.pulsar.ltd" = {
        serverName = "speedtest.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:3000/";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host 127.0.0.1:3000;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header X-Forwarded-Host $http_host;
            proxy_set_header X-Forwarded-For $remote_addr;
            proxy_set_header X-Real-IP $remote_addr;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/speedtest.pulsar.ltd.access.log;
        '';
      };

      # --- spotify ---
      "spotify.pulsar.ltd-http" = {
        serverName = "spotify.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "spotify.pulsar.ltd" = {
        serverName = "spotify.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
        ];
        locations."= /api" = {
          priority = 100;
          extraConfig = ''
            return 301 /api/;
          '';
        };
        locations."^~ /api/" = {
          priority = 101;
          proxyPass = "http://127.0.0.1:2942";
          extraConfig = ''
            rewrite ^/api/?(.*)$ /$1 break;
          '';
        };
        locations."^~ /oauth/" = {
          priority = 102;
          proxyPass = "http://127.0.0.1:2942";
        };
        locations."= /me" = {
          priority = 103;
          proxyPass = "http://127.0.0.1:2942/me";
        };
        locations."= /version" = {
          priority = 104;
          proxyPass = "http://127.0.0.1:2942/version";
        };
        locations."^~ /accounts" = {
          priority = 105;
          proxyPass = "http://127.0.0.1:2942";
        };
        locations."^~ /spotify/" = {
          priority = 106;
          proxyPass = "http://127.0.0.1:2942";
        };
        locations."^~ /global/" = {
          priority = 107;
          proxyPass = "http://127.0.0.1:2942";
        };
        locations."= /global/preferences" = {
          priority = 108;
          proxyPass = "http://127.0.0.1:2942/global/preferences";
          extraConfig = ''
            proxy_set_header Accept-Encoding "";
            sub_filter_once on;
            sub_filter_types application/json;
            sub_filter '{' '[{';
            sub_filter '}' '}]';
          '';
        };
        locations."^~ /users/" = {
          priority = 109;
          proxyPass = "http://127.0.0.1:2942";
        };
        locations."^~ /socket.io/" = {
          priority = 110;
          proxyPass = "http://127.0.0.1:2942";
        };
        locations."/" = {
          priority = 111;
          proxyPass = "http://127.0.0.1:4685";
        };
        extraConfig = ''
          client_max_body_size 20m;
          add_header X-Spotify-Vhost 1 always;
          proxy_set_header Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_hide_header Content-Security-Policy;
          proxy_hide_header Content-Security-Policy-Report-Only;
          add_header Content-Security-Policy "default-src 'self' https: data: blob:; script-src 'self' 'unsafe-inline' 'unsafe-eval' https:; style-src 'self' 'unsafe-inline' https:; img-src 'self' https: data: blob:; font-src 'self' https: data:; connect-src 'self' https: wss:; frame-ancestors 'none';" always;
          proxy_set_header Upgrade $http_upgrade;
          proxy_set_header Connection $connection_upgrade;
          proxy_cookie_path / "/; Secure; SameSite=Lax";
          proxy_connect_timeout 10s;
          proxy_send_timeout 60s;
          proxy_read_timeout 60s;
          add_header X-Frame-Options SAMEORIGIN;
          add_header X-Content-Type-Options nosniff;
          add_header X-XSS-Protection "1; mode=block";
          add_header Referrer-Policy no-referrer-when-downgrade;
        '';
      };

      # --- ssh ---
      "ssh.pulsar.ltd-http" = {
        serverName = "ssh.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = ssh.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://ssh.pulsar.ltd$request_uri;
        '';
      };
      "ssh.pulsar.ltd" = {
        serverName = "ssh.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        http2 = false;
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:8888";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_read_timeout 300;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Real-PORT $remote_port;
            client_max_body_size 512M;
          '';
        };
        extraConfig = ''
          ssl_prefer_server_ciphers on;
          ssl_protocols TLSv1.3 TLSv1.2;
          ssl_ciphers 'ECDHE-ECDSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-GCM-SHA384:ECDHE-ECDSA-CHACHA20-POLY1305:ECDHE-RSA-CHACHA20-POLY1305:ECDHE-ECDSA-AES128-GCM-SHA256:ECDHE-RSA-AES128-GCM-SHA256:ECDHE-ECDSA-AES256-SHA384:ECDHE-RSA-AES256-SHA384:ECDHE-ECDSA-AES128-SHA256:ECDHE-RSA-AES128-SHA256';
          ssl_ecdh_curve prime256v1:secp384r1:secp521r1;
          ssl_session_cache shared:TLS:50m;
          ssl_session_timeout 1d;
          ssl_session_tickets off;
          access_log /var/log/nginx/heimdall.pulsar.ltd.access.log;
        '';
      };

      # --- vaultwarden ---
      "vaultwarden.pulsar.ltd" = {
        http2 = true;
        serverName = "vaultwarden.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:1225";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection $connection_upgrade;
            proxy_read_timeout 300s;
            proxy_send_timeout 300s;
          '';
        };
        extraConfig = ''
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_ciphers HIGH:!aNULL:!MD5;
          ssl_prefer_server_ciphers off;
          add_header X-Frame-Options "DENY" always;
          add_header X-Content-Type-Options "nosniff" always;
          add_header Referrer-Policy "no-referrer" always;
          add_header X-XSS-Protection "1; mode=block" always;
          client_max_body_size 128M;
        '';
      };

      # --- webmin ---
      "webmin.pulsar.ltd-http" = {
        serverName = "webmin.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
          { addr = "[::]"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "webmin.pulsar.ltd" = {
        http2 = true;
        serverName = "webmin.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
          { addr = "[::]"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:10000";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Forwarded-Host $host;
            proxy_set_header X-Forwarded-Proto https;
            proxy_set_header X-Forwarded-Port 443;
            proxy_set_header X-Forwarded-Ssl on;
            proxy_set_header HTTPS on;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection $connection_upgrade;
            proxy_redirect off;
          '';
        };
        extraConfig = ''
          error_page 497 =301 https://$host$request_uri;
        '';
      };

      # --- wizarr ---
      "wizarr.pulsar.ltd-http" = {
        serverName = "wizarr.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          if ($host = wizarr.pulsar.ltd) {
            return 301 https://$host$request_uri;
          }
          return 301 https://$server_name$request_uri;
        '';
      };
      "wizarr.pulsar.ltd" = {
        http2 = true;
        serverName = "wizarr.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:5690";
        };
        extraConfig = ''
          proxy_set_header Referer $http_referer;
          proxy_set_header Host $host;
          proxy_set_header X-Real-IP $remote_addr;
          proxy_set_header X-Real-Port $remote_port;
          proxy_set_header X-Forwarded-Host $host:$remote_port;
          proxy_set_header X-Forwarded-Server $host;
          proxy_set_header X-Forwarded-Port $remote_port;
          proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
          proxy_set_header X-Forwarded-Proto $scheme;
          proxy_set_header X-Forwarded-Ssl on;
        '';
      };

      # --- zipline ---
      "zipline.pulsar.ltd-http" = {
        serverName = "zipline.pulsar.ltd";
        http2 = false;
        listen = [
          { addr = "0.0.0.0"; port = 80; ssl = false; }
        ];
        extraConfig = ''
          return 301 https://$host$request_uri;
        '';
      };
      "zipline.pulsar.ltd" = {
        http2 = true;
        serverName = "zipline.pulsar.ltd";
        sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
        sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
        onlySSL = true;
        listen = [
          { addr = "0.0.0.0"; port = 443; ssl = true; }
        ];
        locations."/" = {
          priority = 100;
          proxyPass = "http://127.0.0.1:3000";
          extraConfig = ''
            proxy_http_version 1.1;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
            proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
            proxy_set_header X-Forwarded-Proto $scheme;
            proxy_set_header Upgrade $http_upgrade;
            proxy_set_header Connection "upgrade";
            proxy_read_timeout 300;
            proxy_send_timeout 300;
          '';
        };
        extraConfig = ''
          ssl_protocols TLSv1.2 TLSv1.3;
          ssl_prefer_server_ciphers off;
          add_header X-Frame-Options SAMEORIGIN always;
          add_header X-Content-Type-Options nosniff always;
          add_header Referrer-Policy strict-origin-when-cross-origin always;
          client_max_body_size 2G;
          add_header X-XSS-Protection "1; mode=block";
        '';
      };
    };
  };
}
