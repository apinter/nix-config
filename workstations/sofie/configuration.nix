{ config, pkgs, callPackage, ... }:

{
  imports =
    [
      ../../modules/monitoring/node-exporter.nix
      ../../modules/systemd-user/flatpak-auto-update.nix
      ../../modules/hardware/accel.nix
      ../../modules/system/gitea-runner.nix
      ../../modules/system/garbagecollect.nix
      ../../modules/system/autoupgrade.nix
      ../../modules/system/fonts.nix
      ../../modules/DE/plasma6.nix
      ../../modules/system/printer.nix
      ../../modules/hardware/fwupd.nix
      #../../modules/system/journald.nix
      ../../modules/networking/ssh.nix
      ../../modules/system/locales.nix
      ../../modules/users/sofie.nix
      ../../modules/users/adathor.nix
      ../../modules/users/devops_group.nix
      ../../modules/networking/network_manager.nix
      ../../modules/system/btrfs.nix
      ../../modules/system/docker.nix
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
      ../../modules/system/binary_cache_client.nix
      ./containers.nix
      ./hardware-configuration.nix
    ];

  networking.hostName = "sofie";

  fileSystems."/home/sofie/Reno" = {
      device = "172.168.1.3:/shirayuki/Home/sofie";
      fsType = "nfs";
  };

  fileSystems."/home/sofie/VMs" = {
      device = "/dev/disk/by-uuid/4cca616f-6396-4baa-9370-a2b345b9c57c";
      fsType = "btrfs";
      options = [ "compress=zstd:1" ];
  };

  environment.systemPackages = with pkgs; [
    pkgs.sane-backends
    pkgs.gutenprint
    pkgs.brlaser
    pkgs.brscan5
    pkgs.brscan4
  ];

  services.borgbackup.jobs.main = {
    paths = [
      "/.snapshots/HOME-SNAPSHOT"
      "/.snapshots/VAR-SNAPSHOT/lib/containers/storage/volumes"
    ];
    encryption.mode = "none";
    repo = "/home/sofie/Reno/BorgBackup";
    compression = "auto,zstd";
    startAt = "daily";
    inhibitsSleep = true;
    persistentTimer = true;
    readWritePaths = [
      "/.snapshots"
    ];
    extraCreateArgs = [
      "--progress"
      "--stats"
    ];
    prune.keep = {
      daily = 7;
      weekly = 4;
      monthly = -1;
    };
    exclude = [ 
      "**/.cache"
      "**/.local"
      "**/cache"
    ];

    preHook = ''
      if [ ! -d "/.snapshots" ]; then
        ${pkgs.btrfs-progs}/bin/btrfs subvolume create /.snapshots
      fi

      if [ -d "/.snapshots/HOME-SNAPSHOT" ]; then
        ${pkgs.btrfs-progs}/bin/btrfs subvolume delete /.snapshots/HOME-SNAPSHOT
        ${pkgs.btrfs-progs}/bin/btrfs subvolume delete /.snapshots/VAR-SNAPSHOT
      fi

      ${pkgs.btrfs-progs}/bin/btrfs subvolume snapshot -r /home /.snapshots/HOME-SNAPSHOT
      ${pkgs.btrfs-progs}/bin/btrfs subvolume snapshot -r /var /.snapshots/VAR-SNAPSHOT
    '';

    postHook = ''
      source /opt/mtx/mtx.env

        if [ "$exitStatus" -eq 0 ]; then
          borg_status_msg="✅ Success"
        else
          borg_status_msg="❌ Failed"
        fi

      ${pkgs.btrfs-progs}/bin/btrfs subvolume delete /.snapshots/HOME-SNAPSHOT
      ${pkgs.btrfs-progs}/bin/btrfs subvolume delete /.snapshots/VAR-SNAPSHOT
      ${pkgs.curl}/bin/curl -X PUT "https://matrix.adathor.com/_matrix/client/r0/rooms/$MY_MTX_ROOMID/send/m.room.message/$(date +%s)?access_token=$MY_MTX_TOKEN" -H "Content-Type: application/json" --data "{\"msgtype\":\"m.text\",\"body\":\"$HOSTNAME backup status is: $borg_status_msg \"}"
    '';
  };

  system.stateVersion = "23.05";
}
