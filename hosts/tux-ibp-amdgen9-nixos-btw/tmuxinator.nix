{ config, lib, ... }:
let
  nvim = "${config.home-manager.users.rtucek.programs.nixvim.build.package}/bin/nvim";

  projects = [
    (lib.nameValuePair "notes" "~/projects/notes")
  ];
in
{
  rtucek.tmuxinator.projects = lib.listToAttrs (
    map (
      p:
      lib.nameValuePair p.name {
        name = p.name;
        root = p.value;
        startup_window = "git";
        windows = [
          { editor = nvim; }
          { git = [ "" ]; }
        ];
      }
    ) projects
  );
}
