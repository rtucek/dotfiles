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
