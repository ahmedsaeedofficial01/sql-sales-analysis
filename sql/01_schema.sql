-- SQL Sales Analysis: schema
-- Fictional retail sales database for learning. Amounts are in PKR.
-- SQLite dialect (the same core SQL runs, with small changes, in
-- PostgreSQL, MySQL and SQL Server).

PRAGMA foreign_keys = ON;

DROP TABLE IF EXISTS order_items;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS products;
DROP TABLE IF EXISTS customers;

CREATE TABLE customers (
    customer_id INTEGER PRIMARY KEY,
    full_name   TEXT NOT NULL,
    city        TEXT NOT NULL,
    region      TEXT NOT NULL,
    segment     TEXT NOT NULL
                CHECK (segment IN ('Individual', 'Corporate', 'Retail Partner')),
    joined_date TEXT NOT NULL  -- ISO date: YYYY-MM-DD
);

CREATE TABLE products (
    product_id     INTEGER PRIMARY KEY,
    product_name   TEXT NOT NULL UNIQUE,
    category       TEXT NOT NULL
                   CHECK (category IN ('Electronics', 'Office', 'Lifestyle')),
    list_price_pkr INTEGER NOT NULL CHECK (list_price_pkr >= 0),
    unit_cost_pkr  INTEGER NOT NULL CHECK (unit_cost_pkr >= 0)
);

CREATE TABLE orders (
    order_id    INTEGER PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customers (customer_id),
    order_date  TEXT NOT NULL,  -- ISO date: YYYY-MM-DD
    channel     TEXT NOT NULL
                CHECK (channel IN ('Online Store', 'Retail Store',
                                   'Marketplace', 'Corporate')),
    status      TEXT NOT NULL DEFAULT 'completed'
                CHECK (status IN ('completed', 'cancelled'))
);

-- One row per product line within an order. The price and cost are
-- snapshots from the time of sale, so changing the catalogue later
-- does not rewrite historical revenue or profit.
CREATE TABLE order_items (
    order_id       INTEGER NOT NULL REFERENCES orders (order_id),
    product_id     INTEGER NOT NULL REFERENCES products (product_id),
    quantity       INTEGER NOT NULL CHECK (quantity > 0),
    unit_price_pkr INTEGER NOT NULL CHECK (unit_price_pkr >= 0),
    unit_cost_pkr  INTEGER NOT NULL CHECK (unit_cost_pkr >= 0),
    PRIMARY KEY (order_id, product_id)
);

CREATE INDEX idx_orders_customer_id ON orders (customer_id);
CREATE INDEX idx_orders_order_date  ON orders (order_date);
CREATE INDEX idx_order_items_product_id ON order_items (product_id);
