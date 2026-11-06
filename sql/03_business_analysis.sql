-- =============================================================================
-- Zepto Quick-Commerce Inventory & Pricing Analysis
-- File: 03_business_analysis.sql
-- Dialect: PostgreSQL 14+
-- Purpose: Decision-ready business analytics on `zepto_clean`
-- Note:    Most queries filter `is_unique_sku = TRUE` (1,800 SKUs) to eliminate
--          cross-category double-counting identified during the data audit.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- 1. EXECUTIVE KPI SNAPSHOT (DEDUPLICATED vs. NAIVE RAW COMPARISON)
-- -----------------------------------------------------------------------------
SELECT
    'Naive (Pre-Deduplication)'                                             AS dataset_view,
    COUNT(*)                                                                AS sku_count,
    COUNT(*) FILTER (WHERE out_of_stock)                                    AS oos_skus,
    ROUND(100.0 * COUNT(*) FILTER (WHERE out_of_stock) / COUNT(*), 2)       AS oos_rate_pct,
    ROUND(AVG(discount_pct), 2)                                             AS avg_discount_pct,
    ROUND(SUM(potential_revenue_inr), 2)                                    AS potential_inv_value_inr,
    ROUND(SUM(discount_value_inr), 2)                                       AS total_discount_value_inr,
    ROUND(SUM(total_weight_kg), 2)                                          AS total_weight_kg
FROM zepto_clean

UNION ALL

SELECT
    'Deduplicated (Unique SKUs)'                                            AS dataset_view,
    COUNT(*)                                                                AS sku_count,
    COUNT(*) FILTER (WHERE out_of_stock)                                    AS oos_skus,
    ROUND(100.0 * COUNT(*) FILTER (WHERE out_of_stock) / COUNT(*), 2)       AS oos_rate_pct,
    ROUND(AVG(discount_pct), 2)                                             AS avg_discount_pct,
    ROUND(SUM(potential_revenue_inr), 2)                                    AS potential_inv_value_inr,
    ROUND(SUM(discount_value_inr), 2)                                       AS total_discount_value_inr,
    ROUND(SUM(total_weight_kg), 2)                                          AS total_weight_kg
FROM zepto_clean
WHERE is_unique_sku = TRUE;


-- -----------------------------------------------------------------------------
-- 2. CATEGORY SCORECARD: REVENUE, STOCKOUT RATE, DISCOUNT & SHELF EFFICIENCY
--    Uses Window Functions to compute share of total value & efficiency rank
-- -----------------------------------------------------------------------------
WITH category_metrics AS (
    SELECT
        category,
        COUNT(*)                                                            AS sku_count,
        COUNT(*) FILTER (WHERE out_of_stock)                                AS oos_skus,
        ROUND(100.0 * COUNT(*) FILTER (WHERE out_of_stock) / COUNT(*), 2)   AS oos_rate_pct,
        ROUND(AVG(discount_pct), 2)                                         AS avg_discount_pct,
        ROUND(SUM(potential_revenue_inr), 2)                                AS potential_revenue_inr,
        ROUND(SUM(discount_value_inr), 2)                                   AS discount_value_inr,
        ROUND(SUM(total_weight_kg), 2)                                      AS total_weight_kg,
        ROUND(
            SUM(potential_revenue_inr) / NULLIF(SUM(total_weight_kg), 0), 2
        )                                                                   AS revenue_per_kg_inr
    FROM zepto_clean
    GROUP BY category
)
SELECT
    category,
    sku_count,
    oos_skus,
    oos_rate_pct,
    avg_discount_pct,
    potential_revenue_inr,
    ROUND(100.0 * potential_revenue_inr / SUM(potential_revenue_inr) OVER (), 2)
                                                                            AS revenue_share_pct,
    total_weight_kg,
    revenue_per_kg_inr,
    RANK() OVER (ORDER BY revenue_per_kg_inr DESC)                          AS shelf_efficiency_rank
