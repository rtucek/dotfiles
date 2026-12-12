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

    # Secure Boot signing keys. Not under /home, available from early boot, so this merges
    # straight into `security.audit.rules` (see `system/core/security/audit.nix`) rather than
    # the home.mount-triggered `rtucek.audit.rule` module.
    security.audit.rules = lib.concatMap (v: [
      "-a always,exit -F arch=b64 -F dir=${v} -F perm=rwa -F key=sbctl_keys"
      "-a always,exit -F arch=b32 -F dir=${v} -F perm=rwa -F key=sbctl_keys"
    ]) [ "${config.boot.lanzaboote.pkiBundle}/keys" ];
  };
}
