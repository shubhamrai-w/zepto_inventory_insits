# Zepto Quick-Commerce Inventory & Pricing Strategy — Executive Summary

**Prepared as:** Business & Category Analytics Case Study (Portfolio Snapshot)  
**Source Data:** `data/zepto_v2.csv` (3,732 raw catalog rows → **1,800 unique deduplicated SKUs**)  
**SQL Artifacts:** [01_schema_and_load.sql](../sql/01_schema_and_load.sql) · [02_data_cleaning_and_audit.sql](../sql/02_data_cleaning_and_audit.sql) · [03_business_analysis.sql](../sql/03_business_analysis.sql)

---

## 1. Executive Context & Problem Statement

Quick-commerce dark stores operate inside a constrained 1,500–3,000 sq. ft. footprint with strict 10-to-15-minute fulfillment targets. Every shelf slot carries an opportunity cost, and unmonitored stockouts or poorly targeted discounts erode contribution margin (CM2).

This analysis audits a Zepto product catalog snapshot to answer three leadership questions:
1. **Where is inventory availability leaking revenue?** (Stockouts by category & high-MRP priority items)
2. **Where is discount spend concentrated?** (Are discounts driving basket value or leaking margin?)
3. **Which categories use dark-store shelf weight most efficiently?** (Potential revenue per kg of stock)

---

## 2. Critical Data Hygiene Finding (Before Insights)

A rigorous audit before analysis uncovered **major quality issues** that naive SQL tutorials miss:

| Issue Found | Impact (Raw CSV) | Action Taken |
| :--- | :--- | :--- |
| **Cross-category mirrored duplicates** | **1,931 rows (51.76%)** are exact SKU duplicates across mislabeled categories (e.g., *Munchies* = *Cooking Essentials*, *Paan Corner* = *Personal Care*, *Ice Cream & Desserts* = *Packaged Food* = *Chocolates & Candies*, *Dairy* = *Beverages*) | Deduplicated via `ROW_NUMBER()` on normalized SKU fingerprint → **1,800 unique SKUs**; prevents **+111.9% inflation** in catalog value (₹22.43L naive vs. **₹10.58L** true unique value) |
| **Zero-price record** | 1 row (`Cherry Blossom Liquid Shoe Polish Neutral`, MRP = ₹0, Selling = ₹0) | Excluded from analysis |
| **Untrimmed whitespace** | 296 product names had leading/trailing spaces (e.g., `"Ladies Finger "`) | Standardized with `TRIM()` |
| **Zero-weight SKUs** | 4 raw rows / 2 unique SKUs (`Maybelline New York Colossal Kajal` variants) | Flagged with `has_missing_weight = TRUE`; excluded from weight-ratio metrics |
| **Currency units** | `mrp` and `discountedSellingPrice` stored in paise | Converted to INR (`/ 100.0`) |

---

## 3. Verified Headline Findings (1,800 Unique SKUs)