FROM category_metrics
ORDER BY potential_revenue_inr DESC;


-- -----------------------------------------------------------------------------
-- 3. PARETO / ABC TIERING (DEDUPLICATED SKUs BY POTENTIAL INVENTORY VALUE)
--    Classifies SKUs contributing top 70% (A), next 20% (B), bottom 10% (C)
-- -----------------------------------------------------------------------------
WITH sku_revenue AS (
    SELECT
        sku_id,
        name,
        category,
        mrp_inr,
        selling_price_inr,
        available_qty,
        out_of_stock,
        potential_revenue_inr,
        SUM(potential_revenue_inr) OVER ()                                  AS total_catalog_value
    FROM zepto_clean
    WHERE is_unique_sku = TRUE
      AND potential_revenue_inr > 0
),
cumulative AS (
    SELECT
        *,
        SUM(potential_revenue_inr) OVER (
            ORDER BY potential_revenue_inr DESC, sku_id ASC
        )                                                                   AS running_value
    FROM sku_revenue
),
tiered AS (
    SELECT
        *,
        ROUND(100.0 * running_value / total_catalog_value, 2)               AS cumulative_pct,
        CASE
            WHEN running_value / total_catalog_value <= 0.70 THEN 'A (Top 70% Value)'
            WHEN running_value / total_catalog_value <= 0.90 THEN 'B (Next 20% Value)'
            ELSE                                                  'C (Bottom 10% Value)'
        END                                                                 AS abc_tier
    FROM cumulative
)
SELECT
    abc_tier,
    COUNT(*)                                                                AS sku_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)                      AS sku_share_pct,
    ROUND(SUM(potential_revenue_inr), 2)                                    AS tier_value_inr,
    ROUND(100.0 * SUM(potential_revenue_inr) / MAX(total_catalog_value), 2) AS value_share_pct
FROM tiered
GROUP BY abc_tier
ORDER BY abc_tier;


-- -----------------------------------------------------------------------------
-- 4. HIGH-MRP STOCKOUT RISK PRIORITY LIST (OUT-OF-STOCK UNIQUE SKUs)
--    Ranks high-ticket unavailable items requiring immediate replenishment
-- -----------------------------------------------------------------------------
SELECT
    name,
    category,
    mrp_inr,
    discount_pct,
    selling_price_inr,
    weight_gms,
    RANK() OVER (ORDER BY mrp_inr DESC) AS replenishment_priority_rank
FROM zepto_clean
WHERE is_unique_sku = TRUE
  AND out_of_stock = TRUE
  AND mrp_inr > 300
ORDER BY mrp_inr DESC, name ASC;


-- -----------------------------------------------------------------------------
-- 5. PRICING & DISCOUNT LEAKAGE MATRIX (2x2 SEGMENTATION)
--    Identifies where heavy discounting erodes margins vs. under-promoted staples
-- -----------------------------------------------------------------------------
WITH segmented AS (
    SELECT
        *,
        CASE
            WHEN mrp_inr >= 200 AND discount_pct >= 10 THEN 'Q1: High MRP / High Discount'
            WHEN mrp_inr >= 200 AND discount_pct <  10 THEN 'Q2: High MRP / Low Discount'
            WHEN mrp_inr <  200 AND discount_pct >= 10 THEN 'Q3: Low MRP / High Discount'
            ELSE                                            'Q4: Low MRP / Low Discount'
        END AS pricing_segment
    FROM zepto_clean
    WHERE is_unique_sku = TRUE
)
SELECT
    pricing_segment,
    COUNT(*)                                                                AS sku_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)                      AS sku_share_pct,
    ROUND(AVG(mrp_inr), 2)                                                  AS avg_mrp_inr,
    ROUND(AVG(discount_pct), 2)                                             AS avg_discount_pct,
    ROUND(SUM(discount_value_inr), 2)                                       AS total_discount_spend_inr
FROM segmented
GROUP BY pricing_segment
ORDER BY pricing_segment;


