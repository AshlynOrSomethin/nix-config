{ config, lib, pkgs, inputs, ... }:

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

  # Local Segoe UI Emoji font
  segoe-ui-emoji = pkgs.runCommand "segoe-ui-emoji" { } ''
    install -Dm444 ${./fonts/seguiemj.ttf} $out/share/fonts/truetype/seguiemj.ttf
  '';

  # --- ProRes Converter (GTK3 GUI wrapper around ffmpeg) ---
  conversorGuiPy = pkgs.writeText "conversor_gui.py" ''
    import gi
    gi.require_version('Gtk', '3.0')
    from gi.repository import Gtk, Gdk, GLib
    import sys, os, subprocess, threading, tempfile

    tmpdir = sys.argv[1] if len(sys.argv) > 1 else tempfile.mkdtemp()
    ICON = sys.argv[2] if len(sys.argv) > 2 else ""

    VIDEO_EXTS = {'.mp4','.mov','.mkv','.avi','.mpg','.mpeg',
                  '.webm','.flv','.wmv','.dv','.3gp','.3g2',
                  '.gif','.ogv','.m2p','.mpv','.mp2'}

    PROFILES = [
        {"val": 0, "label": "ProRes Proxy", "desc": "Proxy (Smallest file, lowest quality)"},
        {"val": 1, "label": "ProRes LT", "desc": "Light (Good for general offline editing)"},
        {"val": 2, "label": "ProRes 422", "desc": "Standard (Balanced quality/size)"},
        {"val": 3, "label": "ProRes HQ", "desc": "High Quality (Mastering quality)"},
        {"val": 4, "label": "ProRes 4444", "desc": "4444 (Supports Alpha transparency)"},
        {"val": 5, "label": "ProRes 4444 XQ", "desc": "4444 XQ (Maximum data rate)"},
    ]

    class ConversorWindow(Gtk.Window):
        def __init__(self):
            super().__init__(title="Conversor ProRes")
            self.set_default_size(650, 450)
            self.set_position(Gtk.WindowPosition.CENTER)
            self.connect("destroy", lambda _: Gtk.main_quit())

            self.selected_file = None

            vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=12)
            vbox.set_margin_top(15)
            vbox.set_margin_bottom(15)
            vbox.set_margin_start(15)
            vbox.set_margin_end(15)
            self.add(vbox)

            # File selection layout
            file_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
            self.file_label = Gtk.Label(label="No video selected...", xalign=0)
            self.file_label.set_ellipsize(3) # Pango.EllipsizeMode.MIDDLE
            btn_select = Gtk.Button(label="Choose Video...")
            btn_select.connect("clicked", self.on_choose_file)
            
            file_box.pack_start(self.file_label, True, True, 0)
            file_box.pack_start(btn_select, False, False, 0)
            vbox.pack_start(file_box, False, False, 0)

            # Profile dropdown
            profile_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
            profile_label = Gtk.Label(label="Encoding Profile:")
            self.combo = Gtk.ComboBoxText()
            for p in PROFILES:
                self.combo.append_text(p["desc"])
            self.combo.set_active(2) # Default to ProRes 422

            profile_box.pack_start(profile_label, False, False, 0)
            profile_box.pack_start(self.combo, True, True, 0)
            vbox.pack_start(profile_box, False, False, 0)

            # Progress bar & status
            self.progress_bar = Gtk.ProgressBar()
            vbox.pack_start(self.progress_bar, False, False, 0)

            self.status_label = Gtk.Label(label="Ready", xalign=0)
            vbox.pack_start(self.status_label, False, False, 0)

            # Convert Button
            self.btn_convert = Gtk.Button(label="Start Conversion")
            self.btn_convert.set_sensitive(False)
            self.btn_convert.connect("clicked", self.on_convert_clicked)
            vbox.pack_start(self.btn_convert, False, False, 0)

            self.show_all()

        def on_choose_file(self, widget):
            dialog = Gtk.FileChooserDialog(
                title="Select Video File",
                parent=self,
                action=Gtk.FileChooserAction.OPEN
            )
            dialog.add_buttons(
                Gtk.STOCK_CANCEL, Gtk.ResponseType.CANCEL,
                Gtk.STOCK_OPEN, Gtk.ResponseType.OK
            )
            
            filter_video = Gtk.FileFilter()
            filter_video.set_name("Video Files")
            filter_video.add_mime_type("video/*")
            dialog.add_filter(filter_video)

            response = dialog.run()
            if response == Gtk.ResponseType.OK:
                filename = dialog.get_filename()
                if filename:
                    self.selected_file = filename
                    self.file_label.set_text(filename)
                    self.btn_convert.set_sensitive(True)
            dialog.destroy()

        def on_convert_clicked(self, widget):
            if not self.selected_file:
                return
            
            profile_idx = self.combo.get_active()
            self.btn_convert.set_sensitive(False)
            self.status_label.set_text("Converting...")
            self.progress_bar.set_fraction(0.5) # Simulated activity indicator

            def run_ffmpeg():
                output_file = os.path.splitext(self.selected_file)[0] + "_prores.mov"
                cmd = ["ffmpeg", "-i", self.selected_file, "-c:v", "prores_ks", "-profile:v", str(profile_idx), "-c:a", "pcm_s16le", output_file]
                try:
                    subprocess.run(cmd, check=True)
                    GLib.idle_add(self.conversion_complete, True, output_file)
                except Exception as e:
                    GLib.idle_add(self.conversion_complete, False, str(e))

            threading.Thread(target=run_ffmpeg, daemon=True).start()

        def conversion_complete(self, success, msg):
            self.btn_convert.set_sensitive(True)
            self.progress_bar.set_fraction(1.0)
            if success:
                self.status_label.set_text(f"Success! Saved to: {msg}")
            else:
                self.status_label.set_text(f"Error: {msg}")
            return False

    ConversorWindow()
    Gtk.main()
  '';

  conversorProRes = pkgs.stdenv.mkDerivation {
    name = "conversor-prores";
    dontUnpack = true;

    nativeBuildInputs = [
      pkgs.wrapGAppsHook3
      pkgs.gobject-introspection
    ];

    buildInputs = [
      myPython
      pkgs.ffmpeg
      pkgs.gtk3
      pkgs.pango
      pkgs.gdk-pixbuf
      pkgs.atk
      pkgs.glib
      pkgs.gsettings-desktop-schemas
    ];

    installPhase = ''
      mkdir -p $out/bin
      makeWrapper ${myPython}/bin/python3 $out/bin/conversor-prores \
        --add-flags "${conversorGuiPy}" \
        --prefix PATH : "${pkgs.lib.makeBinPath [ pkgs.ffmpeg myPython ]}"
    '';
  };

  conversorDesktop = pkgs.makeDesktopItem {
    name = "conversor-prores";
    desktopName = "Conversor ProRes";
    exec = "conversor-prores";
    icon = "video-x-generic";
    terminal = false;
    categories = [ "AudioVideo" "Video" ];
  };

  # --- VS Code with Marketplace Extensions ---
  marketplace =
    (pkgs.nix-vscode-extensions.forVSCodeVersion pkgs.vscode.version).vscode-marketplace;

  vscode = pkgs.vscode-with-extensions.override {
    vscode = pkgs.vscode.overrideAttrs (old: {
      # Workarounds for Copilot's bundled native runtime:
      # - nixpkgs#573021: the asar repack drops the executable bit.
      # - It dlopen()s libssl.so.3/libcrypto.so.3 for native TLS certs, but it's
      #   patched to Nix's glibc (so nix-ld doesn't apply) and its rpath lacks
      #   openssl. Add openssl to its rpath using appendRunpaths (autoPatchelfHook
      #   rewrites rpaths after postFixup, so we use the build's own option).
      appendRunpaths = (old.appendRunpaths or [ ]) ++ [ "${pkgs.lib.getLib pkgs.openssl}/lib" ];
      postFixup = (old.postFixup or "") + ''
        find "$out/lib/vscode/resources/app" -type f -name copilot-runtime -exec chmod +x {} +
      '';
    });

    vscodeExtensions = with marketplace; [
      # Nix
      jnoortheen.nix-ide

      # Java
      redhat.java
      vscjava.vscode-java-debug
      vscjava.vscode-java-test
      vscjava.vscode-maven
      vscjava.vscode-gradle
      vscjava.vscode-java-dependency

      # C / C++
      llvm-vs-code-extensions.vscode-clangd
      ms-vscode.cmake-tools
      ms-vscode.makefile-tools

      # General quality of life
      editorconfig.editorconfig
      eamodio.gitlens
      usernamehw.errorlens

      # Looks
      catppuccin.catppuccin-vsc
      catppuccin.catppuccin-vsc-icons
      nataliefruitema.modern-purple-theme

      # Remote development
      ms-vscode-remote.remote-ssh
      ms-vscode-remote.remote-ssh-edit
      ms-vscode.remote-explorer

      # YAML and TOML (JSON is built in)
      redhat.vscode-yaml
      tamasfe.even-better-toml

      # RPM spec syntax (attribute starts with a digit, so it needs quoting)
      marketplace."1dot75cm".rpmspec

      # Ships a native debugger binary, so use the NixOS-patched build
      marketplace.vadimcn.vscode-lldb
    ];
  };
