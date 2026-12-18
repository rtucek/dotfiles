{
  lib,
  config,
  pkgs,
  ...
}:
let
  cfg = config.rtucek.ai;

  claudeMistakesReport = import ./claude-mistakes-report.nix { inherit pkgs; };
  claudeLogMistake = import ./claude-log-mistake.nix { inherit pkgs; };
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
                    command = "echo 'Hook reminder: before replying, check the message you just received for typos/grammar mistakes and log them per english-mistake-log.md - do not skip this because the message is technical or task-focused.'";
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

        hooks = {
          check-writing-style = ''
            #!/usr/bin/env bash
            set -euo pipefail

            input=$(cat)
            file_path=$(jq -r '.tool_input.file_path // empty' <<<"$input")

            [[ "$file_path" == *.md ]] || exit 0
            [[ -f "$file_path" ]] || exit 0

            # Strip fenced code blocks (```...```), then look for non-ASCII
            # punctuation the writing-style rule bans: em dash, en dash, arrow,
            # bullet glyph, curly quotes. Inline `code spans` are not excluded
            # (would need heavier parsing) - false positives there are possible
            # and acceptable for a warn-only check.
            hits=$(awk '
              /^```/ { infence = !infence; next }
              !infence
            ' "$file_path" | grep -nP '[\x{2014}\x{2013}\x{2192}\x{2022}\x{201C}\x{201D}\x{2018}\x{2019}]' || true)

            [[ -n "$hits" ]] || exit 0

            context=$(printf 'writing-style.md check on %s found non-ASCII punctuation outside code fences (em/en dash, arrow, bullet or curly quote):\n%s\nIf this is not inside quoted/verbatim text, rewrite with plain keyboard punctuation.' "$file_path" "$hits")

            jq -n --arg ctx "$context" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $ctx}}'
          '';

          check-commit-message = ''
            #!/usr/bin/env bash
            set -euo pipefail

            input=$(cat)
            cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
            cwd=$(jq -r '.cwd // empty' <<<"$input")

            grep -qE '(^|[^[:alnum:]_-])git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+commit([[:space:]]|$)' <<<"$cmd" || exit 0

            # The commit may have failed or been a no-op. Only look at HEAD when it was committed
            # within the last minute, so an older commit doesn't get blamed.
            committed=$(git -C "''${cwd:-.}" log -1 --format=%ct 2>/dev/null) || exit 0
            (( $(date +%s) - committed <= 60 )) || exit 0

            msg=$(git -C "''${cwd:-.}" log -1 --format=%B)

            findings=$(awk '
              NR == 1 {
                if (length($0) > 50) printf "- subject is %d characters (max 50)\n", length($0)
                if ($0 ~ /\.$/) print "- subject ends with a period"
                next
              }
              NR == 2 && $0 != "" { print "- no blank line between subject and body" }
              /^[[:space:]]*```/ { infence = !infence; next }
              infence { next }
              # URLs (e.g. footnote targets) cannot be wrapped.
              length($0) > 72 && $0 !~ /https?:\/\// {
                printf "- body line %d is %d characters (max 72): %s\n", NR, length($0), $0
              }
              /, (so|since) / { printf "- line %d has an \"X, so/since Y\" clause: %s\n", NR, $0 }
              /, (and|or) / { printf "- line %d has a comma before and/or: %s\n", NR, $0 }
            ' <<<"$msg")

            [[ -n "$findings" ]] || exit 0

            context=$(printf 'Commit message check (code-formatting.md, writing-style.md) on HEAD:\n%s\nFix with git commit --amend unless the commit is already pushed or the flagged text is quoted/verbatim.' "$findings")

            jq -n --arg ctx "$context" '{hookSpecificOutput: {hookEventName: "PostToolUse", additionalContext: $ctx}}'
          '';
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
