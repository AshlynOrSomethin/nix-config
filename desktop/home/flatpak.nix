{ pkgs, lib, ... }:

{
  environment.systemPackages = with pkgs; [
    flatpak-builder
    appstream
  ];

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
}
