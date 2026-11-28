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
          writing-style = ''
            ## Writing style

            Applies everywhere: chat replies, code comments, docs, commit messages, PR
            descriptions, any prose.

            - No em dashes (—). Use a period, comma, colon, or "and"/"but" instead.
            - Minimize semicolons in prose; prefer two sentences.
            - Don't use rule-of-three lists ("fast, reliable, and scalable") or
              negative-parallelism ("not just X, but Y" / "X rather than Y") as a default
              sentence shape.
            - Avoid inflated AI-vocabulary words: delve, boast(s), testament, underscore,
              pivotal, crucial, intricate/intricacies, leverage, foster(ing), showcase,
              highlight (as a verb meaning "show"), meticulous, vibrant, tapestry,
              landscape (metaphorical), robust, seamless, holistic, multifaceted.
            - Avoid puffery/editorializing phrases: "stands/serves as a testament to",
              "plays a crucial/pivotal role", "underscores the importance of", "marks a
              significant shift", "in today's fast-paced world", "it's important to note
              that".
            - Avoid weak copulas used for false emphasis: "boasts/features/offers X"
              instead of "has X"; "serves as/functions as X" instead of "is X".
            - Skip throat-clearing openers and closers: "Let's dive in", "In conclusion",
              summarizing what you just did when the diff/output already shows it.
            - Don't over-structure short answers with headers/bold/bullets; plain
              sentences are fine for simple replies.
            - Write like a direct, informal colleague, not marketing copy or an
              encyclopedia article.
          '';
        };
      };
    };
  };
}
