-- =====================================================================
-- NPCI FinTech Solutions | UPI & RuPay Credit-on-UPI ecosystem analysis
-- Dialect: PostgreSQL 12+ / MySQL 8+ (CTEs + window functions required)
-- Table  : upi_transactions (one row per transaction attempt)
--   txn_id, txn_timestamp, txn_date (DATE), txn_type (P2M|P2P),
--   payment_instrument (UPI|RuPay_CC_on_UPI), tpap_app, issuer_bank,
--   acquirer_bank, merchant_category, city, amount_inr,
--   status (SUCCESS|FAILED), failure_reason
-- Load note: the CSV stores txn_date as dd-mm-yyyy.
--   PostgreSQL: TO_DATE(txn_date, 'DD-MM-YYYY')
--   MySQL     : STR_TO_DATE(txn_date, '%d-%m-%Y')
-- Conventions: volume = all attempts; GTV = SUCCESS amount only.
-- =====================================================================


-- ---------------------------------------------------------------------
-- (a) MoM TPAP market share growth
--     Share = app's % of that month's transaction volume.
--     Reports change in percentage points and relative growth vs prior month.
-- ---------------------------------------------------------------------
WITH monthly AS (
    SELECT
        EXTRACT(YEAR FROM txn_date) * 100 + EXTRACT(MONTH FROM txn_date) AS txn_month,
        tpap_app,
        COUNT(*)                                                         AS txn_cnt,
        SUM(CASE WHEN status = 'SUCCESS' THEN amount_inr ELSE 0 END)     AS gtv_inr,
        SUM(CASE WHEN status = 'SUCCESS' THEN 1 ELSE 0 END)              AS success_cnt
    FROM upi_transactions
    GROUP BY EXTRACT(YEAR FROM txn_date) * 100 + EXTRACT(MONTH FROM txn_date), tpap_app
),
shares AS (
    SELECT
        m.*,
        100.0 * txn_cnt / SUM(txn_cnt) OVER (PARTITION BY txn_month)     AS share_pct
    FROM monthly m
),
lagged AS (
    SELECT
        s.*,
        LAG(share_pct) OVER (PARTITION BY tpap_app ORDER BY txn_month)   AS prev_share_pct
    FROM shares s
)
SELECT
    txn_month,
    tpap_app,
    txn_cnt,
    ROUND(gtv_inr, 2)                                                    AS gtv_inr,
    ROUND(100.0 * success_cnt / txn_cnt, 2)                              AS success_rate_pct,
    ROUND(share_pct, 2)                                                  AS share_pct,
    ROUND(share_pct - prev_share_pct, 2)                                 AS share_chg_pp,
    ROUND(100.0 * (share_pct - prev_share_pct) / NULLIF(prev_share_pct, 0), 2) AS share_growth_pct,
    CASE
        WHEN prev_share_pct IS NULL               THEN 'BASELINE'
        WHEN share_pct - prev_share_pct >=  0.5   THEN 'GAINING'
        WHEN share_pct - prev_share_pct <= -0.5   THEN 'LOSING'
        ELSE 'STABLE'
    END                                                                  AS share_trend,
    RANK() OVER (PARTITION BY txn_month ORDER BY txn_cnt DESC)           AS rank_in_month
FROM lagged
ORDER BY txn_month, rank_in_month;


-- ---------------------------------------------------------------------
-- (b) Issuer / Acquirer technical decline rate (BANK_SERVER_TIMEOUT)
--     Each bank is benchmarked against the ecosystem rate for its own role
--     and RAG-tiered; timeout value-at-risk quantifies the revenue impact.
-- ---------------------------------------------------------------------
WITH bank_roles AS (
    SELECT 'ISSUER'   AS bank_role, issuer_bank   AS bank_name, status, failure_reason, amount_inr
    FROM upi_transactions
    UNION ALL
    SELECT 'ACQUIRER' AS bank_role, acquirer_bank AS bank_name, status, failure_reason, amount_inr
    FROM upi_transactions
),
bank_stats AS (
    SELECT
        bank_role,
        bank_name,
        COUNT(*)                                                              AS txn_cnt,
        SUM(CASE WHEN status = 'FAILED' THEN 1 ELSE 0 END)                    AS failed_cnt,
        SUM(CASE WHEN failure_reason = 'BANK_SERVER_TIMEOUT' THEN 1 ELSE 0 END) AS timeout_cnt,
        SUM(CASE WHEN failure_reason = 'BANK_SERVER_TIMEOUT' THEN amount_inr ELSE 0 END) AS timeout_value_inr,
        AVG(amount_inr)                                                       AS ats_inr
    FROM bank_roles
    GROUP BY bank_role, bank_name
),
benchmarked AS (
    SELECT
        b.*,
        100.0 * timeout_cnt / txn_cnt                                         AS timeout_rate_pct,
        100.0 * SUM(timeout_cnt) OVER (PARTITION BY bank_role)
              / SUM(txn_cnt)     OVER (PARTITION BY bank_role)                AS role_benchmark_pct
    FROM bank_stats b
)
SELECT
    bank_role,
    bank_name,
    txn_cnt,
    timeout_cnt,
    ROUND(timeout_rate_pct, 2)                                                AS timeout_rate_pct,
    ROUND(role_benchmark_pct, 2)                                              AS role_benchmark_pct,
    ROUND(timeout_rate_pct / NULLIF(role_benchmark_pct, 0), 2)                AS vs_benchmark_x,
    ROUND(100.0 * timeout_cnt / NULLIF(failed_cnt, 0), 2)                     AS timeout_share_of_failures_pct,
    ROUND(timeout_value_inr, 2)                                               AS timeout_value_at_risk_inr,
    ROUND(ats_inr, 2)                                                         AS ats_inr,
    CASE
        WHEN timeout_rate_pct >= 1.5 * role_benchmark_pct THEN 'RED - SLA escalation'
        WHEN timeout_rate_pct >= 1.1 * role_benchmark_pct THEN 'AMBER - monitor'
        ELSE 'GREEN - within benchmark'
    END                                                                       AS sla_tier,
    RANK() OVER (PARTITION BY bank_role ORDER BY timeout_rate_pct DESC)       AS worst_rank
