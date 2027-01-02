{ lib, rustPlatform, src }:

rustPlatform.buildRustPackage {
  pname = "fetchcord";
  version = "${(lib.importTOML "${src}/crates/cli/Cargo.toml").package.version}-unstable-${src.shortRev}";
  inherit src;

  cargoLock.lockFile = "${src}/Cargo.lock";

  cargoBuildFlags = [ "-p" "fetchcord" "--bin" "fetchcord" ];
  cargoTestFlags = [ "--workspace" ];
  checkFlags = [
    # Reads the host's OS release, which the build sandbox does not have.
    "--skip=missing_binary_is_reported_and_native_takes_over"
  ];

  postInstall = ''
    # The menu entry starts the background app, not the terminal tool.
    substituteInPlace packaging/fetchcord.desktop \
      --replace-fail "Exec=fetchcord" "Exec=fetchcord app"
    install -Dm644 packaging/fetchcord.desktop -t "$out/share/applications"
    install -Dm644 packaging/fetchcord.svg -t "$out/share/icons/hicolor/scalable/apps"
  '';

  meta = {
    description = "Show your system information as Discord Rich Presence";
    homepage = "https://github.com/fetchcord/FetchCord";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
    mainProgram = "fetchcord";
  };
}
