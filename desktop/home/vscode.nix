# vscode.nix
{ pkgs, inputs, ... }:

let
  # Extensions compatible with the VS Code version in nixpkgs
  marketplace =
    (pkgs.nix-vscode-extensions.forVSCodeVersion pkgs.vscode.version).vscode-marketplace;

  # VS Code with extensions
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
      vscode-extensions.vadimcn.vscode-lldb
    ];
  };

in {
  nixpkgs.overlays = [ inputs.nix-vscode-extensions.overlays.default ];

  # Environment variables
  environment.sessionVariables = {
    NIXOS_OZONE_WL = "1";  # Native Wayland for Electron apps (applies at next login)
    OPENCODE_ENABLE_EXA = "1";
  };

  environment.systemPackages = [
    # Tools the extensions call out to
    nixd
    nixfmt
    clang-tools
    gcc
    gdb
    cmake
    gnumake

    # VS Code with extensions
    vscode
  ];
}
