{ config, pkgs, ... }:

let
  target = "https://www.google.com/search?num=10&udm=2&fbs=ACAhTvwdifjn2dKXmjtOfBxVFl_ktMtvkASABQlA7v7lCpSntsAHB--Y9hqkvl5oJmLRSEBoUgPFUik39xr-4g_PSsvpzg4cVpH_j3oXdff2_CHwLJewrt1twQ24SdD_-kW6TBu8J2zIXKiPnGmXc14smQIaVsKtUOmQZYIE4dR8S9HskE-AC3FnR_m6qXaPGPXE88c8tLn3UFpXbnqnBRzmqHmWEi1P1Q&q=SEX+FEMALE+POV+COCK+SUCKING&sa=X";
in
{
  services.nginx.virtualHosts."pulsar.ltd-http" = {
    serverName = "pulsar.ltd";
    http2 = false;
    listen = [
      { addr = "0.0.0.0"; port = 80; ssl = false; }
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
    ];
    locations."/".return = "302 ${target}";
  };
}