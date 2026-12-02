{ config, lib, pkgs, ... }:

{
  services.nix-serve = {
    enable = true;
    port = 5000;
    bindAddress = "100.90.221.118";
    secretKeyFile = "/var/lib/nix-serve/secret-key";
  };
}
