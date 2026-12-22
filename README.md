# Zepto Inventory & Pricing Analysis (SQL + Power BI)

This project analyzes product catalog, inventory availability, pricing, and discount patterns for **Zepto**, a quick-commerce dark-store platform. It is built as a practical Business & Data Analytics case study using **PostgreSQL**, **Microsoft Power BI Desktop**, and an interactive **HTML dashboard**.

![Zepto Executive Dashboard in Power BI Desktop](powerbi/screenshots/executive_overview.png)

---

## What Problem This Solves

Quick-commerce dark stores operate in tight spaces (1,500–3,000 sq. ft.) with 10–15 minute delivery promises. Because shelf space is limited, two issues directly hurt revenue and margins:
1. **Stockouts on high-demand or high-MRP items** — lost sales when key SKUs are unavailable.
2. **Unfocused discounting** — heavy markdowns on expensive items that eat into margins without clear volume return.

This project audits the raw catalog data, fixes data quality issues, and surfaces where stockouts, shelf-space inefficiencies, and discount leakage are happening.

---

## Tools Used & Where

| Tool | Where & How It Was Used |
| :--- | :--- |
| **PostgreSQL** (`sql/`) | Loaded the raw CSV (`data/zepto_v2.csv`), converted prices from paise to INR, removed cross-category duplicate SKUs, and ran CTE + window-function queries for stockout rates, shelf efficiency (`₹/kg`), and Pareto/ABC analysis. |
| **Power BI Desktop** (`powerbi/`) | Built a native `.pbip` report using Power Query (M) for transformations, a star schema data model, and 26 DAX measures to power interactive visuals and slicers. |
| **HTML / CSS / JS** (`dashboard/`) | Created a standalone dark-theme web dashboard (`dashboard/zepto_dashboard.html`) so anyone can explore the findings in a browser without needing Power BI Desktop installed. |

---

## Data Cleaning & Key Findings

The raw dataset (`data/zepto_v2.csv`) has **3,732 rows**, but auditing it in SQL revealed a major issue: **1,931 rows (51.76%) were duplicate SKUs** mirrored across mislabeled categories (for example, *Munchies* vs. *Cooking Essentials*, or *Dairy* vs. *Beverages*).

- **Deduplication impact:** Cleaning down to **1,800 unique SKUs** across 9 categories prevented a **+111.9% double-counting inflation** in potential inventory value (`₹22.43L` raw vs. `₹10.58L` actual).
- **Stockout hotspots:** Overall out-of-stock rate is **12.06%** (`217` SKUs), with the highest gaps in *Biscuits* (**28.57%**), *Dairy & Bread* (**23.89%**), and *Meats & Eggs* (**21.88%**).
- **Discount leakage:** Just **200 High-MRP / High-Discount SKUs (11.1% of the catalog)** absorb **57.3%** (`₹66,214`) of the total `₹1,15,512` discount pool.
- **Shelf efficiency:** *Personal Care* leads at **₹778.91 / kg**, while *Cooking Essentials* takes up **48.2%** of total shelf weight at **₹240.18 / kg**.
- **ABC / Pareto split:** **33.5%** of in-stock SKUs (`531` Tier-A items) account for **70%** (`₹7,40,536`) of potential catalog value.

*(Note: The dataset is a catalog snapshot without order IDs, timestamps, or COGS, so metrics focus on inventory availability, pricing, and potential inventory value rather than order volume or net profit.)*

---

## Power BI Dashboard

You can open [powerbi/Zepto_Executive_Dashboard.pbip](powerbi/Zepto_Executive_Dashboard.pbip) directly in **Microsoft Power BI Desktop** and click **Refresh** on the Home ribbon.

The report is organized into **2 focused pages**:
1. **Business Overview** — Tracks 6 core KPIs (Total Products `1,800`, Avg Selling Price, Avg MRP, Avg Discount `7.72%`, In-Stock `1,583`, Out-of-Stock `217`), category-wise product distribution, stock availability split, and interactive Category & Stock status slicers.
2. **Product & Pricing Analysis** — Compares Average Selling Price vs. Average MRP by category, discount percentage across categories, in-stock vs. out-of-stock breakdown, and a Top Products by Selling Price table.

![Pricing & Discount Leakage Page in Power BI Desktop](powerbi/screenshots/pricing_discount_leakage.png)

For the star-schema diagram, DAX measures, and Power Query M script details, see [powerbi/README.md](powerbi/README.md).

---

## Repository Structure

```text
├── data/
│   └── zepto_v2.csv                        # Raw catalog snapshot (3,732 rows)
├── sql/
│   ├── 01_schema_and_load.sql              # Staging table & CSV import
│   ├── 02_data_cleaning_and_audit.sql      # Paise→INR conversion & deduplication
│   └── 03_business_analysis.sql            # Stockout, shelf-efficiency & ABC queries
├── powerbi/
│   ├── Zepto_Executive_Dashboard.pbip      # Native Power BI Desktop project
│   ├── Zepto_Executive_Dashboard.SemanticModel/
│   ├── Zepto_Executive_Dashboard.Report/
│   ├── data/                               # Pre-cleaned star-schema CSVs
│   ├── screenshots/                        # Power BI Desktop captures
│   ├── measures.dax                        # DAX measures library
│   └── transform_zepto.pq                  # Power Query (M) ETL script
├── dashboard/
│   └── zepto_dashboard.html                # Dark-theme interactive HTML dashboard
├── reports/
│   └── executive_summary.md                # 1-page summary & recommendations
└── index.html                              # Root redirect to the dark HTML dashboard
```

---

## How to Run

1. **PostgreSQL:** Run `sql/01_schema_and_load.sql`, `02_data_cleaning_and_audit.sql`, and `03_business_analysis.sql` in order.
2. **Power BI Desktop:** Open `powerbi/Zepto_Executive_Dashboard.pbip` and click **Refresh**.
3. **Browser Dashboard:** Open `index.html` (or `dashboard/zepto_dashboard.html`) in any browser.
