# UPI & RuPay Ecosystem MIS & Partner Analytics

An end-to-end digital payments business intelligence and SQL analytics project evaluating **TPAP market share, RuPay Credit-on-UPI adoption, P2M merchant performance, and Issuer Bank technical decline SLAs** across 12,000 transaction records (Jan–Nov 2026).

---

## Executive Dashboard Preview

### 1. Ecosystem KPIs, TPAP Share & Product Trend
![UPI & RuPay Ecosystem MIS Dashboard](dashboard_overview.png)

### 2. Issuer Bank Technical Decline & ATS Benchmarking
![Issuer Bank SLA Benchmarking Table](issuer_sla_table.png)

---

## Key Ecosystem Metrics (Jan–Nov 2026)

| Metric | Value | Context |
| :--- | :--- | :--- |
| **Total Transaction Volume** | `12,000` | Retail payment attempts across 6 TPAPs & 8 banks |
| **Gross Transaction Value (GTV)** | `₹1.73 Cr` | Value of completed (`SUCCESS`) transactions |
| **Overall Success Rate** | `96.37%` | 436 failed attempts; 41% driven by bank server timeouts |
| **P2M Merchant Share** | `64.39%` | Merchant payments represent 64.4% of volume and 46% of GTV |
| **RuPay Credit-on-UPI Ticket Size** | `₹2,298` | **2.8× higher** P2M average ticket size vs. standard UPI (`₹830`) |

---

## Key Analytical Findings & Partner Recommendations

1. **TPAP Duopoly Concentration:**
   - **PhonePe (46.5%)** and **Google Pay (35.0%)** account for **81.5%** of total transaction volume.
   - *Recommendation:* Roll out targeted merchant-acceptance incentives for mid-tier TPAPs (Paytm, CRED, BHIM, Amazon Pay) to diversify ecosystem concentration.

2. **Issuer Bank Technical Decline Bottlenecks:**
   - **SBI (2.39% timeout rate, 1.59× benchmark)** and **Bank of Baroda (2.16%, 1.44× benchmark)** represent 33% of issuer attempts but account for **52% of all technical decline failures** (`BANK_SERVER_TIMEOUT`).
   - *Recommendation:* Initiate monthly SLA review cadences for issuers exceeding the `1.50%` timeout threshold, using Yes Bank (`0.00%`) and Axis Bank (`0.85%`) as operational benchmarks.

3. **High-Value RuPay Credit-on-UPI Opportunity:**
   - While **RuPay Credit on UPI** makes up `10.65%` of total volume, it contributes `16.4%` of total GTV due to a **2.8× larger P2M ticket size** (`₹2,298` vs. `₹830`), with a near-identical success rate (`96.32%`).
   - *Recommendation:* Prioritize RuPay CC enablement across high-ticket P2M categories (Groceries, Fuel & Utilities, E-Commerce).

4. **Category & Regional Optimization:**
   - Groceries represent the largest P2M category by volume (`95.56%` success rate), while regional success rates vary from `97.29%` (Pune) to `95.57%` (Mumbai).

---

## Repository Files

* `upi_rupay_ecosystem_transactions_2026.csv` — 12,000-row UPI & RuPay transaction dataset
* `npci_upi_rupay_queries.sql` — Production SQL queries (CTEs, `LAG`, Window Functions, SLA tiering)
* `dashboard_overview.png` — KPI cards, TPAP share & monthly product trend visual
* `issuer_sla_table.png` — Issuer bank technical decline & ATS benchmarking table

---

## Tools & Skills Demonstrated
- **SQL (PostgreSQL / MySQL):** Common Table Expressions (CTEs), `LAG()` window functions for MoM share shifts, `CASE WHEN` conditional aggregations, and SLA tiering.
- **BI & MIS Reporting:** Interactive dashboarding, dual-axis trend analysis, conditional SLA formatting (`Escalate`, `Watch`, `Within SLA`), and executive KPI scorecards.
- **Domain Knowledge:** UPI P2P/P2M flows, RuPay Credit-on-UPI, TPAP ecosystem dynamics, Issuer/Acquirer benchmarking, and technical decline analysis.
