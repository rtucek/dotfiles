{ pkgs, ... }:
{
  home.packages = [
    # Standard UNIX tools
    pkgs.coreutils-full
    pkgs.lsb-release

    # System management (local & remote)
    pkgs.efibootmgr
    pkgs.util-linux
    pkgs.openssh
    pkgs.sshpass

    # System monitoring
    pkgs.btop
    pkgs.htop
    pkgs.inxi
    pkgs.lshw
    pkgs.pciutils
    pkgs.pstree

    # Shells
    pkgs.bash
    pkgs.fish
  ];
}
