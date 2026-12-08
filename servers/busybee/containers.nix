{ config, pkgs, lib, ... }:

let

  cosign_pub = builtins.toFile "cosign.pub" ''
    -----BEGIN PUBLIC KEY-----
    MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEwqelXMaoCs40ES5fQj4qsc+sDgLB
    Rr8QjJW70d1/R5mVBLoTsoEHZ5HLaFwinoAd1+EE/Z1iAu8c8HkOsvnSzA==
    -----END PUBLIC KEY-----
  '';
in

{

system.activationScripts."cosign_pub".text = ''
  mkdir -p /home/apinter/.secret
  install -m 0644 -o root -g root ${cosign_pub} /home/apinter/.secret/cosign.pub
  '';  

systemd.user.services.podman-cleanup = {
    description = "Prune podman storage";
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    after = [ "podman.service" ];
    requires = [ "podman.service" ];
    serviceConfig = {
      Type = "oneshot";
      ExecStart = "${pkgs.podman}/bin/podman system prune -a -f";
    };
};

systemd.user.timers.podman-cleanup = {
    enable = true;
    description = "Enable automated podman cleanup";
    timerConfig = {
      OnCalendar = "daily";
      Persistent = "true";
    };
    wantedBy = [ "timers.target" ];
};

systemd.user.services.crate = {
    enable = true;
    description = "Crate";
    after = [ "network-online.target" "basic.target" "data-Crate.mount" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStart = "${pkgs.bash}/bin/bash /home/apinter/bin/crate_pod.sh";
        Restart = "always";
        RestartSec=15;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.jellyfin = {
    enable = true;
    description = "Jellyfin-pod";
    after = [ "network-online.target" "basic.target" "data-Aurora.mount" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.bash}/bin/bash -c 'for i in {1..30}; do [ -f /mnt/data-Aurora/imhere ] && exit 0; sleep 2; done; exit 1'"
        "-${pkgs.podman}/bin/podman pod rm jellyfin-pod"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/jellyfin.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/jellyfin.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.homepage = {
    enable = true;
    description = "homepage-pod";
    after = [ "network-online.target" "basic.target" "data-Aurora.mount" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
        DOCKER_CONFIG = "/home/apinter/.docker";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pull --authfile=/home/apinter/.secret/auth.json registry.adathor.com/devops/homepage:latest"
        "${pkgs.cosign}/bin/cosign verify --key=/home/apinter/.secret/cosign.pub registry.adathor.com/devops/homepage:latest"
        "-${pkgs.podman}/bin/podman pod rm homepage-pod"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/homepage.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/homepage.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.ara = {
    enable = true;
    description = "ara-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm ara-api-pod"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/ara.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/ara.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.hedgedoc = {
    enable = true;
    description = "hedgedoc-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm hedgedoc"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/hedgedoc.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/hedgedoc.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.parallel = {
    enable = true;
    description = "parallel-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm parallel-pod"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/parallel.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/parallel.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.monitoring = {
    enable = true;
    description = "monitoring-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm monitoring"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/monitoring.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/monitoring.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.gitea = {
    enable = true;
    description = "gitea-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm gitea"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/gitea.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/gitea.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.ittools = {
    enable = true;
    description = "it-tools-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm it-tools-pod"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/it-tools.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/it-tools.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};


systemd.user.services.shopping = {
    enable = true;
    description = "shopping-list-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
        DOCKER_CONFIG = "/home/apinter/.docker";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 120;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm shopping-list"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/shopping.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/shopping.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.atuin-syncer = {
    enable = true;
    description = "atuin-sync-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 120;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm atuin-sync"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/atuin-sync.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/atuin-sync.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.oauth2-svc = {
    enable = true;
    description = "oauth2-proxy-svc-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 120;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm oauth2-proxy"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/oauth2-proxy.yaml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/oauth2-proxy.yaml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.fileshare= {
    enable = true;
    description = "file-serve-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pull --authfile=/home/apinter/.secret/auth.json registry.adathor.com/devops/file-serve:latest"
        "${pkgs.cosign}/bin/cosign verify --key=/home/apinter/.secret/cosign.pub registry.adathor.com/devops/file-serve:latest"
        "-${pkgs.podman}/bin/podman pod rm file-serve"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/file-serve.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/file-serve.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.searxng= {
    enable = true;
    description = "searxng-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm searxng-pod"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/searxng.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/searxng.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.linkwarden-app= {
    enable = true;
    description = "lw-pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm linkwarden"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/linkwarden.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/linkwarden.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.mealie-app = {
    enable = true;
    description = "Mealie pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 120;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm mealie"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/mealie.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/mealie.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.silverbullet-app = {
    enable = true;
    description = "silverbullet pod";
    after = [ "network-online.target" "basic.target" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 120;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm silverbullet-pod"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/silverbullet.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/silverbullet.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.immich = {
    enable = true;
    description = "Immich-pod";
    after = [ "network-online.target" "basic.target" "data-Immich.mount" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {
    };
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pod rm immich-pod"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /home/apinter/kube/immich.yml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /home/apinter/kube/immich.yml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
};

systemd.user.services.ntfy = {
    enable = true;
    description = "ntfy-pod";
    after = [ "network-online.target" "basic.target" "sops-install-secrets.service" ];
    environment = {
        HOME = "/home/apinter";
        LANG = "en_US.UTF-8";
        USER = "apinter";
        DOCKER_CONFIG = "/home/apinter/.docker";
    };
    path = [ 
        "/run/wrappers"
        pkgs.podman
        pkgs.bash
        pkgs.conmon
        pkgs.crun
        pkgs.slirp4netns
        pkgs.su
        pkgs.shadow
        pkgs.fuse-overlayfs
        pkgs.iptables
        config.virtualisation.podman.package
    ];
    unitConfig = {};
    serviceConfig = {
        Type = "simple";
        TimeoutStartSec = 900;
        ExecStartPre = lib.mkBefore [
        "-${pkgs.podman}/bin/podman pull --authfile=/home/apinter/.secret/auth.json binwiederhier/ntfy:latest"
        "-${pkgs.podman}/bin/podman pod rm ntfy"
        ];
        ExecStart = "${pkgs.podman}/bin/podman kube play --authfile=/home/apinter/.secret/auth.json /run/secrets/ntfy.yaml";
        ExecStop = "${pkgs.podman}/bin/podman kube down /run/secrets/ntfy.yaml";
        Restart = "always";
        RestartSec=5;
        RemainAfterExit = true;
    };
    wantedBy = [ "default.target" ];
      restartTriggers = [
    config.sops.secrets."ntfy.yaml".sopsFile
    ];
};
}
