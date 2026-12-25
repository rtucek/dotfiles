{
  config,
  lib,
  pkgs,
  ...
}:
{
  environment = lib.mkIf config.rtucek.virtualisation.qemu.enable {
    systemPackages = [
      pkgs.qemu_full
    ];

    # Expose stable paths for OVMF files
    etc = {
      "ovmf/OVMF_CODE.fd".source = "${pkgs.OVMF.fd}/FV/OVMF_CODE.fd";
      "ovmf/OVMF_VARS.fd".source = "${pkgs.OVMF.fd}/FV/OVMF_VARS.fd";
    };
  };
}
