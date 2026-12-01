{
  services.nginx.virtualHosts."tavern.pulsar.ltd-http" = {
    serverName = "tavern.pulsar.ltd";
    http2 = false;
    listen = [
      { addr = "0.0.0.0"; port = 80; ssl = false; }
    ];
    extraConfig = ''
      return 301 https://$host$request_uri;
    '';
  };

  services.nginx.virtualHosts."tavern.pulsar.ltd" = {
    serverName = "tavern.pulsar.ltd";
    http2 = true;
    onlySSL = true;
    sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
    sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
    sslTrustedCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
    basicAuthFile = "/var/lib/nginx/tavern.htpasswd";
    listen = [
      { addr = "0.0.0.0"; port = 443; ssl = true; }
    ];
    locations."/" = {
      priority = 200;
      proxyPass = "http://127.0.0.1:36532";
      proxyWebsockets = true;
      extraConfig = ''
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $remote_addr;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_read_timeout 900s;
        proxy_send_timeout 900s;
        client_max_body_size 32m;
      '';
    };
    extraConfig = ''
      access_log /var/log/nginx/tavern.pulsar.ltd.access.log;
    '';
  };
}
