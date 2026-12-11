{ config, lib, pkgs, inputs, ... }:
let
  sunbirdDiscordInstaller = pkgs.writeShellApplication {
    name = "sunbird-discord-install";
    runtimeInputs = with pkgs; [
      bash
      brotli
      coreutils
      curl
      findutils
      gawk
      gnugrep
      gnused
      gnutar
      gzip
      util-linux
    ];
    text = ''
      installer="$(mktemp)"
      trap 'rm -f "$installer"' EXIT
      curl -fsSL --proto '=https' --tlsv1.2 \
        -o "$installer" \
        https://assets.sunbird.tools/plugins/install-discord.sh
      sh "$installer" "$@"
    '';
  };
in
{
  home.stateVersion = "26.05";  # match your NixOS stateVersion
  imports = [
      ./zshrc.nix
      ./sops.nix
      # ./niri.nix
      ./umbriel.nix
      ./mimeapps.nix
      ./ghostty.nix
      inputs.dux-files.homeModules.dux-files
      ];

  programs.rofi.enable = true;

  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      wlrobs
      obs-backgroundremoval
      obs-pipewire-audio-capture
      obs-vaapi
      obs-gstreamer
      obs-vkcapture
    ];
  };

  programs.dux-files = {
    enable = true;
    systemd.enable = true;
    portal.enable = true;
  };

  home.packages = with pkgs; [
    bitwarden-desktop
    input-remapper
    pear-desktop
    peazip
    pavucontrol
    pipeweaver
    qbittorrent
    vesktop
    discord    
    sunbirdDiscordInstaller
    wineWow64Packages.fonts
    (wineWow64Packages.waylandFull.override { wineRelease = "staging"; })
    yabridge
    yabridgectl
    yt-dlp
    yt-dlg
    inputs.prismlauncher.packages.${pkgs.stdenv.hostPlatform.system}.prismlauncher
    #inputs.serein.packages.${pkgs.stdenv.hostPlatform.system}.serein
    papirus-icon-theme
    (writeShellApplication {
      name = "screenshot-annotate";
      runtimeInputs = [
        coreutils
        grim
        slurp
        swappy
      ];
      text = ''
        if ! geometry=$(slurp); then
          exit 0
        fi

        screenshot=$(mktemp --suffix=.png)
        trap 'rm -f "$screenshot"' EXIT

        grim -g "$geometry" "$screenshot"

        mkdir -p "$HOME/Screenshots"
        swappy -f "$screenshot" \
          -o "$HOME/Screenshots/Screenshot-$(date +%Y-%m-%d-%H-%M-%S).png"
      '';
    })
    (writeShellScriptBin "rofi-launcher" ''
      exec rofi -show drun -theme "$HOME/.config/rofi/launchers/type-7/style-4.rasi"
    '')
  ];

  xdg.configFile = {
    "rofi/launchers/type-7".source = "${inputs.rofi-themes}/files/launchers/type-7";
    "rofi/colors".source           = "${inputs.rofi-themes}/files/colors";
    "Code/User/settings.json".text = builtins.toJSON {
      "terminal.integrated.fontFamily" = "'JetBrainsMono Nerd Font'";
      "workbench.colorTheme" = "Modern Purple Theme Dark";
      "workbench.colorCustomizations" = {
        "terminal.background" = "#0f0028";
        "terminal.foreground" = "#dddddd";
        "terminal.selectionBackground" = "#37323c";
        "terminalCursor.foreground" = "#8c91fa";
        "terminal.ansiBlack" = "#230046";
        "terminal.ansiRed" = "#7d1625";
        "terminal.ansiGreen" = "#337e6f";
        "terminal.ansiYellow" = "#7f6f49";
        "terminal.ansiBlue" = "#4f4a7f";
        "terminal.ansiMagenta" = "#5a3f7f";
        "terminal.ansiCyan" = "#58777f";
        "terminal.ansiWhite" = "#736e7d";
        "terminal.ansiBrightBlack" = "#372d46";
        "terminal.ansiBrightRed" = "#e05167";
        "terminal.ansiBrightGreen" = "#52e0c4";
        "terminal.ansiBrightYellow" = "#e0c386";
        "terminal.ansiBrightBlue" = "#8e87e0";
        "terminal.ansiBrightMagenta" = "#a776e0";
        "terminal.ansiBrightCyan" = "#9ad4e0";
        "terminal.ansiBrightWhite" = "#8c91fa";
      };
    };
  };

  home.activation.createScreenshotDirectory = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.coreutils}/bin/mkdir -p "${config.home.homeDirectory}/Screenshots"
  '';

  home.activation.installSunbirdDiscord = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    discordDir="${config.home.homeDirectory}/.local/opt/discord-phoenix"
    sunbirdLauncher="${config.home.homeDirectory}/.local/share/sunbird/sunbird"
    if [ ! -s "$discordDir/.install-discord" ] || [ ! -x "$sunbirdLauncher" ]; then
      if ! run ${pkgs.util-linux}/bin/setsid --wait \
        ${sunbirdDiscordInstaller}/bin/sunbird-discord-install; then
        echo "Sunbird Discord installation failed; rerun sunbird-discord-install after resolving the error." >&2
        exit 1
      fi
    fi
  '';

  services.udiskie = {
    enable = true;
    settings = {
      # workaround for
      # https://github.com/nix-community/home-manager/issues/632
      program_options = {
        file_manager = "dfiles";
      };
    };
  };
}
