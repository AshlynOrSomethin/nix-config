{ pkgs, ... }:

{
  virtualisation.libvirtd = {
    enable = true;
  };

  programs.virt-manager.enable = true;

  users.users.ashlyn.extraGroups = [ "libvirtd" "kvm" ];

  virtualisation.podman = {
    enable = true;
    defaultNetwork.settings.dns_enabled = true;
  };

  environment.systemPackages = [ pkgs.distrobox ];
}
