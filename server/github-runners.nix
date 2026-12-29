{ pkgs, ... }:

let
  tokenFile = "/var/lib/secrets/github-runner-token";
  runnerRoot = "/home/ashlyn/Documents/GitHub/runner";
  playwrightFonts = with pkgs; [
    dejavu_fonts
    liberation_ttf
    noto-fonts
    noto-fonts-color-emoji
  ];
  playwrightBrowsers = pkgs.playwright-driver.browsers.override {
    withFirefox = false;
    withWebkit = false;
    withFfmpeg = false;
  };
  playwrightChromiumRevision = pkgs.playwright-driver.browsersJSON."chromium-headless-shell".revision;
  playwrightHeadlessShell = "${playwrightBrowsers}/chromium_headless_shell-${playwrightChromiumRevision}/chrome-headless-shell-linux64/chrome-headless-shell";

  mkOrgRunner = org: {
    enable = true;
    url = "https://github.com/${org}";
    name = "pulsar-${org}";
    inherit tokenFile;
    replace = true;
    user = "ashlyn";
    group = "users";
    workDir = "${runnerRoot}/${org}";
    extraLabels = [ "nixos" "pulsar" org ];
    extraEnvironment = {
      PLAYWRIGHT_BROWSERS_PATH = "${playwrightBrowsers}";
      PLAYWRIGHT_SKIP_VALIDATE_HOST_REQUIREMENTS = "true";
      PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD = "1";
      PLAYWRIGHT_HOST_PLATFORM_OVERRIDE = "ubuntu-24.04";
      PLAYWRIGHT_HEADLESS_SHELL = playwrightHeadlessShell;
    };
    extraPackages = with pkgs; [
      bash
      coreutils
      curl
      gawk
      gh
      git
      gnutar
      gzip
      jq
      maven
      nodejs
      python3
      unzip
      yarn
      zip
      zulu25
    ];
    serviceOverrides = {
      ProtectHome = false;
    };
  };
in
{
  fonts.packages = playwrightFonts;

  systemd.tmpfiles.rules = [
    "d ${runnerRoot} 0755 ashlyn users -"
    "d ${runnerRoot}/PulsarMC 0755 ashlyn users -"
    "d ${runnerRoot}/Xalitoria 0755 ashlyn users -"
  ];

  services.github-runners = {
    PulsarMC = mkOrgRunner "PulsarMC";
    Xalitoria = mkOrgRunner "Xalitoria";
  };
}
