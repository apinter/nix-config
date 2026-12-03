{config, lib, pkgs, ...}:

{ 
  nix.settings.extra-substituters = [
    "http://100.90.221.118:5000"
  ];
  nix.settings.extra-trusted-public-keys = [
    "busybee-cache-1:71UevA7IQi136p5Fvm6afv4VTUk5MmemIp3GdyIKWvc="
  ];
 }
