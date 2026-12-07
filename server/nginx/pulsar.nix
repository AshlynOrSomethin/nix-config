{ ... }:

let
  target = "https://encrypted-tbn0.gstatic.com/images?q=tbn:ANd9GcROutSM0llXeSMRUPCenshNjvJGChk61g8mVvzImzRYGefpYRQDul6WMgg&s=10";
in
{
  services.nginx.virtualHosts."pulsar.ltd" = {
    serverName = "pulsar.ltd";
    forceSSL = true;
    enableACME = true;
    locations."/".return = "302 ${target}";
  };
}