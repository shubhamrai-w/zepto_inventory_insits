# Zepto Quick-Commerce Inventory & Pricing Analysis

A business-first SQL & Power BI case study evaluating inventory availability, dark-store shelf efficiency, and discount effectiveness across a Zepto product catalog snapshot — structured for **Business Analyst, Category Management, Ops/Supply Chain, and Consulting** portfolios.

![Zepto Executive Dashboard in Power BI Desktop](powerbi/screenshots/executive_overview.png)

---

## Key Headline Findings (Verified on 1,800 Deduplicated SKUs)

| Metric | Value | Takeaway |
| :--- | :--- | :--- |
| **Raw → Unique SKUs** | `3,732 → 1,800` | Removed 1 zero-MRP anomaly and **1,931 cross-category exact duplicates (51.76%)** |
| **Potential Inventory Value** | **₹10,58,453.60** | Prevents **+111.9%** naive double-counting inflation (₹22.43L raw) |
| **Out-of-Stock Rate** | **12.06%** (217 SKUs) | Hotspots: *Biscuits* (**28.6%**), *Dairy & Bread* (**23.9%**), *Meats & Eggs* (**21.9%**) |
| **Discount Concentration** | **57.3% spend in Q1** | Just **200 High-MRP/High-Disc SKUs (11.1%)** absorb ₹66,214 of the ₹1,15,512 discount pool |
| **Top Shelf Efficiency** | **₹778.91 / kg** | *Personal Care* leads; *Cooking Essentials* holds 48.2% of weight at ₹240.18 / kg |
| **Pareto / ABC Concentration** | **33.5% SKUs = 70% Value** | 531 Tier-A in-stock SKUs generate ₹7,40,536 of potential catalog value |

---

## Repository Structure

```text
├── data/
│   └── zepto_v2.csv                    # Raw Zepto catalog snapshot (3,732 rows)
├── sql/
│   ├── 01_schema_and_load.sql          # Staging table schema & CSV load instructions
│   ├── 02_data_cleaning_and_audit.sql  # Data quality audit, paise→INR conversion, deduplication
│   └── 03_business_analysis.sql        # CTE & window-function KPIs (Pareto, 2x2 matrix, ₹/kg)
├── reports/
│   └── executive_summary.md            # 1-page leadership memo with Impact × Effort plan
├── powerbi/
│   ├── Zepto_Executive_Dashboard.pbip  # Native 5-page Power BI Desktop project
│   ├── Zepto_Executive_Dashboard.Report/        # 5-page report layout + registered Zepto theme
│   ├── Zepto_Executive_Dashboard.SemanticModel/ # Star-schema model.bim (7 tables, 26 DAX measures)
│   ├── screenshots/                    # Verified Power BI Desktop report screenshots
│   ├── data/                           # Pre-cleaned star schema CSVs (1,800 unique SKUs)
│   ├── measures.dax                    # Complete DAX measures library
│   ├── transform_zepto.pq              # Power Query (M) ETL script matching SQL logic
│   ├── zepto_theme.json                # Custom Zepto executive theme (plum/teal/rose)
│   └── README.md                       # 5-page Power BI Desktop guide & data limitations
├── dashboard/
│   └── zepto_dashboard.html            # Self-contained interactive HTML dashboard (offline-ready)
├── Zepto_SQL_data_analysis.sql         # Legacy starter script (retained for reference)
└── README.md
```

---

## Critical Data Quality Catch

A pre-analysis audit caught a major flaw commonly missed in Kaggle SQL tutorials: **identical SKU catalogs duplicated across mislabeled categories** (e.g., *Munchies* = *Cooking Essentials*, *Paan Corner* = *Personal Care*, *Ice Cream & Desserts* = *Packaged Food* = *Chocolates & Candies*, *Dairy* = *Beverages*).

Using `ROW_NUMBER()` over a normalized SKU fingerprint (`LOWER(TRIM(name))`, pricing, weight, stock, and pack quantity) isolates **1,800 unique SKUs** and flags **4 raw rows (2 unique)** with `weightInGms = 0`.

---

## How to Run

1. **PostgreSQL:** Execute the scripts in order inside `sql/`:
   - `01_schema_and_load.sql` (and load `data/zepto_v2.csv` via `\copy`)
   - `02_data_cleaning_and_audit.sql`
   - `03_business_analysis.sql`
2. **Power BI Executive Dashboard (Native Desktop Project):** Open [powerbi/Zepto_Executive_Dashboard.pbip](powerbi/Zepto_Executive_Dashboard.pbip) directly in **Power BI Desktop** (`File → Open report → Browse reports`), then click **Refresh** on the Home ribbon to load all 4 star-schema tables from `powerbi/data/`. See [powerbi/README.md](powerbi/README.md) for layout details.
3. **HTML Dashboard:** Open [dashboard/zepto_dashboard.html](dashboard/zepto_dashboard.html) in any browser — no server or internet connection required.
4. **Executive Memo:** Read [reports/executive_summary.md](reports/executive_summary.md) for the full findings, prioritized recommendations, and explicit snapshot data limitations.

---

## Resume-Ready Bullet Points (Verified)

> **Zepto Quick-Commerce Inventory & Pricing Strategy | PostgreSQL, SQL, Interactive Dashboard**
> - Audited and cleaned **3,732 raw catalog rows**, identifying **1,931 cross-category duplicate SKUs (51.8%)** and text/pricing anomalies to eliminate a **112% double-counting inflation** in potential inventory value (₹22.4L → **₹10.6L across 1,800 unique SKUs**).
> - Engineered modular PostgreSQL analytics using **CTEs and window functions** (Pareto/ABC tiering, revenue-per-kg shelf efficiency, 2×2 discount matrix), uncovering that **11.1% of SKUs drive 57.3% of discount spend** and flagging **28.6% stockouts** in Biscuits.
> - Delivered a **1-page executive strategy memo** and **interactive offline HTML dashboard** with Impact × Effort replenishment and pricing recommendations, explicitly documenting snapshot data limitations.
