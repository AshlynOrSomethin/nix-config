{
  services.nginx.virtualHosts."strata.pulsar.ltd-http" = {
    serverName = "strata.pulsar.ltd";
    http2 = false;
    listen = [
      { addr = "0.0.0.0"; port = 80; ssl = false; }
    ];
    extraConfig = ''
      return 301 https://$host$request_uri;
    '';
  };

  services.nginx.virtualHosts."strata.pulsar.ltd" = {
    serverName = "strata.pulsar.ltd";
    http2 = true;
    onlySSL = true;
    sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
    sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
    sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
    basicAuthFile = "/var/lib/nginx/.htpasswd";
    listen = [
      { addr = "0.0.0.0"; port = 443; ssl = true; }
    ];
    locations."/" = {
      priority = 100;
      proxyPass = "http://127.0.0.1:36530";
      proxyWebsockets = true;
      extraConfig = ''
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_set_header Authorization "";
        proxy_buffering off;
        proxy_request_buffering off;
        proxy_cache off;
        proxy_read_timeout 900s;
        proxy_send_timeout 900s;
      '';
    };
    extraConfig = ''
      client_max_body_size 8m;
      ssl_protocols TLSv1.2 TLSv1.3;
      access_log /var/log/nginx/strata.pulsar.ltd.access.log;
      error_log /var/log/nginx/strata.pulsar.ltd.error.log;
    '';
  };
}
