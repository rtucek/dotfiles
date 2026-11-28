import argparse
import os
import sqlite3
import sys
from pathlib import Path

XDG_DATA_HOME = Path(os.environ.get("XDG_DATA_HOME", Path.home() / ".local" / "share"))
DB_PATH = XDG_DATA_HOME / "claude" / "spell-mistakes.db"

LABELS = {
    "typo": "Typo mistake",
    "grammar": "Grammar mistake",
    "phrasing": "Phrasing issue",
    "punctuation": "Punctuation mistake",
}


def normalize_since(value):
    return value if "T" in value else f"{value}T00:00:00"


def normalize_to(value):
    return value if "T" in value else f"{value}T23:59:59"


def main():
    parser = argparse.ArgumentParser(
        description="Render the Claude English-mistake log as markdown."
    )
    parser.add_argument("--since", help="lower bound (YYYY-MM-DD or full ISO timestamp)")
    parser.add_argument("--to", help="upper bound (YYYY-MM-DD or full ISO timestamp)")
    args = parser.parse_args()

    query = "SELECT ts, category, quote, correction FROM mistakes"
    clauses = []
    params = []
    if args.since:
        clauses.append("ts >= ?")
        params.append(normalize_since(args.since))
    if args.to:
        clauses.append("ts <= ?")
        params.append(normalize_to(args.to))
    if clauses:
        query += " WHERE " + " AND ".join(clauses)
    query += " ORDER BY ts"

    if not DB_PATH.exists():
        print(f"No mistakes log found at {DB_PATH}.", file=sys.stderr)
        return

    try:
        conn = sqlite3.connect(DB_PATH)
        rows = conn.execute(query, params).fetchall()
        conn.close()
    except sqlite3.OperationalError as e:
        print(f"Could not read {DB_PATH}: {e}", file=sys.stderr)
        return

    for ts, category, quote, correction in rows:
        label = LABELS.get(category, category)
        print("---\n")
        print(ts)
        print("You wrote:\n")
        print(f"> {quote}\n")
        print(f"{label}: {correction}\n")
    if rows:
        print("---")


if __name__ == "__main__":
    main()
