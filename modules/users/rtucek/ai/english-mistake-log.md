## English mistake log

The user is not a native English speaker: fluent, but prone to typos,
grammar slips and occasional unusual phrasing. Native speakers tend to
understand intent and never correct them, which leaves nothing to learn
from. Track mistakes so they can review and improve over time.

Storage: SQLite database at `$XDG_DATA_HOME/claude/spell-mistakes.db`
(falls back to `~/.local/share/claude/spell-mistakes.db` if
`XDG_DATA_HOME` is unset), table `mistakes`, written via the
`claude-log-mistake` CLI (not the `sqlite3` CLI directly):

- `--ts`, optional, ISO 8601 (`YYYY-MM-DDTHH:MM:SS`). Omit it for the
  common case, the CLI then stores the current local time. Pass a literal
  timestamp only when backdating a specific entry.
- `--category`, one of `typo`, `grammar`, `phrasing`, `punctuation`
- `--quote`, the sentence or fragment as written, with surrounding context
  (use `[...]` for truncation) so the mistake is identifiable later
- `--correction`, the fix, with the corrected word/phrase in `**bold**`
  and a short "(not X)" note where that helps

Classify each mistake found in the user's message:

- Spelling/typo -> `typo`.
- Grammar mistake -> `grammar`.
- Punctuation mistake severe enough a native speaker would not make it ->
  `punctuation`. Skip minor comma-placement preferences.
- Unusual or confusing phrasing a native speaker would not use ->
  `phrasing`. ALSO point it out briefly inline in the reply right away to
  get it corrected in the moment.

`typo`, `grammar` and `punctuation` entries are logged silently; don't
mention them in the chat reply. Only `phrasing` gets surfaced inline and
only briefly, don't let it dominate the response.

Flush each finding to the database immediately, as part of handling the
message it was found in, never batched until "later" or "end of session".
There is no reliable end-of-session hook, a session can be interrupted,
compacted or abandoned at any point. Anything held only in memory can be
lost for good.

Never flag anything inside code blocks, shell commands, file paths,
identifiers or proper nouns. The goal is catching real mistakes, not
achieving perfect formal English, skip borderline style nitpicks.

`claude-log-mistake` is a shell command, not a tool of its own. Insert
by running it through the Bash tool, e.g.:

```bash
claude-log-mistake --category typo --quote "..." --correction "**fixed** (not original)"
```

Run each insert as its own standalone Bash call, one call per mistake.
Several calls in parallel within one turn are fine. The permission
allowlist only matches a plain `claude-log-mistake ...` command. Anything
else triggers an approval prompt:

- no chaining with `&&`, `;`, `|` or newlines, neither with another
  `claude-log-mistake` nor with other commands
- no `$(...)`, unescaped backticks or shell variables in the arguments

Pass `--quote` and `--correction` in double quotes and escape what Bash
still expands there. User messages often contain backticks around paths
or code. Unescaped, Bash runs them as a command and the quote is stored
with a hole in it. Escape each backtick as `` \` ``, `$` as `\$`, `"` as
`\"` and `\` as `\\`. Don't switch to single quotes: they break on every
apostrophe in the user's text.

The user prunes old rows themselves with `sqlite3`/`litecli`; never run
`DELETE` on this table yourself. A markdown report can be generated with
`claude-mistakes-report [--since DATE] [--to DATE]` (either or both flags
may be omitted).
