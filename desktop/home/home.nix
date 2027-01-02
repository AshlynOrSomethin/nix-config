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
  home.stateVersion = "26.05"; # match your NixOS stateVersion

  imports = [
    # ./niri.nix
    inputs.dux-files.homeModules.dux-files
    inputs.sops-nix.homeManagerModules.sops
    ../../shared/jellyscan.nix
  ];

  # --- Secrets (SOPS) ---
  sops = {
    defaultSopsFile = ../../secrets/github-token.yaml;
    # Backup: /mount/xali/.config/sops/age/keys.txt. Keep the local key for offline decryption.
    age.keyFile = "${config.xdg.configHome}/sops/age/keys.txt";
    secrets.github-token = { };
  };

  # --- Desktop Apps & Programs ---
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

  # Replaces FetchCord's own "Start at login", which records a store path that garbage collection removes.
  systemd.user.services.fetchcord = {
    Unit = {
      Description = "FetchCord: system information as Discord Rich Presence";
      After = [ "graphical-session.target" ];
      PartOf = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = "${lib.getExe pkgs.fetchcord} app --background --foreground";
      Restart = "on-failure";
      RestartSec = 15;
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };

  services.udiskie = {
    enable = false;
    settings = {
      # workaround for
      # https://github.com/nix-community/home-manager/issues/632
      program_options = {
        file_manager = "dfiles";
      };
    };
  };

  # --- Home Packages ---
  home.packages = with pkgs; [
    age
    bitwarden-desktop
    claude-code
    discord
    fetchcord
    input-remapper
    nix-output-monitor
    papirus-icon-theme
    pavucontrol
    pear-desktop
    peazip
    pipeweaver
    qbittorrent
    sops
    sunbirdDiscordInstaller
    vesktop
    wineWow64Packages.fonts
    (wineWow64Packages.waylandFull.override { wineRelease = "staging"; })
    yabridge
    yabridgectl
    yt-dlp
    yt-dlg
    inputs.prismlauncher.packages.${pkgs.stdenv.hostPlatform.system}.prismlauncher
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

  # --- XDG Config Files (Rofi, VS Code, Ghostty, MIME) ---
  xdg.configFile."rofi/launchers/type-7".source = "${inputs.rofi-themes}/files/launchers/type-7";
  xdg.configFile."rofi/colors".source           = "${inputs.rofi-themes}/files/colors";
  xdg.configFile."Code/User/settings.json".text = builtins.toJSON {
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
  xdg.configFile."ghostty/config.ghostty".text = ''
    # Color Palette: Lavandula

    # Core colors
    foreground = #dddddd
    background = #0f0028
    selection-foreground = #736e7d
    selection-background = #37323c

    # Cursor
    cursor-color = #8c91fa
    cursor-text = #050014

    # Transparency
    background-opacity = 0.90

    # ANSI colors (0-7 normal, 8-15 bright)
    palette = 0=#230046
    palette = 1=#7d1625
    palette = 2=#337e6f
    palette = 3=#7f6f49
    palette = 4=#4f4a7f
    palette = 5=#5a3f7f
    palette = 6=#58777f
    palette = 7=#736e7d
    palette = 8=#372d46
    palette = 9=#e05167
    palette = 10=#52e0c4
    palette = 11=#e0c386
    palette = 12=#8e87e0
    palette = 13=#a776e0
    palette = 14=#9ad4e0
    palette = 15=#8c91fa

    # Bell: disable everything
    bell-features = no-audio,no-system,no-attention,no-title,no-border

    # Reload config with F5
    keybind = f5=reload_config
    keybind = performable:ctrl+c=copy_to_clipboard:plain
    keybind = ctrl+shift+c=copy_to_clipboard:plain
    keybind = ctrl+v=paste_from_clipboard
  '';
  # Overwrite the pre-existing unmanaged mimeapps.list.
  xdg.configFile."mimeapps.list".force = true;

  # --- Desktop Entries & MIME Associations ---
  xdg.desktopEntries.pelican-intellij-url = {
    name = "IntelliJ IDEA URL Handler";
    exec = "intellij-idea %u";
    type = "Application";
    terminal = false;
    noDisplay = true;
    mimeType = [ "x-scheme-handler/jetbrains" ];
  };

  xdg.mimeApps = {
    enable = true;
    defaultApplications = lib.genAttrs [
      "application/zip"
      "application/x-zip"
      "application/x-zip-compressed"
      "application/x-7z-compressed"
      "application/x-7z-compressed-tar"
      "application/vnd.rar"
      "application/x-rar"
      "application/x-rar-compressed"
      "application/x-tar"
      "application/x-gtar"
      "application/gzip"
      "application/x-gzip"
      "application/x-compressed-tar"
      "application/bzip2"
      "application/x-bzip"
      "application/x-bzip2"
      "application/x-bzip-compressed-tar"
      "application/x-bzip2-compressed-tar"
      "application/x-xz"
      "application/x-xz-compressed-tar"
      "application/x-lzma"
      "application/x-lzma-compressed-tar"
      "application/x-lzip"
      "application/x-lzip-compressed-tar"
      "application/x-lz4"
      "application/x-lz4-compressed-tar"
      "application/x-lzop"
      "application/x-tzo"
      "application/zstd"
      "application/x-zstd-compressed-tar"
      "application/x-compress"
      "application/x-tarz"
      "application/x-cpio"
      "application/x-ar"
      "application/x-archive"
      "application/x-arj"
      "application/x-ace"
      "application/x-lha"
      "application/x-lhz"
      "application/vnd.ms-cab-compressed"
      "application/x-cabinet"
      "application/java-archive"
      "application/x-java-archive"
      "application/x-cd-image"
    ] (_: "peazip.desktop") // {
      "inode/directory" = "dev.duxlabs.files.desktop";
      "x-scheme-handler/file" = "dev.duxlabs.files.desktop";
      "x-scheme-handler/sftp" = "dev.duxlabs.files.desktop";
      "x-scheme-handler/trash" = "dev.duxlabs.files.desktop";
      "application/xhtml+xml" = "firefox.desktop";
      "text/html" = "firefox.desktop";
      "x-scheme-handler/http" = "firefox.desktop";
      "x-scheme-handler/https" = "firefox.desktop";
      "x-scheme-handler/jetbrains" = "pelican-intellij-url.desktop";
      "x-scheme-handler/discord" = "com.discord.libdiscord.desktop";
      "x-scheme-handler/bitwarden" = "bitwarden.desktop";
      "x-scheme-handler/lunarclient" = "lunarclient.desktop";
    };
    associations.added = {
      "text/x-log" = "code.desktop";
    };
  };

  # --- Activation Hooks ---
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

  # --- Umbriel Window Manager ---
  xdg.configFile."umbriel/config.toml".source = (pkgs.formats.toml { }).generate "umbriel-config.toml" {
      general = {
        show_cheatsheet = false;
      };

      layout = {
        mode = "scrolling";
        gap = 10;
        extent_presets = [ 0.33333 0.5 0.66667 ];
        scrolling = {
          default_extent_fraction = 0.5;
          center_underfull_strip = false;
          center_focused = "never";
        };
      };

      window_rule = [
        {
          match.app_id = "^steam_app_0$";
          match.title = "^Fortnite\\s*$";
          default_fullscreen = true;
        }
      ];

      output = {
        "DVI-D-1" = {
          mode = "1280x1024@75.025";
          position = [ 0 341 ];
        };
        "DP-3" = {
          mode = "1920x1080@60.000";
          position = [ 1280 420 ];
          transform = "90";
        };
        "HDMI-A-1" = {
          mode = "1920x1080@164.990";
          position = [ 2360 1024 ];
          focus_at_startup = true;
        };
        "HDMI-A-2" = {
          mode = "1360x768@60.015";
          position = [ 4280 1336 ];
        };
      };

      input.cursor = {
        theme = "Breeze-Adapta-Cursor";
        size = 20;
      };

      keybinds = {
        "Mod+K" = "cheatsheet-toggle";
        "Mod+Shift+Slash" = "cheatsheet-toggle";

        "Mod+T" = "spawn ghostty";
        "Mod+R" = "spawn rofi-launcher";
        "Super+Alt+L" = "spawn swaylock";
        "Super+Alt+S" = {
          action = "spawn pkill orca || exec orca";
          allow_when_locked = true;
        };

        "XF86AudioRaiseVolume" = {
          action = "spawn wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.1+ -l 1.0";
          allow_when_locked = true;
        };
        "XF86AudioLowerVolume" = {
          action = "spawn wpctl set-volume @DEFAULT_AUDIO_SINK@ 0.1-";
          allow_when_locked = true;
        };
        "XF86AudioMute" = {
          action = "spawn wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
          allow_when_locked = true;
        };
        "XF86AudioMicMute" = {
          action = "spawn wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
          allow_when_locked = true;
        };
        "XF86AudioPlay" = {
          action = "spawn playerctl play-pause";
          allow_when_locked = true;
        };
        "XF86AudioStop" = {
          action = "spawn playerctl stop";
          allow_when_locked = true;
        };
        "XF86AudioPrev" = {
          action = "spawn playerctl previous";
          allow_when_locked = true;
        };
        "XF86AudioNext" = {
          action = "spawn playerctl next";
          allow_when_locked = true;
        };
        "XF86MonBrightnessUp" = {
          action = "spawn brightnessctl --class=backlight set +10%";
          allow_when_locked = true;
        };
        "XF86MonBrightnessDown" = {
          action = "spawn brightnessctl --class=backlight set 10%-";
          allow_when_locked = true;
        };

        "Mod+O" = { action = "overview-toggle"; repeat = false; };
        "Mod+Q" = { action = "window-close"; repeat = false; };

        "Mod+Left" = "window-focus-left";
        "Mod+Right" = "window-focus-right";
        "Mod+Down" = "window-focus-down";
        "Mod+Up" = "window-focus-up";
        "Mod+H" = "window-focus-left";
        "Mod+J" = "window-focus-down";
        # "Mod+K" = "window-focus-up"; # Rebound to cheatsheet-toggle (use Mod+Up)
        "Mod+L" = "window-focus-right";

        "Mod+Ctrl+Left" = "column-move-left";
        "Mod+Ctrl+Down" = "window-move-down";
        "Mod+Ctrl+Up" = "window-move-up";
        "Mod+Ctrl+Right" = "column-move-right";
        "Mod+Ctrl+H" = "column-move-left";
        "Mod+Ctrl+J" = "window-move-down";
        "Mod+Ctrl+K" = "window-move-up";
        "Mod+Ctrl+L" = "column-move-right";

        "Mod+Home" = "column-focus-first";
        "Mod+End" = "column-focus-last";
        "Mod+Ctrl+Home" = "column-move-to-first";
        "Mod+Ctrl+End" = "column-move-to-last";

        "Mod+Shift+Left" = "output-focus-left";
        "Mod+Shift+Down" = "output-focus-down";
        "Mod+Shift+Up" = "output-focus-up";
        "Mod+Shift+Right" = "output-focus-right";
        "Mod+Shift+H" = "output-focus-left";
        "Mod+Shift+J" = "output-focus-down";
        "Mod+Shift+K" = "output-focus-up";
        "Mod+Shift+L" = "output-focus-right";

        "Mod+Shift+Ctrl+Left" = "column-move-to-output-left";
        "Mod+Shift+Ctrl+Down" = "column-move-to-output-down";
        "Mod+Shift+Ctrl+Up" = "column-move-to-output-up";
        "Mod+Shift+Ctrl+Right" = "column-move-to-output-right";
        "Mod+Shift+Ctrl+H" = "column-move-to-output-left";
        "Mod+Shift+Ctrl+J" = "column-move-to-output-down";
        "Mod+Shift+Ctrl+K" = "column-move-to-output-up";
        "Mod+Shift+Ctrl+L" = "column-move-to-output-right";

        "Mod+Page_Down" = "workspace-next";
        "Mod+Page_Up" = "workspace-previous";
        "Mod+U" = "workspace-next";
        "Mod+I" = "workspace-previous";
        "Mod+Ctrl+Page_Down" = "window-move-to-workspace-next";
        "Mod+Ctrl+Page_Up" = "window-move-to-workspace-previous";
        "Mod+Ctrl+U" = "window-move-to-workspace-next";
        "Mod+Ctrl+I" = "window-move-to-workspace-previous";

        "Mod+Shift+Page_Down" = "workspace-move-down";
        "Mod+Shift+Page_Up" = "workspace-move-up";
        "Mod+Shift+U" = "workspace-move-down";
        "Mod+Shift+I" = "workspace-move-up";

        "Mod+WheelDown" = { action = "workspace-next"; cooldown_ms = 150; };
        "Mod+WheelUp" = { action = "workspace-previous"; cooldown_ms = 150; };
        "Mod+Ctrl+WheelDown" = { action = "window-move-to-workspace-next"; cooldown_ms = 150; };
        "Mod+Ctrl+WheelUp" = { action = "window-move-to-workspace-previous"; cooldown_ms = 150; };
        "Mod+WheelRight" = "window-focus-right";
        "Mod+WheelLeft" = "window-focus-left";
        "Mod+Ctrl+WheelRight" = "column-move-right";
        "Mod+Ctrl+WheelLeft" = "column-move-left";
        "Mod+Shift+WheelDown" = "window-focus-right";
        "Mod+Shift+WheelUp" = "window-focus-left";
        "Mod+Ctrl+Shift+WheelDown" = "column-move-right";
        "Mod+Ctrl+Shift+WheelUp" = "column-move-left";

        "Mod+1" = "workspace-switch 1";
        "Mod+2" = "workspace-switch 2";
        "Mod+3" = "workspace-switch 3";
        "Mod+4" = "workspace-switch 4";
        "Mod+5" = "workspace-switch 5";
        "Mod+6" = "workspace-switch 6";
        "Mod+7" = "workspace-switch 7";
        "Mod+8" = "workspace-switch 8";
        "Mod+9" = "workspace-switch 9";
        "Mod+Ctrl+1" = "window-move-to-workspace 1";
        "Mod+Ctrl+2" = "window-move-to-workspace 2";
        "Mod+Ctrl+3" = "window-move-to-workspace 3";
        "Mod+Ctrl+4" = "window-move-to-workspace 4";
        "Mod+Ctrl+5" = "window-move-to-workspace 5";
        "Mod+Ctrl+6" = "window-move-to-workspace 6";
        "Mod+Ctrl+7" = "window-move-to-workspace 7";
        "Mod+Ctrl+8" = "window-move-to-workspace 8";
        "Mod+Ctrl+9" = "window-move-to-workspace 9";

        "Mod+BracketLeft" = "window-consume-or-expel-left";
        "Mod+BracketRight" = "window-consume-or-expel-right";
        "Mod+Comma" = "window-consume-left";
        "Mod+Period" = "window-consume-or-expel-right";

        "Mod+Alt+R" = "window-cycle-primary-extent";
        "Mod+Shift+R" = "window-cycle-primary-extent-back";
        "Mod+Ctrl+Shift+R" = "window-cycle-secondary-extent";
        "Mod+Ctrl+R" = "window-set-secondary-extent 0.5";

        "Mod+F" = "window-toggle-maximize";
        "Mod+Shift+F" = "window-toggle-fullscreen";
        "Mod+M" = "window-toggle-maximize-to-edges";
        "Mod+Ctrl+F" = "window-set-primary-extent 1.0";
        "Mod+C" = "column-center";
        "Mod+Ctrl+C" = "column-center";
        "Mod+Minus" = "window-modify-primary-extent -0.1";
        "Mod+Equal" = "window-modify-primary-extent 0.1";
        "Mod+Shift+Minus" = "window-modify-secondary-extent -0.1";
        "Mod+Shift+Equal" = "window-modify-secondary-extent 0.1";

        "Mod+V" = "window-toggle-floating";
        "Mod+Shift+V" = "window-focus-switch-floating";
        "Mod+W" = "column-toggle-tabbed";

        "Print" = "spawn screenshot-annotate";
        "Ctrl+Print" = ''spawn mkdir -p "$HOME/Pictures/Screenshots" && grim "$HOME/Pictures/Screenshots/Screenshot-$(date +%Y-%m-%d-%H-%M-%S).png"'';
        "Alt+Print" = ''spawn mkdir -p "$HOME/Pictures/Screenshots" && grim -g "$(slurp)" "$HOME/Pictures/Screenshots/Window-$(date +%Y-%m-%d-%H-%M-%S).png"'';

        "Mod+Escape" = "shortcuts-inhibit-toggle";
        "Mod+Shift+E" = "session-quit";
        "Ctrl+Alt+Delete" = "session-quit";
        "Mod+Shift+P" = "dpms-off";
      };
  };

  home.sessionVariables = {
    XCURSOR_THEME = "Breeze-Adapta-Cursor";
    XCURSOR_PATH = "${config.home.homeDirectory}/.local/share/icons:/run/current-system/sw/share/icons";
  };

  # --- Shell & Zsh ---
  programs.zoxide.enable = true;        # gives you `z` and `zi`
  programs.atuin.enable = true;         # takes over Ctrl+R / up-arrow
  programs.pay-respects.enable = true;  # type `f` after a typo
  programs.nix-your-shell = {
    enable = true;
    package = inputs.nix-your-shell.packages.${pkgs.stdenv.hostPlatform.system}.default;
    enableZshIntegration = true;
  };
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };

  programs.zsh = {
    enable = true;

    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    # Oh My Zsh Integration & Plugins
    oh-my-zsh = {
      enable = true;
      plugins = [
        "git"
        "command-not-found"
      ];
    };

    # Powerlevel10k theme
    plugins = [
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
    ];

    # Environment variables set on shell startup
    sessionVariables = {
      COLORTERM = "truecolor";
      LANG = "en_US.UTF-8";
      LC_ALL = "en_US.UTF-8";
      DENO_INSTALL = "$HOME/.deno";
      NVM_DIR = "$HOME/.nvm";
      VITE_ALLOW_REMOTE_WORKSPACE = "true";
    };

    # Aliases
    shellAliases = {
      # --- Existing ---
      man = "tldr";
      git = "jj git";
      jjpush = "jj bookmark set main -r @- && jj push --remote origin --bookmark main";
      ff = "hyfetch";
      reboot = "systemctl reboot";
      jctl = "journalctl -p 3 -xb";
      nano = "fresh";
      xdg-restart = "systemctl --user restart xdg-desktop-portal-gtk.service xdg-desktop-portal-gnome.service xdg-desktop-portal-wlr.service xdg-desktop-portal.service";
      "xali" = "ssh ashlyn@40.160.23.89";
      "pulsar" = "ssh ashlyn@pulsar.ltd";

      # --- Drop-in replacements ---
      ls = "eza";
      ll = "eza -l";
      la = "eza -la";
      lt = "eza --tree";
      du = "dust";
      df = "duf";
      top = "btop";
      htop = "btop";
      ps = "procs";
      ping = "gping";
      dig = "doggo";
      http = "xh";
      cat = "bat";

      # --- Search, diffs, and utilities ---
      ffind = "fd";
      fuzz = "fzf";
      dshow = "delta";
      bench = "hyperfine";
      wx = "watchexec";
      extract = "ouch decompress";
      compress = "ouch compress";

      # --- TUIs ---
      lg = "lazygit";
      ld = "lazydocker";
      sctl = "systemctl-tui";
      zj = "zellij";
      zja = "zellij attach";

      # --- NixOS (nh / nvd / nix-tree) ---
      nrt = "nh os test /etc/nixos --hostname desktop";
      nrb = "nh os boot /etc/nixos --hostname desktop";
      nixdiff = "nvd diff /run/booted-system /run/current-system";
      ntree = "nix-tree /run/current-system";
    };

    # Early shell startup logic (runs before completions)
    initContent = lib.mkOrder 550 ''
      typeset -g POWERLEVEL9K_INSTANT_PROMPT=off

      # --- PATH additions ---
      typeset -U path fpath
      path=(
        $HOME/.cargo/bin
        $HOME/.local/bin
        $HOME/bin
        $HOME/.deno/bin
        $path
      )
      export PATH

      # --- Secrets (kept outside the repo) ---
      [ -f ~/.config/anthropic/key ] && export ANTHROPIC_API_KEY="''$(cat ~/.config/anthropic/key)"

      if [[ -d "$HOME/.zsh/completions" ]]; then
        fpath=("$HOME/.zsh/completions" $fpath)
      fi

      # --- Custom Shell Functions ---
      rebuild() (
        setopt noxtrace noverbose pipefail
        local github_token
        github_token=$(<${lib.escapeShellArg config.sops.secrets.github-token.path}) || return 1
        if [[ -z "$github_token" ]]; then
          print -u2 -- "SOPS GitHub token is empty; check systemctl --user status sops-nix."
          return 1
        fi
        export NIX_CONFIG="''${NIX_CONFIG-}"$'\n'"access-tokens = github.com=$github_token"
        unset github_token

        cd /etc/nixos || return 1
        jj git fetch --remote origin &&
          jj rebase -b @ -o main@origin || return 1
        local conflicts
        conflicts=$(jj log --no-graph -r 'conflicts() & (main@origin..@)' -T commit_id) || return 1
        if [[ -n "$conflicts" ]]; then
          print -u2 -- "Rebuild stopped: resolve Jujutsu conflicts before continuing."
          return 1
        fi

        if [[ "''${1-}" != --noflake ]]; then
          nix flake update || return 1
        fi

          jj commit -m 'Update NixOS configuration' &&
          nh os switch /etc/nixos --hostname desktop --log-format internal-json \
            --elevation-program /run/wrappers/bin/sudo &&
          nh clean all --keep 1 --elevation-strategy /run/wrappers/bin/sudo &&
          jj bookmark set main -r @- &&
          jj push --remote origin --bookmark main
      )

      # Same as rebuild, but keeps the current flake.lock.
      rebuild-noflake() {
        rebuild --noflake
      }

      mf() {
        sudo $(fc -ln -1)
      }

      # --- External Toolchains & Shell Environment Files ---
      # Homebrew
      [[ -d "/home/linuxbrew/.linuxbrew" ]] && eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"

      # Rust / Cargo
      [[ -f "$HOME/.cargo/env" ]] && source "$HOME/.cargo/env"

      # Deno
      [[ -f "$HOME/.deno/env" ]] && source "$HOME/.deno/env"

      # Vite+
      [[ -f "$HOME/.vite-plus/env" ]] && source "$HOME/.vite-plus/env"

      # NVM
      [[ -s "$NVM_DIR/nvm.sh" ]] && source "$NVM_DIR/nvm.sh" --no-use

      # Source custom env.d scripts
      if [[ -d "$HOME/.config/zsh/env.d" ]]; then
        for env_script in "$HOME/.config/zsh/env.d"/*.sh; do
          [[ -f "$env_script" ]] && source "$env_script"
        done
      fi

      # --- Visual Integrity & Hooks ---
      # Powerlevel10k configuration file
      [[ -f "$HOME/.p10k.zsh" ]] && source "$HOME/.p10k.zsh"

      # Fastfetch startup prompt check
      if [[ -o interactive ]] && [[ -t 1 ]] && command -v fastfetch > /dev/null 2>&1; then
        "fastfetch"
      fi
    '';
  };
}
