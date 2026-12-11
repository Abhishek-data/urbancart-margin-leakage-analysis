# UrbanCart India: E-Commerce Sales, Discounting & Profit Margin Leakage Analysis

## Executive Summary
UrbanCart India grew its order volume by **33.6%** and net revenue by **23.3%** in 2025 (₹68.89L → ₹84.97L), yet net profit grew by only **7.6%** (₹25.67L → ₹27.61L). Overall profit margin fell from **37.26% in 2024 to 32.50% in 2025**, driven by a sharp **-8.93 percentage point collapse in H2 2025** (37.44% → 28.51%).

Using **Python (Pandas, Matplotlib, Seaborn)** and **SQL (CTEs, Window Functions, CASE)** across 8,000+ orders, 1,200 customers, 50 SKUs, and 1,169 returns, this project diagnoses the exact sources of margin leakage and models a conservative **+₹3.82 Lakhs (+13.8%) annual net profit recovery**.

---

## Tech Stack & Project Structure
* **Python:** Pandas, NumPy, Matplotlib, Seaborn
* **SQL:** SQLite (`CTEs`, `LAG()`, `DENSE_RANK()`, `CASE`, Multi-table `JOIN`s)
* **Files:**
  * `notebooks/01_data_cleaning.ipynb` — Data audit, deduplication, mixed-date parsing, and category/tier-based imputation.
  * `sql/business_queries.sql` & `notebooks/02_sql_analysis.ipynb` — 6 structured SQL queries diagnosing YoY trends, discount tiers, COD returns, toxic SKUs, and channel profitability.
  * `notebooks/03_eda_and_visuals.ipynb` — Executive visualizations and financial recovery simulations.
  * `visuals/` — Exported presentation-ready charts.

---

## Data Cleaning Highlights
Before analysis, a full data quality audit resolved:
* Removed **120 exact duplicate** order records (`8,120 → 8,000` unique orders).
* Standardized **455 mixed-format dates** (`DD/MM/YYYY` & `YYYY-MM-DD`) and verified zero orphan return records.
* Normalized messy text fields across product categories (`9 → 5` clean categories) and customer cities (`BLR`/`Bangalore` → `Bengaluru`).
* Imputed missing `unit_cost` using **category-level median cost-to-list-price ratios** and missing `shipping_cost` using **quantity-tier medians** to preserve accurate margin math.

---

## Key Findings

### 1. H2 2025 Margin Collapse Driven by Over-Discounting
Average discounts more than doubled in H2 2025 (**10.25% → 21.87%**). Orders discounted **>30%** yield only a **9.89% profit margin**, compared to **37.69%** for 1%–15% discounts and **44.19%** at full price.

![Monthly Revenue vs Profit Margin](visuals/01_monthly_revenue_vs_margin.png)
![Profit Margin by Discount Tier](visuals/02_discount_tier_margin.png)

### 2. Cash on Delivery (COD) Return Crisis
COD orders experience a **28.59% return rate**—nearly **2.6× higher** than UPI (10.90%) and Credit Card (10.79%)—burning **₹1.29 Lakhs** in wasted forward and reverse shipping costs alone.

![COD Return Rate](visuals/03_cod_return_rate.png)

### 3. Five "Toxic" SKUs Drive 40%–54% Return Rates
Just 5 products (`Slim Fit Chinos`, `Running Sneakers`, `High-Top Trainers`, `Trail Shoes`, and `Wireless Earbuds`) suffer **40.0%–53.6% return rates**, more than double the next-worst SKU (20.5%). Over 80% of their returns cite *Defective* or *Size Issue*.

![Top Toxic SKUs](visuals/04_toxic_skus.png)

### 4. Influencer Channel Margin Drag
Orders from the **Influencer** channel carry an average **20.63% discount**, dragging channel profit margin down to **29.92%** (vs. 35.6%–36.0% across Paid Ads, Organic, and Referral).

---

## Business Recommendations & Quantified Impact (2025 Baseline)

| Priority | Action | Estimated Annual Profit Recovery |
| :--- | :--- | :--- |
| **1. Discount Guardrails** | Cap promotional discounts at **20%** (even assuming a conservative 15% volume drop on >20% discounted orders) and shift Influencer promos to tiered bundles. | **+₹1.80 Lakhs** |
| **2. Audit 5 Toxic SKUs** | Pause ad spend on the 5 high-return SKUs; fix supplier defects and add verified size charts to bring return rates from **46.2% → 15%**. | **+₹1.74 Lakhs** |
| **3. Curb COD Returns** | Add OTP/WhatsApp confirmation for COD orders and offer a ₹30–₹50 prepaid UPI incentive to reduce COD returns from **28.3% → 18%** (logistics saved alone). | **+₹0.27 Lakhs** |
| **Total Conservative Impact** | **Combined Annual Net Profit Lift (+13.8% over 2025 baseline)** | **+₹3.82 Lakhs** |