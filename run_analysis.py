#!/usr/bin/env python3
"""Run the SQL Sales Analysis project end to end.

Builds a fresh SQLite database from sql/01_schema.sql and
sql/02_seed.sql, then runs every query in sql/03_queries.sql and
prints the results as plain-text tables.

Only the Python standard library is used (sqlite3), so there is
nothing to install. The data is fictional demonstration data and
all amounts are in Pakistani rupees (PKR).

Usage:
    python3 run_analysis.py
"""

from __future__ import annotations

import re
import sqlite3
import sys
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent
SCHEMA_FILE = PROJECT_ROOT / "sql" / "01_schema.sql"
SEED_FILE = PROJECT_ROOT / "sql" / "02_seed.sql"
QUERIES_FILE = PROJECT_ROOT / "sql" / "03_queries.sql"

QUERY_HEADER = re.compile(r"^--\s*Query\s+(\d+):\s*(.+?)\s*$", re.MULTILINE)


def load_database() -> sqlite3.Connection:
    """Create an in-memory database and load the schema and seed data."""
    connection = sqlite3.connect(":memory:")
    connection.execute("PRAGMA foreign_keys = ON;")
    connection.executescript(SCHEMA_FILE.read_text(encoding="utf-8"))
    connection.executescript(SEED_FILE.read_text(encoding="utf-8"))
    return connection


def parse_queries(sql_text: str) -> list[tuple[int, str, str]]:
    """Split 03_queries.sql into (number, title, sql) for each query."""
    headers = list(QUERY_HEADER.finditer(sql_text))
    queries: list[tuple[int, str, str]] = []
    for index, header in enumerate(headers):
        start = header.end()
        end = headers[index + 1].start() if index + 1 < len(headers) else len(sql_text)
        # Drop comment lines (the business question / techniques notes);
        # keep only the executable SQL statement.
        lines = [
            line
            for line in sql_text[start:end].splitlines()
            if not line.strip().startswith("--")
        ]
        statement = "\n".join(lines).strip()
        if statement:
            queries.append((int(header.group(1)), header.group(2), statement))
    return queries


def run_queries(
    connection: sqlite3.Connection,
) -> list[tuple[int, str, list[str], list[tuple]]]:
    """Run every query and return (number, title, columns, rows)."""
    results = []
    for number, title, statement in parse_queries(
        QUERIES_FILE.read_text(encoding="utf-8")
    ):
        cursor = connection.execute(statement)
        columns = [description[0] for description in cursor.description]
        results.append((number, title, columns, cursor.fetchall()))
    return results


def format_value(value: object) -> str:
    """Format one cell: thousands separators, one decimal for floats."""
    if value is None:
        return "-"
    if isinstance(value, float):
        if value.is_integer():
            return f"{int(value):,}"
        return f"{value:,.1f}"
    if isinstance(value, int):
        return f"{value:,}"
    return str(value)


def format_table(columns: list[str], rows: list[tuple]) -> str:
    """Render a simple aligned plain-text table."""
    formatted_rows = [[format_value(value) for value in row] for row in rows]
    widths = [
        max(len(columns[i]), *(len(row[i]) for row in formatted_rows))
        for i in range(len(columns))
    ]

    def render(cells: list[str]) -> str:
        return " | ".join(cell.ljust(widths[i]) for i, cell in enumerate(cells))

    lines = [render(columns), "-+-".join("-" * width for width in widths)]
    lines.extend(render(row) for row in formatted_rows)
    return "\n".join(lines)


def main() -> int:
    connection = load_database()
    try:
        results = run_queries(connection)
    finally:
        connection.close()

    print("SQL Sales Analysis - fictional demonstration data (PKR)")
    print("=" * 58)
    for number, title, columns, rows in results:
        print(f"\nQuery {number:02d}: {title}")
        print(format_table(columns, rows))
    print(f"\nAll {len(results)} queries ran successfully.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
