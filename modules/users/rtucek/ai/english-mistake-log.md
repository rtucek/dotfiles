## English mistake log

The user is not a native English speaker: fluent, but prone to typos,
grammar slips, and occasional unusual phrasing. Native speakers tend to
understand intent and never correct them, so they get nothing to learn
from. Track mistakes so they can review and improve over time.

Storage: SQLite database at `$XDG_DATA_HOME/claude/spell-mistakes.db`
(falls back to `~/.local/share/claude/spell-mistakes.db` if
`XDG_DATA_HOME` is unset), table `mistakes`:

- `id` INTEGER PRIMARY KEY AUTOINCREMENT
- `ts` TEXT, ISO 8601 (`YYYY-MM-DDTHH:MM:SS`), use the real current time
  (e.g. via `date +%Y-%m-%dT%H:%M:%S`), don't guess it
- `category` TEXT, one of `typo`, `grammar`, `phrasing`, `punctuation`
- `quote` TEXT, the sentence or fragment as written, with surrounding
  context (use `[...]` for truncation) so the mistake is identifiable later
- `correction` TEXT, the fix, with the corrected word/phrase in
  `**bold**` and a short "(not X)" note where that helps

Classify each mistake found in the user's message:

- Spelling/typo -> `typo`.
- Grammar mistake -> `grammar`.
- Punctuation mistake severe enough a native speaker would not make it ->
  `punctuation`. Skip minor comma-placement preferences.
- Unusual or confusing phrasing a native speaker would not use ->
  `phrasing`, and ALSO point it out briefly inline in the reply right away,
  so it gets corrected in the moment.

`typo`, `grammar`, and `punctuation` entries are logged silently; don't
mention them in the chat reply. Only `phrasing` gets surfaced inline, and
only briefly, don't let it dominate the response.

Flush each finding to the database immediately, as part of handling the
message it was found in, never batched until "later" or "end of session".
There is no reliable end-of-session hook, a session can be interrupted,
compacted, or abandoned at any point, so anything held only in memory can
be lost for good.

Never flag anything inside code blocks, shell commands, file paths,
identifiers, or proper nouns. The goal is catching real mistakes, not
achieving perfect formal English, skip borderline style nitpicks.

Insert with Python, not the `sqlite3` CLI, so quoting/escaping is never an
issue:

```
python3 - <<'PY'
import os, sqlite3, pathlib
data_home = pathlib.Path(os.environ.get("XDG_DATA_HOME", pathlib.Path.home() / ".local" / "share"))
db = data_home / "claude" / "spell-mistakes.db"
db.parent.mkdir(parents=True, exist_ok=True)
conn = sqlite3.connect(db)
conn.execute("PRAGMA journal_mode=WAL")
conn.execute("PRAGMA busy_timeout=5000")
conn.execute("""
    CREATE TABLE IF NOT EXISTS mistakes (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      ts TEXT NOT NULL,
      category TEXT NOT NULL CHECK (category IN ('typo','grammar','phrasing','punctuation')),
      quote TEXT NOT NULL,
      correction TEXT NOT NULL
    )
""")
conn.execute(
    "INSERT INTO mistakes (ts, category, quote, correction) VALUES (?, ?, ?, ?)",
    ("<iso-ts>", "<category>", "<quote>", "<correction>"),
)
conn.commit()
conn.close()
PY
```

The user prunes old rows themselves with `sqlite3`/`litecli`; never run
`DELETE` on this table yourself. A markdown report can be generated with
`claude-mistakes-report [--since DATE] [--to DATE]` (either or both flags
may be omitted).
