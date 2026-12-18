{ pkgs, ... }:

{
  hardware.graphics= {
    enable = true;
    enable32Bit = true;
    extraPackages = [ 
      pkgs.mesa
      pkgs.amdvlk
    ];
    extraPackages32 = with pkgs; [
      driversi686Linux.amdvlk
    ];
  };
}
