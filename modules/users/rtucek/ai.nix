{ lib, config, ... }:
let
  cfg = config.rtucek.ai;
in
{
  options.rtucek.ai = {
    claude-code = {
      enable = lib.options.mkEnableOption "Enable claude-code";
    };
  };

  config = lib.mkIf cfg.claude-code.enable {
    home-manager.users.rtucek = {
      programs.claude-code = {
        enable = true;
        settings = {
          theme = "dark";
        };
        rules = {
          github-cli = ''
            ## GitHub access

            - For anything on github.com (PRs, issues, files, diffs, workflow runs),
              prefer the `gh` CLI via Bash over `WebFetch` or `curl`. It's authenticated,
              avoids rate limits, and returns structured data instead of a
              scraped/summarized page.
            - Read-only operations (viewing/searching PRs, issues, source, diffs,
              comments, workflow runs) need no extra confirmation beyond normal tool
              permissions.
            - Mutating operations (creating, updating, closing, or deleting issues or
              PRs, posting comments, merging, pushing, editing labels, triggering
              workflows) always require explicit user approval first, even if a similar
              action was approved earlier in the session.
          '';
        };
      };
    };
  };
}
