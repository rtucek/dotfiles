{
  config,
  lib,
  pkgs,
  inputs,
  ...
}:
let
  cfg = config.rtucek.boot.secureboot;
in
{
  imports = [
    inputs.lanzaboote.nixosModules.lanzaboote
  ];

  options.rtucek.boot.secureboot = {
    enable = lib.options.mkEnableOption "Secure Boot via Lanzaboote";
  };

  config = lib.mkIf cfg.enable {
    environment.systemPackages = [
      pkgs.sbctl
    ];

    # Lanzaboote will replace systemd-boot, hence systemd-boot has to be forcefully disabled.
    # As such, it will override what we configure as a sensible default in `system/core/boot.nix`.
    boot.loader.systemd-boot.enable = lib.mkForce false;

    boot.lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
    };

    # Secure Boot signing keys. Not under /home, available from early boot.
    rtucek.audit.rule.sbctl_keys = {
      triggerUnit = "-.mount";
      dirs = [ "${config.boot.lanzaboote.pkiBundle}/keys" ];
    };
  };
}