FROM benchmarked
ORDER BY bank_role, worst_rank;


-- ---------------------------------------------------------------------
-- (c) P2M merchant category performance
--     Success rate vs P2M average, ATS, GTV share, RuPay CC penetration,
--     and average month-over-month GTV growth (LAG).
-- ---------------------------------------------------------------------
WITH cat_month AS (
    SELECT
        merchant_category,
        EXTRACT(YEAR FROM txn_date) * 100 + EXTRACT(MONTH FROM txn_date)     AS txn_month,
        COUNT(*)                                                              AS txn_cnt,
        SUM(CASE WHEN status = 'SUCCESS' THEN 1 ELSE 0 END)                   AS success_cnt,
        SUM(CASE WHEN status = 'SUCCESS' THEN amount_inr ELSE 0 END)          AS gtv_inr,
        SUM(CASE WHEN payment_instrument = 'RuPay_CC_on_UPI' THEN 1 ELSE 0 END) AS rupay_cc_cnt,
        SUM(amount_inr)                                                       AS attempted_value_inr
    FROM upi_transactions
    WHERE txn_type = 'P2M'
    GROUP BY merchant_category,
             EXTRACT(YEAR FROM txn_date) * 100 + EXTRACT(MONTH FROM txn_date)
),
with_mom AS (
    SELECT
        c.*,
        LAG(gtv_inr) OVER (PARTITION BY merchant_category ORDER BY txn_month) AS prev_gtv_inr
    FROM cat_month c
),
cat_summary AS (
    SELECT
        merchant_category,
        SUM(txn_cnt)                                                          AS txn_cnt,
        SUM(success_cnt)                                                      AS success_cnt,
        SUM(gtv_inr)                                                          AS gtv_inr,
        SUM(rupay_cc_cnt)                                                     AS rupay_cc_cnt,
        SUM(attempted_value_inr)                                              AS attempted_value_inr,
        AVG(100.0 * (gtv_inr - prev_gtv_inr) / NULLIF(prev_gtv_inr, 0))       AS avg_mom_gtv_growth_pct
    FROM with_mom
    GROUP BY merchant_category
),
scored AS (
    SELECT
        s.*,
        100.0 * success_cnt / txn_cnt                                         AS success_rate_pct,
        100.0 * SUM(success_cnt) OVER () / SUM(txn_cnt) OVER ()               AS p2m_success_rate_pct
    FROM cat_summary s
)
SELECT
    merchant_category,
    txn_cnt,
    ROUND(gtv_inr, 2)                                                         AS gtv_inr,
    ROUND(100.0 * gtv_inr / SUM(gtv_inr) OVER (), 2)                          AS gtv_share_pct,
    ROUND(attempted_value_inr / txn_cnt, 2)                                   AS ats_inr,
    ROUND(success_rate_pct, 2)                                                AS success_rate_pct,
    ROUND(success_rate_pct - p2m_success_rate_pct, 2)                         AS vs_p2m_avg_pp,
    ROUND(100.0 * rupay_cc_cnt / txn_cnt, 2)                                  AS rupay_cc_share_pct,
    ROUND(avg_mom_gtv_growth_pct, 2)                                          AS avg_mom_gtv_growth_pct,
    CASE
        WHEN success_rate_pct <  p2m_success_rate_pct - 0.5 THEN 'FIX - below P2M avg'
        WHEN success_rate_pct >= p2m_success_rate_pct + 0.5 THEN 'STRONG'
        ELSE 'ON PAR'
    END                                                                       AS performance_tier,
    RANK() OVER (ORDER BY gtv_inr DESC)                                       AS gtv_rank
FROM scored
ORDER BY gtv_rank;
