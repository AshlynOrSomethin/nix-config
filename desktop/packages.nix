{ pkgs, inputs, ... }:

let
  gparted = pkgs.gparted.overrideAttrs (old: {
    preFixup = (old.preFixup or "") + ''
      gappsWrapperArgs+=(
        --set GTK_THEME Gruvbox-Dark
        --prefix XDG_DATA_DIRS : "${pkgs.gruvbox-gtk-theme}/share"
      )
    '';
  });

  # Custom python environment with pygobject3 included globally
  myPython = pkgs.python3.withPackages (ps: [
    ps.pygobject3
  ]);
in
{
  programs.qylock = {
    enable = true;
    theme = "pixel-night-city";
    quickshell.enable = false;
  };

  # programs.niri.enable = true;
  # programs.niri.package = inputs.niri.packages.${pkgs.stdenv.hostPlatform.system}.niri;
  programs.umbriel.enable = true;
  programs.dank-material-shell = {
    enable = true;
    enableCalendarEvents = false;
    systemd.enable = true;
  };
  programs.dux-search.enable = true;
  programs.dux-search.systemd.enable = true;

  # Serve file open/save dialogs with dux-files under umbriel
  xdg.portal.config.umbriel."org.freedesktop.impl.portal.FileChooser" = [ "dfiles" ];

  programs.nix-ld.enable = true;
  programs.nix-ld.libraries = with pkgs; [
    alsa-lib
    libpulseaudio
    libxkbcommon
    openssl
    stdenv.cc.cc.lib
    vulkan-loader
    wayland
    zlib
  ];

  environment.sessionVariables.VK_DRIVER_FILES =
    "/run/opengl-driver/share/vulkan/icd.d";

  programs.java = {
    enable = true;
    package = pkgs.zulu25;
  };

  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-gnome3;
  };

  environment.systemPackages = with pkgs; [
    alpaca
    atuin
    bat
    bitwarden-cli
    btop
    cargo
    comma
    claude-code
    delta
    direnv
    doggo
    duf
    dust
    efibootmgr
    eza
    fd
    ffmpeg
    firefox
    fuzzel
    fzf
    gh
    ghostty
    git
    gitoxide
    gparted
    gping
    grim
    gruvbox-gtk-theme
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-ugly
    gst_all_1.gstreamer
    hyfetch
    hyperfine
    inotify-tools
    inputs.fresh.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.jj.packages.${pkgs.stdenv.hostPlatform.system}.default
    jd-gui-duo
    jq
    jetbrains.idea
    jetbrains-toolbox
    killall
    lazydocker
    lazygit
    libargon2
    libinput
    libsecret
    lunar-client
    fastfetch
    nh
    nix-direnv
    nix-tree
    nodejs
    nvd
    opencode
    overskride
    ouch
    pay-respects
    pinentry-qt
    procs
    myPython                    # Replaces plain python3 and pygobject3
    qt6Packages.qt6ct
    ripgrep
    ruffle
    rustc
    sbctl
    sequoia-chameleon-gnupg
    sequoia-sq
    sequoia-sqv
    sshfs
    systemctl-tui
    tealdeer
    t3code
    watchexec
    wget
    wl-clipboard
    xh
    xwayland-satellite
    zellij
    zoxide
  ];
}
