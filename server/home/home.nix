{ config, lib, pkgs, inputs, ... }:
{
  home.stateVersion = "26.05"; # match your NixOS stateVersion

  imports = [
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
  # This config is shared by several users; skip decryption for those without an age key.
  systemd.user.services.sops-nix.Unit.ConditionPathExists = config.sops.age.keyFile;

  # --- Home Packages & Services ---
  home.packages = with pkgs; [
    antigravity-cli
    age
    nix-output-monitor
    sops
  ];

  services.udiskie = {
    enable = true;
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
    envExtra = ''
      export LD_LIBRARY_PATH="${pkgs.lib.getLib pkgs.openssl}/lib''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
    '';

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
      jjpush = "jj bookmark set main -r @- && jj git push --remote origin --bookmark main";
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
      nrt = "nh os test /etc/nixos --hostname server";
      nrb = "nh os boot /etc/nixos --hostname server";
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
          nh os switch /etc/nixos --hostname server --log-format internal-json &&
          nh clean all --keep 1 --elevation-strategy /run/wrappers/bin/sudo &&
          jj bookmark set main -r @- &&
          jj git push --remote origin --bookmark main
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
