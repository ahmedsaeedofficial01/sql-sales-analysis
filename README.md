# SQL Sales Analysis

[![Tests](https://github.com/ahmedsaeedofficial01/sql-sales-analysis/actions/workflows/tests.yml/badge.svg)](https://github.com/ahmedsaeedofficial01/sql-sales-analysis/actions/workflows/tests.yml)

A beginner, project-based SQL analysis of a fictional retail sales database: ten business questions answered with joins, aggregation, common table expressions (CTEs), window functions, `CASE` expressions and subqueries, runnable end to end with SQLite.

> **Fictional demonstration data:** Every customer, order and amount in this project was invented for learning. No real company, customer or private data is used, and the results must not be presented as real business performance. All amounts are in Pakistani rupees (PKR).

## Overview

This project is part of Ahmed Saeed's business-analytics portfolio. It uses the same business theme as his Excel dashboard project — five Pakistani regions, four sales channels, three product categories (Electronics, Office, Lifestyle) and twelve products — but the dataset itself is **separate and much smaller**: it was generated independently for this SQL project (75 fictional orders, 72 completed) and does **not** contain the same records as the Excel project's 1,316 fictional orders. Here the data is organised into a small relational database instead of a spreadsheet, so the analysis is done with SQL queries rather than formulas.

The database holds 24 fictional customers, 12 products, 75 orders (72 completed and 3 cancelled) and 120 order lines across the twelve months of 2026. Every revenue and profit query filters to completed orders only, so cancelled orders never inflate the results.

Headline results from the fictional demonstration data:

- Completed orders: **72** · Ordering customers: **21** · Units sold: **301**
- Total revenue: **PKR 2,139,922**
- Total profit: **PKR 898,122** (42.0% margin)
- Average order value: **PKR 29,721**
- Leading region: **Punjab** (PKR 676,814, 31.6% of revenue)
- Leading category: **Electronics** (57.7% of revenue)
- Best-selling product: **Smart Watch** (PKR 659,956, 30.8% of revenue)

## Problem it solves

A list of orders on its own does not answer business questions. This project shows how a structured database plus ten focused queries can answer: How much did we earn? Which regions, categories, products and channels drive performance? Is revenue growing month by month? Who are the most valuable repeat customers, and which registered customers have never bought anything?

## Features

- Ten documented business queries, each stating its question and the SQL techniques it demonstrates
- Relational schema with foreign keys, `CHECK` constraints and sale-time price/cost snapshots
- Completed-order filtering throughout, so cancelled orders never inflate revenue or profit
- Standard-library runner and 17 automated tests; no packages to install
- Fictional data clearly labelled, with headline results reproduced from the actual queries

## Database design

Four tables, linked by foreign keys:

![Entity-relationship diagram of the four tables](assets/er-diagram.png)

One customer can place many orders, and one order can contain many order lines; each order line references one product, so products appear across many orders through `order_items`. The composite primary key `(order_id, product_id)` prevents the same product appearing twice on one order.

```text
customers (customer_id, full_name, city, region, segment, joined_date)
    1 ───< orders (order_id, customer_id, order_date, channel, status)
               1 ───< order_items (order_id, product_id, quantity,
               │                    unit_price_pkr, unit_cost_pkr)
products (product_id, product_name, category,
          list_price_pkr, unit_cost_pkr) ───< order_items
```

Design choices worth noting:

- `order_items` is a separate table because one order can contain several products, and each product can appear in many orders.
- The price and cost on each order line are **snapshots from the time of sale**, so changing a catalogue price later would not rewrite historical revenue or profit.
- `CHECK` constraints keep the data sensible (for example, quantity must be greater than zero, and status can only be `completed` or `cancelled`).
- Revenue is `quantity * unit_price_pkr` and profit is `quantity * (unit_price_pkr - unit_cost_pkr)` throughout.

## The ten queries

Each query in [`sql/03_queries.sql`](sql/03_queries.sql) states its business question and the techniques it demonstrates.

| # | Business question | SQL techniques |
| --- | --- | --- |
| 01 | How did the business perform overall? | `JOIN`, aggregation, `COUNT(DISTINCT ...)` |
| 02 | Which regions drive revenue and profit? | Three-table `JOIN`, `GROUP BY` |
| 03 | How much does each category contribute? | CTE, `SUM(...) OVER ()` window function |
| 04 | Is revenue growing month by month? | CTE, `STRFTIME`, `LAG` window function |
| 05 | Which five products earn the most? | `GROUP BY`, `RANK()` window function, `LIMIT` |
| 06 | Which channels sell well, and how profitable is each? | `GROUP BY`, `CASE` margin label |
| 07 | Who are the most valuable repeat customers? | `GROUP BY`, `HAVING`, `CASE` spending tier |
| 08 | Which registered customers have never bought? | `LEFT JOIN` with `IS NULL` (anti-join) |
| 09 | Which products earn above the average? | CTE, scalar subquery with `AVG` |
| 10 | What is the leading product in each category? | CTE, `ROW_NUMBER()` with `PARTITION BY` |

## Technologies used

- SQL (SQLite dialect; the core queries transfer to PostgreSQL, MySQL and SQL Server with small changes, such as replacing `STRFTIME` with that database's date function)
- SQLite, through the `sqlite3` command-line tool or Python's built-in `sqlite3` module
- Python 3 standard library only for the runner script and tests — nothing to install

## How to run

Option 1 — Python (no installation needed beyond Python 3):

```bash
python3 run_analysis.py
```

This builds a fresh in-memory database from `sql/01_schema.sql` and `sql/02_seed.sql`, runs all ten queries from `sql/03_queries.sql`, and prints each result as a table.

Option 2 — the `sqlite3` command-line tool:

```bash
sqlite3 sales.db ".read sql/01_schema.sql" ".read sql/02_seed.sql"
sqlite3 sales.db < sql/03_queries.sql
```

You can also open `sales.db` in any SQLite browser and run the queries one at a time.

## Example run

Real output from `python3 run_analysis.py` against the fictional seed data in this repository:

```text
SQL Sales Analysis - fictional demonstration data (PKR)
==========================================================

Query 01: Headline KPIs
completed_orders | ordering_customers | units_sold | revenue_pkr | profit_pkr | profit_margin_pct | avg_order_value_pkr
-----------------+--------------------+------------+-------------+------------+-------------------+--------------------
72               | 21                 | 301        | 2,139,922   | 898,122    | 42                | 29,721

Query 02: Revenue and profit by region
region                      | orders | revenue_pkr | profit_pkr | profit_margin_pct
----------------------------+--------+-------------+------------+------------------
Punjab                      | 19     | 676,814     | 284,164    | 42
Sindh                       | 22     | 578,427     | 242,177    | 41.9
Khyber Pakhtunkhwa          | 10     | 376,745     | 160,045    | 42.5
Islamabad Capital Territory | 12     | 328,158     | 137,258    | 41.8
Balochistan                 | 9      | 179,778     | 74,478     | 41.4

Query 03: Category performance and revenue share
category    | units_sold | revenue_pkr | profit_pkr | revenue_share_pct
------------+------------+-------------+------------+------------------
Electronics | 130        | 1,235,370   | 511,070    | 57.7
Office      | 83         | 606,140     | 245,240    | 28.3
Lifestyle   | 88         | 298,412     | 141,812    | 13.9

Query 04: Monthly revenue trend with month-on-month growth
month   | orders | revenue_pkr | prev_month_revenue_pkr | growth_pct
--------+--------+-------------+------------------------+-----------
2026-01 | 5      | 104,277     | -                      | -
2026-02 | 5      | 211,980     | 104,277                | 103.3
2026-03 | 5      | 123,877     | 211,980                | -41.6
2026-04 | 6      | 216,786     | 123,877                | 75
2026-05 | 6      | 122,380     | 216,786                | -43.5
2026-06 | 6      | 186,772     | 122,380                | 52.6
2026-07 | 6      | 178,574     | 186,772                | -4.4
2026-08 | 6      | 69,686      | 178,574                | -61
2026-09 | 6      | 145,780     | 69,686                 | 109.2
2026-10 | 7      | 389,150     | 145,780                | 166.9
2026-11 | 7      | 208,485     | 389,150                | -46.4
2026-12 | 7      | 182,175     | 208,485                | -12.6

Query 05: Top five products by revenue
revenue_rank | product_name           | category    | units_sold | revenue_pkr | profit_pkr
-------------+------------------------+-------------+------------+-------------+-----------
1            | Smart Watch            | Electronics | 44         | 659,956     | 255,156
2            | Ergonomic Office Chair | Office      | 23         | 425,500     | 161,000
3            | Wireless Earbuds       | Electronics | 36         | 233,964     | 104,364
4            | Mechanical Keyboard    | Electronics | 19         | 170,981     | 74,081
5            | Monitor Light Bar      | Electronics | 31         | 170,469     | 77,469

Query 06: Sales channel performance with a margin label
channel      | orders | revenue_pkr | profit_margin_pct | margin_label
-------------+--------+-------------+-------------------+---------------
Corporate    | 21     | 997,996     | 41.1              | Healthy margin
Online Store | 27     | 614,602     | 43                | Strong margin
Marketplace  | 10     | 266,364     | 42                | Healthy margin
Retail Store | 14     | 260,960     | 42.9              | Strong margin

Query 07: Top repeat customers and spending tier
full_name    | city       | segment        | orders | lifetime_spend_pkr | spending_tier
-------------+------------+----------------+--------+--------------------+--------------
Danish Iqbal | Karachi    | Corporate      | 8      | 369,654            | Gold
Fahad Zaman  | Peshawar   | Corporate      | 5      | 274,761            | Gold
Amna Khalid  | Lahore     | Corporate      | 3      | 259,978            | Gold
Omar Farooq  | Islamabad  | Corporate      | 5      | 243,676            | Gold
Ali Hassan   | Multan     | Retail Partner | 4      | 200,169            | Gold
Ayesha Khan  | Lahore     | Individual     | 5      | 88,289             | Silver
Hamza Sheikh | Hyderabad  | Retail Partner | 2      | 81,798             | Silver
Usman Tariq  | Faisalabad | Corporate      | 2      | 75,487             | Silver
Hira Shahid  | Quetta     | Individual     | 3      | 74,991             | Bronze
Bilal Ahmed  | Karachi    | Individual     | 6      | 59,188             | Bronze

Query 08: Customers who have never completed an order
customer_id | full_name    | city       | region      | joined_date
------------+--------------+------------+-------------+------------
22          | Noor Fatima  | Rawalpindi | Punjab      | 2026-04-08
23          | Saad Ullah   | Quetta     | Balochistan | 2026-05-15
24          | Mehwish Rani | Hyderabad  | Sindh       | 2026-06-22

Query 09: Products earning above the average product revenue
product_name           | category    | revenue_pkr | avg_product_revenue_pkr
-----------------------+-------------+-------------+------------------------
Smart Watch            | Electronics | 659,956     | 178,327
Ergonomic Office Chair | Office      | 425,500     | 178,327
Wireless Earbuds       | Electronics | 233,964     | 178,327

Query 10: Best-selling product in each category
category    | best_product           | units_sold | revenue_pkr
------------+------------------------+------------+------------
Electronics | Smart Watch            | 44         | 659,956
Office      | Ergonomic Office Chair | 23         | 425,500
Lifestyle   | Travel Backpack        | 23         | 137,977

All 10 queries ran successfully.
```

## Insights from the fictional data

These observations describe the invented demonstration dataset only:

- **Revenue is concentrated.** Electronics provides 57.7% of revenue, the Smart Watch alone provides 30.8%, and the top five products together provide 77.6%. Only three of the twelve products earn above the average product revenue (Query 09). In a real business that concentration would be both a strength to protect and a risk to manage.
- **Punjab leads on value, Sindh on volume.** Punjab earns the most revenue (PKR 676,814 from 19 orders, about PKR 35,622 per order), while Sindh places more orders (22) at a lower average value (about PKR 26,292).
- **The Corporate channel is the revenue engine.** It produces PKR 997,996 (46.6% of revenue) from 21 orders, while the Online Store takes the most orders (27) at a much lower average value. The Online Store and Retail Store have the strongest margins in this dataset (43.0% and 42.9%).
- **Three of the 24 registered customers have never completed an order** (Query 08) — in a real business they would be the first list for a follow-up campaign.
- **Monthly growth percentages swing sharply** (Query 04) because each month contains only five to seven orders. With such a small sample, a single large corporate order changes the picture, so the trend should be read cautiously rather than as steady growth. October 2026 is the strongest month in the data (PKR 389,150).
- **Margins are similar everywhere** (41.4%–42.5% by region) because prices and costs are fixed snapshots in this dataset; real data would usually vary more.

## Tests

Seventeen automated tests check the table row counts, foreign-key integrity, constraint behaviour, that all ten queries exist and use the required techniques, and the exact key outputs (headline KPIs, leading region/category/product, customers who never ordered, and that cancelled orders are excluded from revenue). Region, category, channel and monthly revenues are also cross-checked to sum back to the headline total.

```bash
python3 -m unittest discover -s tests -v
```

The same tests, plus a full end-to-end run of `run_analysis.py`, also run automatically in GitHub Actions on every push (`.github/workflows/tests.yml`).

Real test output:

```text
Ran 17 tests in 0.007s

OK
```

## Project structure

```text
sql-sales-analysis/
├── README.md
├── LICENSE
├── .gitignore
├── assets/
│   └── er-diagram.png                  # Entity-relationship diagram
├── run_analysis.py                     # Builds the database and runs all queries
├── .github/workflows/tests.yml         # GitHub Actions: run + tests on push
├── sql/
│   ├── 01_schema.sql                   # Table definitions and constraints
│   ├── 02_seed.sql                     # Fictional demonstration data
│   └── 03_queries.sql                  # Ten business questions, answered
└── tests/
    └── test_sql_sales_analysis.py      # 17 automated tests
```

## What I learned and limitations

This is a beginner, project-based SQL exercise, built to practise relational modelling and querying on a realistic business dataset. It demonstrates joins, grouping and aggregation, CTEs, window functions (`LAG`, `RANK`, `ROW_NUMBER`, running totals of shares), `CASE` labels and subqueries. It does not yet cover database administration, indexing strategy beyond basic foreign-key indexes, transactions, or connecting SQL to a live application — those are next steps.

Limitations to keep in mind:

- The dataset is small (72 completed orders) and entirely fictional, so the insights illustrate method, not market reality.
- Prices and costs do not change over time, and there are no discounts, returns or taxes.
- Dates are stored as ISO text (`YYYY-MM-DD`), which is the usual SQLite approach; other databases offer native date types.

## Future improvements

Realistic next learning steps, not yet implemented:

- Practise indexing and `EXPLAIN QUERY PLAN` on a larger fictional dataset
- Add transactions and safe update/delete exercises with rollback
- Port the queries to PostgreSQL to learn dialect differences beyond `STRFTIME`
- Connect the database to a small Python report so SQL results feed a dashboard

## Licence

Released under the [MIT Licence](LICENSE). Copyright (c) 2026 Ahmed Saeed.

## About the author

Ahmed Saeed is a BBA student at Pir Mehr Ali Shah Arid Agriculture University Rawalpindi (PMAS-AAUR), based in Islamabad, Pakistan, building skills across business analytics, Excel, and beginner project-based Python, JavaScript and SQL.

- Professional portfolio: https://ahmed-saeed-portfolio.pages.dev
- LinkedIn: https://www.linkedin.com/in/ahmedsaeedofficial01
- GitHub: https://github.com/ahmedsaeedofficial01
