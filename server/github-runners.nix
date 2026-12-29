{ pkgs, ... }:

let
  tokenFile = "/var/lib/secrets/github-runner-token";
  runnerRoot = "/home/ashlyn/Documents/GitHub/runner";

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
    extraPackages = with pkgs; [
      bash
      coreutils
      curl
      gh
      git
      gnutar
      gzip
      jq
      nodejs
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
