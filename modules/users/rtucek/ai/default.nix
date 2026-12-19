{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.rtucek.ai;

  claudeMistakesReport = import ./bin/claude-mistakes-report.nix { inherit pkgs; };
  claudeLogMistake = import ./bin/claude-log-mistake.nix { inherit pkgs; };
in
{
  options.rtucek.ai = {
    claude-code = {
      enable = lib.options.mkEnableOption "Enable claude-code";
    };
  };

  config = lib.mkIf cfg.claude-code.enable {
    home-manager.users.rtucek = {
      home.packages = [
        claudeMistakesReport
        claudeLogMistake
      ];

      programs.claude-code = {
        enable = true;
        settings = {
          theme = "dark";

          permissions = {
            allow = [
              # Let english-mistake-log.md invoke claude-log-mistake with varying args without
              # re-prompting each time.
              "Bash(claude-log-mistake:*)"
            ];
          };

          attribution = false;

          hooks = {
            UserPromptSubmit = [
              {
                hooks = [
                  {
                    # Fires on every user turn and some Claude-initiated ones (such as after
                    # compaction, which should be no-op there).
                    #
                    # Reinforces english-mistake-log.md with a fresh per-turn nudge. That rule has
                    # no natural trigger in Claude's own response-composition the way citation
                    # and/or engagement rules do. It was found to be the rule most often silently
                    # skipped in long sessions.
                    #
                    # `matcher` is not applicable to UserPromptSubmit (no tool to match against) and
                    # is omitted.
                    type = "command";
                    command = "$HOME/.claude/hooks/remind-mistake-log";
                  }
                ];
              }
            ];

            PostToolUse = [
              {
                matcher = "Write|Edit";
                hooks = [
                  {
                    # Mechanical check (not just a nudge)
                    #
                    # Unlike the mistake-log reminder above, writing-style.md violations land in
                    # text Claude produces. That makes them checkable by script. Scoped to *.md
                    # only for now.
                    #
                    # Warns via additionalContext rather than blocking: a hard gate would yield
                    # false positives on legitimate quoted/historical prose (e.g. a KB article
                    # discussing typography or verbatim third-party text).
                    type = "command";
                    command = "$HOME/.claude/hooks/check-writing-style";
                  }
                ];
              }
              {
                matcher = "Bash";
                hooks = [
                  {
                    # Mechanical check of code-formatting.md's commit message rules plus the
                    # writing-style.md clauses Claude slipped on most. Commit messages tend to be
                    # written inline in a single Bash call and never get re-read before the commit.
                    #
                    # Inspects the resulting commit instead of parsing the command. That covers
                    # `-m`, `-F` and heredocs alike. Warn-only, like the check above.
                    type = "command";
                    command = "$HOME/.claude/hooks/check-commit-message";
                  }
                ];
              }
            ];
          };
        };

        # Scripts live in ./hooks for review and shellcheck. The module installs each one as an
        # executable ~/.claude/hooks/<name>.
        hooks = {
          remind-mistake-log = ./hooks/remind-mistake-log.sh;
          check-writing-style = ./hooks/check-writing-style.sh;
          check-commit-message = ./hooks/check-commit-message.sh;
        };

        rules = {
          code-formatting = ./code-formatting.md;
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
