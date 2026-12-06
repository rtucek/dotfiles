{ ... }:
{
  nixpkgs.overlays = [
    (import ./tuxedo-drivers.nix)
  ];
}
