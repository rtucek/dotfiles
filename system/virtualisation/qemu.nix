{
  config,
  lib,
  pkgs,
  ...
}:
{
  environment = lib.mkIf config.rtucek.virtualisation.qemu.enable {
    systemPackages = with pkgs; [
      qemu_full
      virt-viewer
    ];

    # Expose stable paths for OVMF files
    etc = {
      "ovmf/OVMF_CODE.fd".source = "${pkgs.OVMF.fd}/FV/OVMF_CODE.fd";
      "ovmf/OVMF_VARS.fd".source = "${pkgs.OVMF.fd}/FV/OVMF_VARS.fd";
    };
  };
}