in
{
  # --- Nixpkgs Overlays & Unfree ---
  nixpkgs.overlays = [ inputs.nix-vscode-extensions.overlays.default ];

  # corefonts and vista-fonts are unfree
  nixpkgs.config.allowUnfreePredicate = pkg:
    builtins.elem (lib.getName pkg) [
      "corefonts"
      "vista-fonts"
    ];

  # --- Desktop Session & System Programs ---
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

  environment.sessionVariables = {
    VK_DRIVER_FILES = "/run/opengl-driver/share/vulkan/icd.d";
    NIXOS_OZONE_WL = "1"; # Native Wayland for Electron apps (applies at next login)
    OPENCODE_ENABLE_EXA = "1";
  };

  programs.java = {
    enable = true;
    package = pkgs.zulu25;
  };

  programs.gnupg.agent = {
    enable = true;
    pinentryPackage = pkgs.pinentry-gnome3;
  };

  # --- Gaming ---
  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-cachyos-bin_x86_64_v3 ];
  };
  programs.gamemode.enable = true;

  # --- DaVinci Resolve & OpenCL ---
  environment.variables = {
    RUSTICL_ENABLE = "radeonsi";
  };

  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      mesa.opencl
    ];
  };

  # --- Flatpak ---
  services.flatpak = {
    enable = true;
    update.onActivation = true;

    # mkOptionDefault keeps the default flathub remote
    remotes = lib.mkOptionDefault [
      {
        name = "flatpark";
        location = "https://dl.flatpark.org/flatpark.flatpakrepo";
      }
    ];

    packages = [
      "io.github.kolunmi.Bazaar"
      "com.github.tchx84.Flatseal"
      "org.kde.Sdk//6.10"
      "com.usebottles.bottles"
      {
        appId = "io.github.wyze3306.BedrockOnLinux";
        origin = "flatpark";
      }
    ];
  };

  # --- Fonts ---
  fonts.packages = with pkgs; [
    # Noto / general
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-color-emoji
    liberation_ttf

    # Coding / terminal
    fira-code
    fira-code-symbols
    powerline-fonts
    mplus-outline-fonts.githubRelease
    dina-font
    proggyfonts
    terminus_font

    # Microsoft fonts
    corefonts    # Andale Mono, Arial, Arial Black, Comic Sans MS, Courier New,
                 # Georgia, Impact, Times New Roman, Trebuchet MS, Verdana, Webdings
    vista-fonts  # Calibri, Cambria, Candara, Consolas, Constantia, Corbel

    # Local font
    segoe-ui-emoji
  ] ++ builtins.filter lib.attrsets.isDerivation (builtins.attrValues pkgs.nerd-fonts);

  # Prefer Segoe UI Emoji, fall back to Noto
  fonts.fontconfig.defaultFonts.emoji = [ "Segoe UI Emoji" "Noto Color Emoji" ];

  # --- System Packages ---
  environment.systemPackages = with pkgs; [
    # CLI, desktop & media tools
    alpaca
    antigravity-cli
    appstream
    atuin
    bat
    bitwarden-cli
    btop
    cargo
    clang-tools
    claude-code
    cmake
    comma
    conversorDesktop
    conversorProRes
    davinci-resolve
    delta
    direnv
    doggo
    duf
    dust
    efibootmgr
    eza
    fastfetch
    fd
    ffmpeg
    firefox
    flatpak-builder
    fuzzel
    fzf
    gcc
    gdb
    gh
    ghostty
    git
    gitoxide
    gnumake
    gparted
    gping
    grim
    gruvbox-gtk-theme
    gst_all_1.gst-plugins-bad
    gst_all_1.gst-plugins-base
    gst_all_1.gst-plugins-good
    gst_all_1.gst-plugins-ugly
    gst_all_1.gstreamer
    (heroic.override {
      extraPkgs = p: [ p.gamescope p.gamemode ];
    })
    hyfetch
    hyperfine
    inotify-tools
    inputs.fresh.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.jj.packages.${pkgs.stdenv.hostPlatform.system}.default
    intellij-idea
    jd-gui-duo
    jq
    killall
    lazydocker
    lazygit
    libargon2
    libinput
    libsecret
    lunar-client
    myPython # Replaces plain python3 and pygobject3
    nh
    nix-direnv
    nix-tree
    nodejs
    nvd
    opencode
    ouch
    overskride
    pay-respects
    pinentry-qt
    procs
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
    t3code
    tealdeer
    vscode
    watchexec
    wget
    wl-clipboard
    xh
    xwayland-satellite
    zellij
    zoxide
  ];
}
