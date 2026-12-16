# Hardware configuration for dahlia (ThinkPad X13 Gen1)
# AMD Ryzen 5 PRO 4650U, AMD Renoir GPU, 32GB RAM, 2TB NVMe
# Filesystems / swap are declared in ./disko.nix
{ lib, pkgs, ... }:
{
  environment.systemPackages = [
    pkgs.tpm2-tools
    pkgs.e2fsprogs
  ];

  security.tpm2 = {
    enable = true;
    pkcs11.enable = true;
    tctiEnvironment.enable = true;
  };

  boot = {
    loader = {
      systemd-boot.enable = true;
      efi = {
        canTouchEfiVariables = true;
        efiSysMountPoint = "/efi";
      };
    };

    initrd.availableKernelModules = [
      "nvme"
      "xhci_pci"
      "usb_storage"
      "sd_mod"
      "amdgpu"
    ];
    kernelModules = [ "kvm-amd" ];
    supportedFilesystems = [ "btrfs" ];
  };

  services.fwupd.enable = true;

  services.btrfs.autoScrub = {
    enable = true;
    interval = "monthly";
    fileSystems = [ "/" ];
  };

  hardware = {
    enableRedistributableFirmware = true;
    graphics.enable = true;
    cpu.amd.updateMicrocode = lib.mkDefault true;
  };
}
