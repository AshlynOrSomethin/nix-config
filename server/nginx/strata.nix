{
  services.nginx.commonHttpConfig = ''
    map $http_authorization $strata_api_key_valid {
      default 0;
      include /var/lib/nginx/strata-api-key.map;
    }
    map $http_origin $strata_cors_origin {
      default "";
      "https://janitorai.com" $http_origin;
      "https://www.janitorai.com" $http_origin;
    }
  '';

  services.nginx.virtualHosts."pulsar.ltd".locations."/v1/" = {
    priority = 200;
    proxyPass = "http://127.0.0.1:36531";
    proxyWebsockets = true;
    extraConfig = ''
      add_header X-Frame-Options SAMEORIGIN;
      add_header X-Content-Type-Options nosniff;
      add_header X-XSS-Protection "1; mode=block";
      add_header Referrer-Policy no-referrer-when-downgrade;
      add_header Access-Control-Allow-Origin $strata_cors_origin always;
      add_header Access-Control-Allow-Methods "GET, POST, OPTIONS" always;
      add_header Access-Control-Allow-Headers "Authorization, Content-Type" always;
      add_header Access-Control-Max-Age 86400 always;
      add_header Vary Origin always;
      proxy_hide_header Access-Control-Allow-Origin;

      if ($request_method = OPTIONS) {
        return 204;
      }

      if ($strata_api_key_valid = 0) {
        return 401;
      }

      client_max_body_size 16m;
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

  services.nginx.virtualHosts."pulsar.ltd".locations."= /v1" = {
    priority = 200;
    extraConfig = ''
      add_header X-Frame-Options SAMEORIGIN;
      add_header X-Content-Type-Options nosniff;
      add_header X-XSS-Protection "1; mode=block";
      add_header Referrer-Policy no-referrer-when-downgrade;
      add_header Access-Control-Allow-Origin $strata_cors_origin always;
      add_header Access-Control-Allow-Methods "GET, POST, OPTIONS" always;
      add_header Access-Control-Allow-Headers "Authorization, Content-Type" always;
      add_header Access-Control-Max-Age 86400 always;
      add_header Vary Origin always;

      if ($request_method = OPTIONS) {
        return 204;
      }

      if ($strata_api_key_valid = 0) {
        return 401;
      }
      return 308 /v1/;
    '';
  };
}