-- -----------------------------------------------------------------------------
-- 6. BEST VALUE-FOR-MONEY BENCHMARK (PRICE PER 100g WITHIN EACH CATEGORY)
--    Ranks top 3 most cost-efficient SKUs per category (weight >= 100g)
-- -----------------------------------------------------------------------------
WITH unit_pricing AS (
    SELECT
        category,
        name,
        weight_gms,
        selling_price_inr,
        ROUND((selling_price_inr / weight_gms) * 100.0, 2)                  AS price_per_100g_inr,
        DENSE_RANK() OVER (
            PARTITION BY category
            ORDER BY (selling_price_inr / weight_gms) ASC
        )                                                                   AS value_rank_in_category
    FROM zepto_clean
    WHERE is_unique_sku = TRUE
      AND weight_gms >= 100
)
SELECT
    category,
    value_rank_in_category,
    name,
    weight_gms,
    selling_price_inr,
    price_per_100g_inr
FROM unit_pricing
WHERE value_rank_in_category <= 3
ORDER BY category, value_rank_in_category, name;


-- -----------------------------------------------------------------------------
-- 7. MULTI-PACK BULK SAVINGS ANALYSIS (SAME PRODUCT, DIFFERENT PACK SIZES)
--    Measures whether larger packs actually deliver lower price-per-gram
-- -----------------------------------------------------------------------------
WITH pack_stats AS (
    SELECT
        name,
        weight_gms,
        selling_price_inr,
        ROUND((selling_price_inr / weight_gms) * 100.0, 2)                  AS price_per_100g_inr,
        COUNT(*) OVER (PARTITION BY LOWER(TRIM(name)))                      AS pack_variants,
        MIN(weight_gms) OVER (PARTITION BY LOWER(TRIM(name)))               AS min_pack_gms,
        MAX(weight_gms) OVER (PARTITION BY LOWER(TRIM(name)))               AS max_pack_gms
    FROM zepto_clean
    WHERE is_unique_sku = TRUE
      AND weight_gms >= 100
),
multi_pack AS (
    SELECT
        name,
        MIN(price_per_100g_inr) FILTER (WHERE weight_gms = min_pack_gms)    AS small_pack_per_100g,
        MIN(price_per_100g_inr) FILTER (WHERE weight_gms = max_pack_gms)    AS large_pack_per_100g,
        MIN(min_pack_gms)                                                   AS min_pack_gms,
        MAX(max_pack_gms)                                                   AS max_pack_gms
    FROM pack_stats
    WHERE pack_variants > 1
      AND min_pack_gms < max_pack_gms
    GROUP BY name
)
SELECT
    name,
    min_pack_gms,
    small_pack_per_100g,
    max_pack_gms,
    large_pack_per_100g,
    ROUND(
        100.0 * (small_pack_per_100g - large_pack_per_100g)
        / NULLIF(small_pack_per_100g, 0), 2
    )                                                                       AS bulk_savings_pct
FROM multi_pack
WHERE small_pack_per_100g IS NOT NULL
  AND large_pack_per_100g IS NOT NULL
ORDER BY bulk_savings_pct DESC
LIMIT 15;


-- -----------------------------------------------------------------------------
-- 8. ASSORTMENT WEIGHT TIER SUMMARY (DARK-STORE HANDLING & STORAGE PROFILE)
-- -----------------------------------------------------------------------------
SELECT
    weight_tier,
    COUNT(*)                                                                AS sku_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2)                      AS sku_share_pct,
    ROUND(SUM(potential_revenue_inr), 2)                                    AS potential_revenue_inr,
    ROUND(SUM(total_weight_kg), 2)                                          AS total_weight_kg,
    ROUND(AVG(discount_pct), 2)                                             AS avg_discount_pct
FROM zepto_clean
WHERE is_unique_sku = TRUE
GROUP BY weight_tier
ORDER BY potential_revenue_inr DESC;
