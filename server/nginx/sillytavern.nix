let
  securityHeaders = ''
    add_header X-Frame-Options SAMEORIGIN always;
    add_header X-Content-Type-Options nosniff always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header Referrer-Policy no-referrer-when-downgrade always;
  '';
in
{
  services.nginx.virtualHosts."chat.pulsar.ltd-http" = {
    serverName = "chat.pulsar.ltd";
    http2 = false;
    listen = [
      { addr = "0.0.0.0"; port = 80; ssl = false; }
    ];
    extraConfig = ''
      return 301 https://$host$request_uri;
    '';
  };

  services.nginx.virtualHosts."chat.pulsar.ltd" = {
    serverName = "chat.pulsar.ltd";
    http2 = true;
    onlySSL = true;
    sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
    sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
    sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
    listen = [
      { addr = "0.0.0.0"; port = 443; ssl = true; }
    ];
    locations."^~ /outpost.goauthentik.io/" = {
      priority = 100;
      proxyPass = "http://127.0.0.1:9180";
      extraConfig = ''
        ${securityHeaders}
        proxy_set_header Host $host;
        proxy_set_header X-Original-URL $scheme://$host$request_uri;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_pass_request_body off;
        proxy_set_header Content-Length "";
        auth_request_set $auth_cookie $upstream_http_set_cookie;
        add_header Set-Cookie $auth_cookie;
      '';
    };
    locations."/" = {
      priority = 200;
      proxyPass = "http://127.0.0.1:36532";
      proxyWebsockets = true;
      extraConfig = ''
        ${securityHeaders}
        auth_request /outpost.goauthentik.io/auth/nginx;
        error_page 401 = @goauthentik_proxy_signin;
        auth_request_set $auth_cookie $upstream_http_set_cookie;
        add_header Set-Cookie $auth_cookie;
        auth_request_set $authentik_username $upstream_http_x_authentik_username;
        auth_request_set $authentik_groups $upstream_http_x_authentik_groups;
        proxy_set_header X-authentik-username $authentik_username;
        proxy_set_header X-authentik-groups $authentik_groups;
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection "upgrade";
        proxy_read_timeout 900s;
        proxy_send_timeout 900s;
        client_max_body_size 32m;
      '';
    };
    locations."@goauthentik_proxy_signin" = {
      priority = 300;
      extraConfig = ''
        internal;
        ${securityHeaders}
        add_header Set-Cookie $auth_cookie;
        return 302 /outpost.goauthentik.io/start?rd=$scheme://$host$request_uri;
      '';
    };
    extraConfig = ''
      proxy_buffers 8 16k;
      proxy_buffer_size 32k;
    '';
  };
}
