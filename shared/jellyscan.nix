{ config, lib, pkgs, ... }:

let
  jellyscan = pkgs.writeShellApplication {
    name = "jellyscan";
    runtimeInputs = [ pkgs.python3 ];
    text = ''
      export JELLYFIN_API_KEY_FILE="''${JELLYFIN_API_KEY_FILE:-${config.sops.secrets.jellyfin-api-key.path}}"
      exec python3 ${./jellyscan.py} "$@"
    '';
  };
in
{
  sops.secrets.jellyfin-api-key = {
    sopsFile = ../secrets/jellyfin-api-key.yaml;
  };

  home.packages = [ jellyscan ];
}
