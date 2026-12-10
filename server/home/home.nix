{ config, lib, pkgs, inputs, ... }:
{
  home.stateVersion = "26.05";  # match your NixOS stateVersion
  imports = [
      ./zshrc.nix
      ./sops.nix
      ];

  home.file.".vscode-server/server-env-setup".text = ''
    export LD_LIBRARY_PATH="${pkgs.lib.getLib pkgs.openssl}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
  '';

  home.packages = with pkgs; [
  ];

  services.udiskie = {
    enable = true;
  };
}
