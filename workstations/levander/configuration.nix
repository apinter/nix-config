{ modulesPath, config, lib, pkgs, meta, ... }:

{
  imports =
    [
      ../../modules/monitoring/node-exporter.nix
      ../../modules/systemd-user/flatpak-auto-update.nix
      ../../modules/hardware/amd_video.nix
      ../../modules/system/garbagecollect.nix
      ../../modules/system/autoupgrade.nix
      ../../modules/system/fonts.nix
      ../../modules/DE/plasma6.nix
      ../../modules/hardware/fwupd.nix
      #../../modules/system/journald.nix
      ../../modules/networking/ssh.nix
      ../../modules/system/locales.nix
      ../../modules/users/sofie.nix
      ../../modules/users/adathor.nix
      ../../modules/users/devops_group.nix
      ../../modules/networking/network_manager.nix
      ../../modules/system/btrfs.nix
      ../../modules/system/podman.nix
      ../../modules/system/mainline_kernel.nix
      ../../modules/system/pipewire.nix
      ../../modules/system/systemd-boot.nix
      ../../modules/system/zram.nix
      ../../modules/system/rtkit.nix
      ../../modules/networking/fw_off.nix
      ../../modules/networking/tailscale.nix
      ../../modules/hardware/bluetooth.nix
      ../../modules/system/nix_cfg.nix
      ../../modules/system/flatpak_portals.nix
      ../../modules/system/plymouth.nix
      ../../modules/system/printer_user.nix
      ../../modules/system/binary_cache_client.nix
      ./disk-config.nix
    ];

  networking.hostName = "levander";

  powerManagement.resumeCommands = "${pkgs.kmod}/bin/rmmod atkbd; ${pkgs.kmod}/bin/modprobe atkbd reset=1";

  services.printing.enable = true;
  system.stateVersion = "23.05";
}
