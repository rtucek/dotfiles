import argparse
import os
import sqlite3
from datetime import datetime
from pathlib import Path

XDG_DATA_HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share"))
DB_PATH = XDG_DATA_HOME / "claude" / "spell-mistakes.db"

CATEGORIES = ("typo", "grammar", "phrasing", "punctuation")


def main():
    parser = argparse.ArgumentParser(
        description="Log one English-mistake-log entry to the mistakes SQLite DB."
    )
    parser.add_argument(
        "--ts",
        default=None,
        help="ISO 8601 timestamp (YYYY-MM-DDTHH:MM:SS), defaults to the current local time",
    )
    parser.add_argument("--category", required=True, choices=CATEGORIES)
    parser.add_argument("--quote", required=True)
    parser.add_argument("--correction", required=True)
    args = parser.parse_args()
    ts = args.ts or datetime.now().strftime("%Y-%m-%dT%H:%M:%S")

    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(DB_PATH)
    conn.execute("PRAGMA journal_mode=WAL")
    conn.execute("PRAGMA busy_timeout=5000")
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS mistakes (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          ts TEXT NOT NULL,
          category TEXT NOT NULL CHECK (category IN ('typo','grammar','phrasing','punctuation')),
          quote TEXT NOT NULL,
          correction TEXT NOT NULL
        )
        """
    )
    conn.execute(
        "INSERT INTO mistakes (ts, category, quote, correction) VALUES (?, ?, ?, ?)",
        (ts, args.category, args.quote, args.correction),
    )
    conn.commit()
    conn.close()


if __name__ == "__main__":
    main()
