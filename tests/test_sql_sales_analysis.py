#!/usr/bin/env python3
"""Automated tests for the SQL Sales Analysis project.

Run from the project root with either:
    python3 -m unittest discover -s tests -v
    python3 tests/test_sql_sales_analysis.py

The expected values below were taken from the actual output of
run_analysis.py against the fictional seed data. If the seed data
changes on purpose, update these values from the new real output.
"""

from __future__ import annotations

import sqlite3
import sys
import unittest
from pathlib import Path

PROJECT_ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(PROJECT_ROOT))

from run_analysis import load_database, parse_queries, run_queries  # noqa: E402


class SqlSalesAnalysisTest(unittest.TestCase):
    """Check the schema, seed data and all ten analysis queries."""

    @classmethod
    def setUpClass(cls) -> None:
        cls.connection = load_database()
        cls.results = {
            number: (title, columns, rows)
            for number, title, columns, rows in run_queries(cls.connection)
        }

    @classmethod
    def tearDownClass(cls) -> None:
        cls.connection.close()

    def scalar(self, sql: str):
        return self.connection.execute(sql).fetchone()[0]

    # -- Schema and seed data -------------------------------------------

    def test_table_row_counts(self) -> None:
        self.assertEqual(self.scalar("SELECT COUNT(*) FROM customers"), 24)
        self.assertEqual(self.scalar("SELECT COUNT(*) FROM products"), 12)
        self.assertEqual(self.scalar("SELECT COUNT(*) FROM orders"), 75)
        self.assertEqual(self.scalar("SELECT COUNT(*) FROM order_items"), 120)

    def test_completed_and_cancelled_orders(self) -> None:
        self.assertEqual(
            self.scalar(
                "SELECT COUNT(*) FROM orders WHERE status = 'completed'"
            ),
            72,
        )
        self.assertEqual(
            self.scalar(
                "SELECT COUNT(*) FROM orders WHERE status = 'cancelled'"
            ),
            3,
        )

    def test_foreign_key_integrity(self) -> None:
        violations = self.connection.execute(
            "PRAGMA foreign_key_check;"
        ).fetchall()
        self.assertEqual(violations, [])

    def test_check_constraints_reject_bad_data(self) -> None:
        with self.assertRaises(sqlite3.IntegrityError):
            self.connection.execute(
                "INSERT INTO order_items VALUES (1001, 1, 0, 6499, 3600);"
            )
        self.connection.rollback()

    # -- Query coverage --------------------------------------------------

    def test_ten_queries_are_present(self) -> None:
        queries = parse_queries(
            (PROJECT_ROOT / "sql" / "03_queries.sql").read_text(
                encoding="utf-8"
            )
        )
        self.assertEqual([number for number, _, _ in queries],
                         list(range(1, 11)))

    def test_queries_demonstrate_required_techniques(self) -> None:
        sql = (PROJECT_ROOT / "sql" / "03_queries.sql").read_text(
            encoding="utf-8"
        ).upper()
        for technique in (
            "JOIN",
            "LEFT JOIN",
            "GROUP BY",
            "HAVING",
            "WITH ",          # CTE
            "CASE",
            "OVER (",         # window functions
            "LAG(",
            "RANK()",
            "ROW_NUMBER()",
            "PARTITION BY",
            "(SELECT AVG",    # scalar subquery
        ):
            self.assertIn(technique, sql)

    # -- Query results (actual values from the fictional seed data) -----

    def test_query_01_headline_kpis(self) -> None:
        _, _, rows = self.results[1]
        self.assertEqual(len(rows), 1)
        orders, customers, units, revenue, profit, margin, aov = rows[0]
        self.assertEqual(orders, 72)
        self.assertEqual(customers, 21)
        self.assertEqual(units, 301)
        self.assertEqual(revenue, 2_139_922)
        self.assertEqual(profit, 898_122)
        self.assertAlmostEqual(margin, 42.0, places=1)
        self.assertEqual(aov, 29_721)

    def test_query_02_region_revenue_sums_to_total(self) -> None:
        _, _, rows = self.results[2]
        self.assertEqual(len(rows), 5)
        self.assertEqual(rows[0][0], "Punjab")
        self.assertEqual(rows[0][2], 676_814)
        self.assertEqual(sum(row[2] for row in rows), 2_139_922)
        self.assertEqual(sum(row[1] for row in rows), 72)

    def test_query_03_category_share(self) -> None:
        _, _, rows = self.results[3]
        self.assertEqual([row[0] for row in rows],
                         ["Electronics", "Office", "Lifestyle"])
        self.assertEqual(rows[0][2], 1_235_370)
        self.assertAlmostEqual(rows[0][4], 57.7, places=1)
        # Shares total 100% apart from rounding to one decimal place.
        self.assertAlmostEqual(sum(row[4] for row in rows), 100.0, delta=0.2)
        self.assertEqual(sum(row[2] for row in rows), 2_139_922)

    def test_query_04_monthly_trend(self) -> None:
        _, _, rows = self.results[4]
        self.assertEqual(len(rows), 12)
        self.assertEqual(rows[0][0], "2026-01")
        self.assertIsNone(rows[0][3])   # no previous month for January
        self.assertIsNone(rows[0][4])
        self.assertEqual(sum(row[2] for row in rows), 2_139_922)
        # October 2026 is the strongest month in the fictional data.
        best_month = max(rows, key=lambda row: row[2])
        self.assertEqual(best_month[0], "2026-10")
        self.assertEqual(best_month[2], 389_150)

    def test_query_05_top_products(self) -> None:
        _, _, rows = self.results[5]
        self.assertEqual(len(rows), 5)
        self.assertEqual([row[0] for row in rows], [1, 2, 3, 4, 5])
        self.assertEqual(rows[0][1], "Smart Watch")
        self.assertEqual(rows[0][4], 659_956)
        revenues = [row[4] for row in rows]
        self.assertEqual(revenues, sorted(revenues, reverse=True))

    def test_query_06_channel_margin_labels(self) -> None:
        _, _, rows = self.results[6]
        self.assertEqual(len(rows), 4)
        self.assertEqual(rows[0][0], "Corporate")
        self.assertEqual(rows[0][2], 997_996)
        self.assertEqual(sum(row[2] for row in rows), 2_139_922)
        for row in rows:
            self.assertIn(
                row[4],
                ("Strong margin", "Healthy margin", "Watch margin"),
            )

    def test_query_07_top_repeat_customers(self) -> None:
        _, _, rows = self.results[7]
        self.assertEqual(len(rows), 10)
        self.assertEqual(rows[0][0], "Danish Iqbal")
        self.assertEqual(rows[0][4], 369_654)
        self.assertEqual(rows[0][5], "Gold")
        # HAVING clause: every listed customer ordered at least twice.
        self.assertTrue(all(row[3] >= 2 for row in rows))

    def test_query_08_customers_who_never_ordered(self) -> None:
        _, _, rows = self.results[8]
        self.assertEqual([row[0] for row in rows], [22, 23, 24])
        self.assertEqual(
            [row[1] for row in rows],
            ["Noor Fatima", "Saad Ullah", "Mehwish Rani"],
        )

    def test_query_09_above_average_products(self) -> None:
        _, _, rows = self.results[9]
        self.assertEqual(
            [row[0] for row in rows],
            ["Smart Watch", "Ergonomic Office Chair", "Wireless Earbuds"],
        )
        for row in rows:
            self.assertGreater(row[2], row[3])

    def test_query_10_best_product_per_category(self) -> None:
        _, _, rows = self.results[10]
        self.assertEqual(len(rows), 3)
        best = {row[0]: row[1] for row in rows}
        self.assertEqual(best["Electronics"], "Smart Watch")
        self.assertEqual(best["Office"], "Ergonomic Office Chair")
        self.assertEqual(best["Lifestyle"], "Travel Backpack")

    def test_cancelled_orders_are_excluded_from_revenue(self) -> None:
        # Revenue including cancelled orders would be higher; the KPI
        # query must report the completed-only figure.
        all_revenue = self.scalar(
            "SELECT SUM(quantity * unit_price_pkr) FROM order_items;"
        )
        self.assertGreater(all_revenue, 2_139_922)
        _, _, rows = self.results[1]
        self.assertEqual(rows[0][3], 2_139_922)


if __name__ == "__main__":
    unittest.main(verbosity=2)
