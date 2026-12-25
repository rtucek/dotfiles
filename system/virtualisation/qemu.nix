{
  config,
  lib,
  pkgs,
  ...
}:
{
  environment.systemPackages = lib.mkIf config.rtucek.virtualisation.qemu.enable [
    pkgs.qemu_full
  ];
}
