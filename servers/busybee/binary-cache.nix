{ config, lib, pkgs, ... }:

{
  services.nix-serve = {
    enable = true;
    package = pkgs.nix-serve-ng;
    bindAddress = "100.90.221.118";
    port = 5000;
    secretKeyFile = "/var/lib/nix-serve/secret-key";
  };
}
