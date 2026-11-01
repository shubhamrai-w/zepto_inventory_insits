-- =============================================================================
-- Zepto Quick-Commerce Inventory & Pricing Analysis
-- File: 02_data_cleaning_and_audit.sql
-- Dialect: PostgreSQL 14+
-- Purpose: Audit data anomalies, document findings, and build deduplicated
--          analytics-ready table (`zepto_clean`)
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. DATA QUALITY AUDIT (BEFORE CLEANING)
-- -----------------------------------------------------------------------------

-- 1a. Null / blank check across critical fields
SELECT
    COUNT(*) FILTER (WHERE name IS NULL OR TRIM(name) = '')         AS blank_names,
    COUNT(*) FILTER (WHERE category IS NULL OR TRIM(category) = '') AS blank_categories,
    COUNT(*) FILTER (WHERE mrp IS NULL)                             AS null_mrp,
    COUNT(*) FILTER (WHERE discountedSellingPrice IS NULL)          AS null_selling_price,
    COUNT(*) FILTER (WHERE discountPercent IS NULL)                 AS null_discount_pct,
    COUNT(*) FILTER (WHERE availableQuantity IS NULL)               AS null_available_qty,
    COUNT(*) FILTER (WHERE weightInGms IS NULL)                     AS null_weight,
    COUNT(*) FILTER (WHERE outOfStock IS NULL)                      AS null_oos_flag
FROM zepto_raw;

-- 1b. Pricing anomalies (zero MRP OR zero selling price)
SELECT sku_id, category, name, mrp, discountedSellingPrice, discountPercent
FROM zepto_raw
WHERE mrp <= 0 OR discountedSellingPrice <= 0;
-- Audit result: 1 row flagged ("Cherry Blossom Liquid Shoe Polish Neutral", mrp=0, sell=0)

-- 1c. Zero or negative weight anomalies
SELECT sku_id, category, name, mrp / 100.0 AS mrp_inr, weightInGms, quantity, outOfStock
FROM zepto_raw
WHERE weightInGms <= 0;
-- Audit result: 4 rows flagged (Maybelline New York Colossal Kajal variants)

-- 1d. Invalid discount percentages
SELECT COUNT(*) AS invalid_discount_rows
FROM zepto_raw
WHERE discountPercent < 0 OR discountPercent > 100;
-- Audit result: 0 rows

-- 1e. Leading / trailing whitespace check
SELECT
    COUNT(*) FILTER (WHERE name <> TRIM(name))         AS untrimmed_names,       -- 296 rows
    COUNT(*) FILTER (WHERE category <> TRIM(category)) AS untrimmed_categories   -- 0 rows
FROM zepto_raw;

-- 1f. CRITICAL AUDIT: Detect cross-category mirrored duplicate catalogs
-- Several categories in the raw Kaggle CSV share identical SKU counts and values:
--   * Munchies (514) == Cooking Essentials (514)
--   * Paan Corner (344) == Personal Care (344)
--   * Ice Cream & Desserts (388) == Packaged Food (388) == Chocolates & Candies (388)
--   * Dairy, Bread & Batter (129) == Beverages (129)
WITH sku_fingerprint AS (
    SELECT
        sku_id,
        category,
        LOWER(TRIM(name)) AS norm_name,
        mrp,
        discountedSellingPrice,
        weightInGms,
        quantity,
        availableQuantity,
        outOfStock,
        COUNT(*) OVER (
            PARTITION BY LOWER(TRIM(name)), mrp, discountedSellingPrice,
                         weightInGms, quantity, availableQuantity, outOfStock
        ) AS duplicate_group_size
    FROM zepto_raw
    WHERE mrp > 0 AND discountedSellingPrice > 0
)
SELECT
    COUNT(*)                                        AS clean_pre_dedup_rows,      -- 3,731
    COUNT(*) FILTER (WHERE duplicate_group_size > 1) AS rows_in_dup_groups,
    COUNT(DISTINCT (norm_name, mrp, discountedSellingPrice,
                    weightInGms, quantity, availableQuantity, outOfStock))
                                                    AS unique_sku_records         -- 1,800
FROM sku_fingerprint;

-- -----------------------------------------------------------------------------
-- 2. BUILD CLEANED & STANDARDIZED PRODUCTION TABLE (`zepto_clean`)
-- -----------------------------------------------------------------------------
DROP TABLE IF EXISTS zepto_clean;

CREATE TABLE zepto_clean AS
WITH ranked_skus AS (
    SELECT
        sku_id,
        TRIM(category)                                          AS category,
        TRIM(name)                                              AS name,
        ROUND(mrp / 100.0, 2)                                   AS mrp_inr,
        discountPercent                                         AS discount_pct,
        ROUND(discountedSellingPrice / 100.0, 2)                AS selling_price_inr,
        availableQuantity                                       AS available_qty,
        weightInGms                                             AS weight_gms,
        outOfStock                                              AS out_of_stock,
        quantity                                                AS pack_quantity,
        (weightInGms <= 0)                                      AS has_missing_weight,
        ROW_NUMBER() OVER (
            PARTITION BY LOWER(TRIM(name)), mrp, discountedSellingPrice,
                         weightInGms, quantity, availableQuantity, outOfStock
            ORDER BY sku_id ASC
        )                                                       AS rn
    FROM zepto_raw
    WHERE mrp > 0
      AND discountedSellingPrice > 0
      AND discountPercent BETWEEN 0 AND 100
)
SELECT
    sku_id,
    category,
    name,
    mrp_inr,
    discount_pct,
    selling_price_inr,
    available_qty,
    weight_gms,
    out_of_stock,
    pack_quantity,
    has_missing_weight,
    ROUND(selling_price_inr * available_qty, 2)                 AS potential_revenue_inr,
    ROUND((mrp_inr - selling_price_inr) * available_qty, 2)     AS discount_value_inr,
    ROUND((weight_gms * available_qty) / 1000.0, 3)             AS total_weight_kg,
    CASE
        WHEN weight_gms = 0     THEN 'Unknown'
        WHEN weight_gms < 1000  THEN 'Low (<1 kg)'
        WHEN weight_gms < 5000  THEN 'Medium (1-5 kg)'
        ELSE                         'Bulk (>=5 kg)'
    END                                                         AS weight_tier,
    (rn = 1)                                                    AS is_unique_sku
FROM ranked_skus;

-- Useful analytical indexes
CREATE INDEX idx_zepto_clean_category ON zepto_clean (category);
CREATE INDEX idx_zepto_clean_unique   ON zepto_clean (is_unique_sku);
CREATE INDEX idx_zepto_clean_oos      ON zepto_clean (out_of_stock);

-- Post-cleaning reconciliation summary
SELECT
    COUNT(*)                                        AS total_cleaned_rows,      -- 3,731
    COUNT(*) FILTER (WHERE is_unique_sku)           AS deduplicated_skus,       -- 1,800
    COUNT(*) FILTER (WHERE NOT is_unique_sku)       AS cross_cat_duplicates,    -- 1,931
    COUNT(*) FILTER (WHERE has_missing_weight)      AS flagged_missing_weight,  -- 4
    COUNT(*) FILTER (WHERE out_of_stock AND is_unique_sku) AS unique_oos_skus   -- 217
FROM zepto_clean;