- **Catalog Value & Stockout Snapshot:** Total potential inventory value is **₹10,58,453.60** (MRP value ₹11,73,966.00; total discount pool **₹1,15,512.40**; avg discount **7.72%**). **217 of 1,800 SKUs (12.06%) are out of stock.**
- **High-MRP Stockout Concentration:** Highest-ticket unavailable SKUs include *Patanjali Cow's Ghee* (₹565 MRP, 0% discount), *MamyPoko Pants XL Diapers* (₹399 MRP, 7% discount), *Aashirvaad Atta Multigrain* (₹315 MRP, 8% discount), and *Everest Kashmiri Lal Chilli Powder* (₹310 MRP, 10% discount) — core staple/repeat-purchase items.
- **Stockout Hotspots by Category:** *Biscuits* (**28.6%** OOS, 42/147 SKUs), *Dairy, Bread & Batter* (**23.9%** OOS, 27/113 SKUs), and *Meats, Fish & Eggs* (**21.9%** OOS, 7/32 SKUs) show the sharpest availability gaps.
- **Severe Discount Concentration (Q1 Leakage):** In the 2×2 MRP vs. Discount matrix, **only 11.1% of SKUs (200 items, MRP ≥ ₹200 & Discount ≥ 10%) absorb 57.3% of total discount spend (₹66,214 / ₹1,15,512.40)** at an average discount of **18.27%**. By contrast, 49.9% of SKUs (Low MRP, Low Discount) represent just 9.5% of discount spend.
- **Dark-Store Shelf Efficiency (Revenue per kg):**
  - *Personal Care* leads at **₹778.91 / kg** (₹2.70L value across just 346.69 kg) with a strong 6.1% OOS rate.
  - *Health & Hygiene* (**₹510.06 / kg**) and *Packaged Food* (**₹484.30 / kg**) follow.
  - *Cooking Essentials* holds **48.2% of total inventory weight (1,404.65 kg)** but yields **₹240.18 / kg**; *Fruits & Vegetables* yields **₹118.16 / kg** with the highest average discount (**15.46%**).
- **Pareto / ABC Tiering (1,583 In-Stock SKUs):**
  - **Tier A (Top 70% Value):** 531 SKUs (**33.54%**) generate **₹7,40,536 (69.96%)**
  - **Tier B (Next 20% Value):** 428 SKUs (**27.04%**) generate **₹2,11,759.60 (20.01%)**
  - **Tier C (Bottom 10% Value):** 624 SKUs (**39.42%**) generate **₹1,06,158 (10.03%)**
- **Weight Profile:** **90.3% of SKUs (1,626)** are under 1 kg (quick-pick friendly), while just **23 Bulk SKUs (1.3%, ≥ 5 kg)** account for **650 kg (22.3% of total weight)** and ₹71,892 in value.

---

## 4. Prioritized Action Plan (Impact × Effort)

| Priority | Action | Target Area | Expected Business Impact |
| :--- | :--- | :--- | :--- |
| **Immediate (P0)** | Implement automated reorder triggers for **Tier A staples & high-MRP OOS items** (*Ghee, Diapers, Atta, Spices*) plus high-OOS categories (*Biscuits 28.6%*, *Dairy 23.9%*) | Supply Chain & Ops | Protect high-frequency basket retention and cut stockout rate below 8% |
| **Short-Term (P1)** | Audit the **200 Q1 SKUs** consuming **57.3% of discount spend**; shift flat discounts to conditional cart-threshold promos | Pricing & Category Mgmt | Recover gross margin without sacrificing headline traffic drivers |
| **Medium-Term (P2)** | Rebalance dark-store shelf/bin allocation toward high-yield **₹/kg categories** (*Personal Care*, *Health & Hygiene*, *Packaged Food*) and move *Bulk ≥ 5 kg* SKUs to floor/back-bay storage | Dark-Store Ops | Faster pick-pack-dispatch times and higher revenue density per sq. ft. |
| **Data Governance (P3)** | Fix upstream catalog ingestion to eliminate **cross-category duplicate mappings** and enforce non-zero `weightInGms` validation | Data Engineering | Prevent double-counted GMV/inventory KPIs in leadership dashboards |

---

## 5. Explicit Data Limitations & Next Data Requests

To avoid over-claiming from a static snapshot, note the following boundaries:
1. **No sales velocity or timestamps:** `availableQuantity × sellingPrice` measures **potential inventory value**, not realized historical revenue.
2. **No COGS or vendor margin data:** Discount spend reflects markdown from MRP, not true net margin impact or brand-funded trade promotions (JBPs).
3. **Single-store / catalog snapshot:** Cannot measure dark-store-level variance, peak-hour (7–10 PM) stockouts, or expiry shrinkage.

**Next data requests for a Phase 2 analysis:** `fact_orders` (timestamps, order_id, user_id), `dim_dark_store`, `sku_cogs`, and `inventory_movements` (inbound vs. shrinkage).
