{ config, pkgs, callPackage, modulesPath, ... }:

{
  imports =
    [
      ../../modules/systemd-user/flatpak-auto-update.nix
      ../../modules/system/gitea-runner.nix
      ../../modules/monitoring/node-exporter.nix
      ../../modules/hardware/amd_video.nix
      ../../modules/system/garbagecollect.nix
      ../../modules/system/autoupgrade.nix
      ../../modules/system/fonts.nix
      # ../../modules/system/greetd.nix
      # ../../modules/DE/hyprland.nix
      ../../modules/DE/gnome.nix
      ../../modules/hardware/fwupd.nix
      #../../modules/system/journald.nix
      ../../modules/networking/ssh.nix
      ../../modules/system/locales.nix
      ../../modules/users/devops_group.nix
      ../../modules/users/adathor.nix
      ../../modules/users/bryxina.nix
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
      ../../modules/hardware/bluetooth.nix
      ../../modules/system/nix_cfg.nix
      ../../modules/system/flatpak_portals.nix
      # ../../modules/system/steam.nix
      ../../modules/system/plymouth.nix
      ../../modules/system/printer_user.nix
      ../../modules/networking/tailscale.nix
      ../../modules/system/binary_cache_client.nix
      ./hardware-configuration.nix
      # ./containers.nix
      # ./secret.nix
      
    ];

  networking.hostName = "bryxina";
  
  fileSystems."/home/bryxina/Reno" = {
      device = "172.168.1.3:/shirayuki/Home/skye";
      fsType = "nfs";
  };

  fileSystems."/home/bryxina/Steam" = {
      device = "/dev/disk/by-label/DATA";
      fsType = "btrfs";
      options = [ "subvol=STEAM" "compress=zstd:1" ];
  };

  fileSystems."/home/bryxina/Store" = {
      device = "/dev/disk/by-label/DATA";
      fsType = "btrfs";
      options = [ "subvol=STORE" "compress=zstd:1" ];
  };

  services.borgbackup.jobs.main = {
    paths = "/.snapshots/HOME-SNAPSHOT";
    encryption.mode = "none";
    repo = "/home/bryxina/Reno/BorgBackup";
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
      daily = 2;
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
      fi

      ${pkgs.btrfs-progs}/bin/btrfs subvolume snapshot -r /home /.snapshots/HOME-SNAPSHOT
    '';

    postHook = ''
      source /opt/mtx/mtx.env

        if [ "$exitStatus" -eq 0 ]; then
          borg_status_msg="✅ Success"
        else
          borg_status_msg="❌ Failed"
        fi

      ${pkgs.btrfs-progs}/bin/btrfs subvolume delete /.snapshots/HOME-SNAPSHOT
      ${pkgs.curl}/bin/curl -X PUT "https://matrix.adathor.com/_matrix/client/r0/rooms/$MY_MTX_ROOMID/send/m.room.message/$(date +%s)?access_token=$MY_MTX_TOKEN" -H "Content-Type: application/json" --data "{\"msgtype\":\"m.text\",\"body\":\"$HOSTNAME backup status is: $borg_status_msg \"}"
    '';
  };

  # systemd.services.copy-config-testrun = {
  #   enable = true;
  #   wantedBy = [ "multi-user.target" ];
  #   after = [ "sops-install-secrets.service" ];
  #
  #   unitConfig.ConditionPathIsDirectory = "/opt";
  #
  #   serviceConfig = {
  #     Type = "oneshot";
  #     ExecStartPre = "${pkgs.coreutils}/bin/sleep 3";
  #   };
  #
  #   script = ''
  #     set -eu
  #
  #     ${pkgs.coreutils}/bin/install -m 0644 -o root -g root \
  #       ${../../secrets/file.tst} /opt/test1
  #     ${pkgs.coreutils}/bin/install -m 0644 -o root -g root \
  #       /run/secrets/justatest.yaml /opt/test.yaml
  #   '';
  # };

  system.stateVersion = "23.05"; 
}
