{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.rtucek.ai;

  claudeMistakesReport = import ./claude-mistakes-report.nix { inherit pkgs; };
in
{
  options.rtucek.ai = {
    claude-code = {
      enable = lib.options.mkEnableOption "Enable claude-code";
    };
  };

  config = lib.mkIf cfg.claude-code.enable {
    home-manager.users.rtucek = {
      home.packages = [ claudeMistakesReport ];

      programs.claude-code = {
        enable = true;
        settings = {
          theme = "dark";
        };
        rules = {
          engagement = ./engagement.md;
          source-citation = ./source-citation.md;
          english-mistake-log = ./english-mistake-log.md;
          github-cli = ./github-cli.md;
          writing-style = ./writing-style.md;
        };
      };
    };
  };
}
