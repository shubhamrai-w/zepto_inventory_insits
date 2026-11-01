-- =============================================================================
-- Zepto Quick-Commerce Inventory & Pricing Analysis
-- File: 01_schema_and_load.sql
-- Dialect: PostgreSQL 14+
-- Purpose: Create raw staging table and typed production table for SKU catalog
-- =============================================================================

DROP TABLE IF EXISTS zepto_raw;
DROP TABLE IF EXISTS zepto_clean;

-- 1. Raw Staging Table (mirrors source CSV structure without destructive casts)
CREATE TABLE zepto_raw (
    sku_id                  SERIAL PRIMARY KEY,
    category                VARCHAR(120),
    name                    VARCHAR(200),
    mrp                     NUMERIC(10, 2),       -- Stored in paise in raw CSV
    discountPercent         NUMERIC(5, 2),
    availableQuantity       INTEGER,
    discountedSellingPrice  NUMERIC(10, 2),       -- Stored in paise in raw CSV
    weightInGms             INTEGER,
    outOfStock              BOOLEAN,
    quantity                INTEGER
);

-- Load data from CSV (adjust path for your local environment):
-- \copy zepto_raw(category, name, mrp, discountPercent, availableQuantity, discountedSellingPrice, weightInGms, outOfStock, quantity)
-- FROM 'data/zepto_v2.csv'
-- WITH (FORMAT csv, HEADER true, DELIMITER ',');

-- Quick sanity check after load (expected: 3,732 rows)
SELECT COUNT(*) AS raw_row_count FROM zepto_raw;
SELECT * FROM zepto_raw LIMIT 10;
