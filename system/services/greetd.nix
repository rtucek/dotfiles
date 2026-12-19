{ lib, pkgs, ... }:
let
  # programs.hyprland.withUWSM still ships the plain hyprland.desktop next to hyprland-uwsm.desktop.
  #
  # The plain session never reaches graphical-session.target (HM's systemd integration is off in
  # favor of UWSM). It would come up without waybar, hypridle, etc.
  #
  # ReGreet takes the first session file of a given name along XDG_DATA_DIRS and skips it if
  # Hidden=true. Shadowing it with a hidden copy removes it from the session list.
  hiddenSessions = pkgs.writeTextDir "share/wayland-sessions/hyprland.desktop" ''
    [Desktop Entry]
    Type=Application
    Name=Hyprland
    Hidden=true
  '';
in
{
  environment.systemPackages = [
    pkgs.hyprland
    pkgs.regreet
  ];

  services.greetd =
    let
      session = {
        command = "${lib.getBin pkgs.hyprland}/bin/start-hyprland -- -c /etc/greetd/hyprland.lua";
        user = "greeter";
      };
    in
    {
      enable = true;
      restart = false;

      settings = {
        terminal.vt = 1;
        default_session = session;
      };
    };

  environment.etc = {
    "greetd/hyprland.lua" = {
      mode = "0644";
      text = ''
        hl.on("hyprland.start", function()
          hl.exec_cmd("XDG_DATA_DIRS=${hiddenSessions}/share:$XDG_DATA_DIRS ${lib.getExe pkgs.regreet};${lib.getBin pkgs.hyprland}/bin/hyprctl dispatch 'hl.dsp.exit()'")
        end)
        hl.config({
          misc = {
            disable_hyprland_logo = true,
            disable_splash_rendering = true,
            disable_hyprland_guiutils_check = true,
          },
        })
      '';
    };
  };

  services.displayManager.regreet = {
    enable = true;
    settings = {
      commands = {
        reboot = [
          "systemctl"
          "reboot"
        ];
        poweroff = [
          "systemctl"
          "poweroff"
        ];
      };
    };
  };
}
