{ ... }:
{
  nixpkgs.overlays = [
    (import ./mycli.nix)
  ];
}
