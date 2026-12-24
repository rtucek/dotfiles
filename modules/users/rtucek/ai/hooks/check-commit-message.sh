#!/usr/bin/env bash
set -euo pipefail

input=$(cat)
cmd=$(jq -r '.tool_input.command // empty' <<<"$input")
cwd=$(jq -r '.cwd // empty' <<<"$input")

grep -qE '(^|[^[:alnum:]_-])git([[:space:]]+-[^[:space:]]+([[:space:]]+[^-[:space:]][^[:space:]]*)?)*[[:space:]]+commit([[:space:]]|$)' <<<"$cmd" || exit 0

# The commit may have failed or been a no-op. Only look at HEAD when it was committed within the
# last minute. An older commit then doesn't get blamed.
committed=$(git -C "${cwd:-.}" log -1 --format=%ct 2>/dev/null) || exit 0
(( $(date +%s) - committed <= 60 )) || exit 0

msg=$(git -C "${cwd:-.}" log -1 --format=%B)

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
