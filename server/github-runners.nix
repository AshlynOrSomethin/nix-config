{ lib, pkgs, ... }:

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

  pulsarRunnerCount = 6;
  pulsarRunnerIndices = lib.range 1 pulsarRunnerCount;

  mkOrgRunner = { org, name ? "pulsar-${org}", workDir ? "${runnerRoot}/${org}" }: {
    enable = true;
    url = "https://github.com/${org}";
    inherit name tokenFile workDir;
    replace = true;
    user = "ashlyn";
    group = "users";
    extraLabels = [ "nixos" "pulsar" org ];
    extraEnvironment = {
      DOCKER_HOST = "unix:///run/user/1000/podman/podman.sock";
      TESTCONTAINERS_RYUK_DISABLED = "true";
      GRADLE_USER_HOME = "${workDir}/.gradle";
      GRADLE_OPTS = "-Duser.home=${workDir}";
      MAVEN_OPTS = "-Duser.home=${workDir} -Dmaven.repo.local=${workDir}/.m2/repository";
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
      glibc.bin
      gnutar
      gzip
      jq
      maven
      nodejs
      patch
      python3
      unzip
      yarn
      zip
      zulu25
    ];
    serviceOverrides = {
      ProtectHome = false;
      # Allow Chromium's sandbox (Playwright) to drop capabilities via capset(2).
      SystemCallFilter = lib.mkForce [
        "~@clock"
        "~@cpu-emulation"
        "~@module"
        "~@mount"
        "~@obsolete"
        "~@raw-io"
        "~@reboot"
        "~setdomainname"
        "~sethostname"
      ];
    };
  };
in
{
  fonts.packages = playwrightFonts;

  systemd.tmpfiles.rules = [
    "d ${runnerRoot} 0755 ashlyn users -"
    "d ${runnerRoot}/Xalitoria 0755 ashlyn users -"
  ] ++ map (n: "d ${runnerRoot}/PulsarMC-${toString n} 0755 ashlyn users -") pulsarRunnerIndices;

  services.github-runners =
    lib.listToAttrs (
      map (n: lib.nameValuePair "PulsarMC-${toString n}" (mkOrgRunner {
        org = "PulsarMC";
        name = "pulsar-PulsarMC-${toString n}";
        workDir = "${runnerRoot}/PulsarMC-${toString n}";
      })) pulsarRunnerIndices
    )
    // {
      Xalitoria = mkOrgRunner { org = "Xalitoria"; };
    };
}
