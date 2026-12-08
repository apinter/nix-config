{ config, ... }:
{
  sops = {
    age.sshKeyPaths = [ "/etc/ssh/ssh_host_ed25519_key" ];
    useSystemdActivation = true;
  };

  sops.secrets."ntfy.yaml" = {
    sopsFile = ../../secrets/pods/ntfy.yaml.enc;
    format = "binary";
    owner = "apinter";
    mode = "0400";
  };
}

