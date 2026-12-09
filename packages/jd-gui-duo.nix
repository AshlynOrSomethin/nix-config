{
  lib,
  stdenvNoCC,
  fetchurl,
  autoPatchelfHook,
  xz,
  alsa-lib,
  freetype,
  libx11,
  libxext,
  libxi,
  libxrender,
  libxtst,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "jd-gui-duo";
  version = "2.0.118";

  src = fetchurl {
    url = "https://github.com/nbauma109/jd-gui-duo/releases/download/${finalAttrs.version}/jd-gui-duo-linux-${finalAttrs.version}.tar.xz";
    hash = "sha256-Q1hefC/i81n4IDSmdGVomuHroLddX1/1CYLCZO2UlWo=";
  };

  nativeBuildInputs = [
    autoPatchelfHook
    xz
  ];

  dontUnpack = true;
  dontBuild = true;

  buildInputs = [
    alsa-lib
    freetype
    libx11
    libxext
    libxi
    libxrender
    libxtst
  ];

  installPhase = ''
    runHook preInstall

    appDir="$out/opt/jd-gui-duo"
    mkdir -p "$appDir" "$out/bin" "$out/share/applications" \
      "$out/share/icons/hicolor/128x128/apps" "$out/share/mime/packages"
    tar -xJf "$src" -C "$appDir"
    find "$appDir/jre/legal" -type l -print0 | while IFS= read -r -d "" link; do
      target=$(readlink "$link" | tr '\\' '/')
      ln -sfn "$target" "$link"
    done
    chmod +x "$appDir"/jre/bin/*

    cat > "$out/bin/jd-gui-duo" <<EOF
    #!${stdenvNoCC.shell}
    exec "$appDir/jd-gui-duo.sh" "\$@"
    EOF
    chmod +x "$out/bin/jd-gui-duo"

    cp "$appDir/jd-gui-duo.png" "$out/share/icons/hicolor/128x128/apps/"
    cp "$appDir/jd-gui-duo-mime.xml" "$out/share/mime/packages/"
    cat > "$out/share/applications/jd-gui-duo.desktop" <<EOF
    [Desktop Entry]
    Type=Application
    Name=JD-GUI Duo
    GenericName=Java Decompiler
    Comment=Browse and decompile Java archives and class files
    Exec=$out/bin/jd-gui-duo %F
    Icon=jd-gui-duo
    Terminal=false
    Categories=Development;Utility;
    StartupWMClass=org-jd-gui-App
    MimeType=application/java-archive;application/x-java-archive;application/x-java-applet;application/x-java-war-archive;application/x-java-enterprise-archive;application/x-java-android-library;application/x-java-module;application/x-java-karaf-archive;
    EOF

    runHook postInstall
  '';

  meta = {
    description = "Multi-decompiler desktop GUI for Java archives and class files";
    homepage = "https://github.com/nbauma109/jd-gui-duo";
    license = lib.licenses.gpl3Plus;
    mainProgram = "jd-gui-duo";
    platforms = lib.platforms.linux;
  };
})
