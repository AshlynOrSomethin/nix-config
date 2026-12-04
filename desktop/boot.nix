{ pkgs, ... }:

let
  kernelPackages = pkgs.linuxPackages_cachyos-eac-bin;
  kernel = kernelPackages.kernel.overrideAttrs (old: {
    nativeBuildInputs = (old.nativeBuildInputs or [ ]) ++ [ pkgs.kmod ];
    postInstall = (old.postInstall or "") + ''
      depmod -b "$out" ${kernelPackages.kernel.modDirVersion}
    '';
  });
in
{
  environment.systemPackages = [
    pkgs.sbctl
    pkgs.linux_cachyos-eac-bin.enroll
  ];

  # The binary kernel ships modules without the index needed by NixOS initrds.
  boot.kernelPackages = kernelPackages.extend (_final: _prev: { inherit kernel; });
  boot.initrd.kernelModules = [ "amdgpu" ];

  services.bootvine.enable = true;
  services.bootvine.kmscon.enable = false;
  boot.consoleLogLevel = 3;
  boot.kernelParams = [
    "quiet"
    "rd.udev.log_level=3"
    "rd.systemd.show_status=auto"
  ];

  boot.loader.grub.enable = false;
  boot.loader.efi.canTouchEfiVariables = true;

  chaotic.cachyos-eac.enable = true;
  chaotic.cachyos-eac.service.enable = true;
}
