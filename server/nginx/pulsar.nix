{ config, pkgs, ... }:

let
  target = "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcROutSM0llXeSMRUPCenshNjvJGChk61g8mVvzImzRYGefpYRQDul6WMgg&s=10";
in
{
  services.nginx.virtualHosts."pulsar.ltd-http" = {
    serverName = "pulsar.ltd";
    http2 = false;
    listen = [
      { addr = "0.0.0.0"; port = 80; ssl = false; }
      { addr = "[::]"; port = 80; ssl = false; }
    ];
    locations."/".return = "302 ${target}";
  };

  services.nginx.virtualHosts."pulsar.ltd" = {
    serverName = "pulsar.ltd";
    sslCertificate = "/etc/ssl/pulsar.ltd/pulsar.ltd.pem";
    sslCertificateKey = "/etc/ssl/pulsar.ltd/pulsar.ltd.key";
    http2 = false;
    onlySSL = true;
    listen = [
      { addr = "0.0.0.0"; port = 443; ssl = true; }
      { addr = "[::]"; port = 443; ssl = true; }
    ];
    locations."/".return = "302 ${target}";
  };
}