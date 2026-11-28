import argparse
import os
import sqlite3
import sys
from collections import Counter, OrderedDict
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
    parser.add_argument(
        "--since", help="lower bound (YYYY-MM-DD or full ISO timestamp)"
    )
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

    print("# English Mistake Log\n")

    if not rows:
        print("_No entries found for the given range._")
        return

    counts = Counter(category for _, category, _, _ in rows)
    summary = " · ".join(f"{counts[c]} {c}" for c in LABELS if c in counts)
    entry_word = "entry" if len(rows) == 1 else "entries"
    print(f"_{len(rows)} {entry_word} — {summary}_\n")

    by_date = OrderedDict()
    for ts, category, quote, correction in rows:
        date, _, time = ts.partition("T")
        by_date.setdefault(date, []).append((time, category, quote, correction))

    for date in reversed(by_date):
        print(f"## {date}\n")
        for time, category, quote, correction in by_date[date]:
            label = LABELS.get(category, category)
            print(f"### {time[:5]} — {label}\n")
            print(f"> {quote}\n")
            print(f"**Fix:** {correction}\n")


if __name__ == "__main__":
    main()
