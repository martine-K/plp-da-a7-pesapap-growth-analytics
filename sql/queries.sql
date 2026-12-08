-- PesaPap growth analytics: every query used in pesapap_analysis.ipynb.
-- Each block starts with "-- [id]" followed by the business question it answers.
-- Tables: users(user_id PK), transactions(txn_id PK, user_id FK -> users),
--         experiment(user_id PK/FK -> users).

-- [validation]
-- Business question: Can we trust the dates? How many transactions are dated BEFORE the
-- user signed up (impossible in real life), how many users and how much value are affected?
SELECT
    COUNT(*)                                                        AS total_txns,
    SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END)     AS txns_before_signup,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN 1 ELSE 0 END) / COUNT(*), 1)
                                                                    AS pct_txns_before_signup,
    COUNT(DISTINCT CASE WHEN t.txn_date < u.signup_date THEN t.user_id END)
                                                                    AS users_affected,
    ROUND(100.0 * SUM(CASE WHEN t.txn_date < u.signup_date THEN t.amount ELSE 0 END)
          / SUM(t.amount), 1)                                       AS pct_value_before_signup
FROM transactions AS t
JOIN users        AS u ON u.user_id = t.user_id;

-- [view_valid_txns]
-- Business question (setup): Which transactions are valid for behaviour analysis?
-- Handling: keep only transactions on or after the user's signup date.
CREATE VIEW valid_txns AS
SELECT t.*
FROM transactions AS t
JOIN users        AS u ON u.user_id = t.user_id
WHERE t.txn_date >= u.signup_date;

-- [a]
-- Business question (a): How many users signed up each month, and how does it split by channel?
SELECT
    STRFTIME('%Y-%m', signup_date)                                      AS signup_month,
    COUNT(*)                                                            AS signups,
    SUM(CASE WHEN acquisition_channel = 'Referral' THEN 1 ELSE 0 END)   AS referral,
    SUM(CASE WHEN acquisition_channel = 'Social'   THEN 1 ELSE 0 END)   AS social,
    SUM(CASE WHEN acquisition_channel = 'Agent'    THEN 1 ELSE 0 END)   AS agent,
    SUM(CASE WHEN acquisition_channel = 'Search'   THEN 1 ELSE 0 END)   AS search
FROM users
GROUP BY signup_month
ORDER BY signup_month;

-- [b]
-- Business question (b): Which products drive payment volume (TPV) and what is their share?
SELECT
    v.product,
    COUNT(*)                                            AS txns,
    ROUND(SUM(v.amount))                                AS tpv_kes,
    ROUND(AVG(v.amount))                                AS avg_txn_value_kes,
    ROUND(100.0 * SUM(v.amount) /
          (SELECT SUM(amount) FROM valid_txns), 1)      AS pct_of_tpv
FROM valid_txns AS v
GROUP BY v.product
ORDER BY tpv_kes DESC;

-- [c]
-- Business question (c): Which counties generate the most volume, and how much per active user?
SELECT
    u.county,
    COUNT(DISTINCT v.user_id)                           AS active_users,
    COUNT(*)                                            AS txns,
    ROUND(SUM(v.amount))                                AS tpv_kes,
    ROUND(SUM(v.amount) / COUNT(DISTINCT v.user_id))    AS tpv_per_active_user_kes
FROM valid_txns AS v
JOIN users      AS u ON u.user_id = v.user_id
GROUP BY u.county
ORDER BY tpv_kes DESC;

-- [d]
-- Business question (d): Which acquisition channel activates the most users (>= 1 valid txn)?
-- LEFT JOIN keeps users with no transactions in the denominator.
SELECT
    u.acquisition_channel,
    COUNT(DISTINCT u.user_id)                                   AS signups,
    COUNT(DISTINCT v.user_id)                                   AS activated_users,
    ROUND(100.0 * COUNT(DISTINCT v.user_id)
          / COUNT(DISTINCT u.user_id), 1)                       AS activation_rate_pct
FROM users           AS u
LEFT JOIN valid_txns AS v ON v.user_id = u.user_id
GROUP BY u.acquisition_channel
ORDER BY activation_rate_pct DESC;

-- [e]
-- Business question (e): Who are the 10 highest-value users, and where do they come from?
SELECT
    v.user_id,
    u.county,
    u.acquisition_channel,
    COUNT(*)                AS txns,
    ROUND(SUM(v.amount))    AS tpv_kes
FROM valid_txns AS v
JOIN users      AS u ON u.user_id = v.user_id
GROUP BY v.user_id, u.county, u.acquisition_channel
ORDER BY tpv_kes DESC
LIMIT 10;

-- [f]
-- Business question (f): How many registered users never transacted after signing up, by county?
SELECT
    u.county,
    COUNT(*)                                        AS inactive_users,
    ROUND(100.0 * COUNT(*) /
          (SELECT COUNT(*) FROM users u2 WHERE u2.county = u.county), 1)
                                                    AS pct_of_county_signups
FROM users           AS u
LEFT JOIN valid_txns AS v ON v.user_id = u.user_id
WHERE v.txn_id IS NULL
GROUP BY u.county
ORDER BY inactive_users DESC;

-- [g]
-- Business question (g): How is monthly payment volume (TPV) trending, month on month?
-- Uses a CTE, LAG and CASE WHEN. Jan (data starts 15th) and Jun (data ends 13th) are partial.
WITH monthly AS (
    SELECT
        STRFTIME('%Y-%m', txn_date)     AS txn_month,
        COUNT(*)                        AS txns,
        COUNT(DISTINCT user_id)         AS active_users,
        ROUND(SUM(amount))              AS tpv_kes
    FROM valid_txns
    GROUP BY txn_month
),
with_prev AS (
    SELECT
        txn_month, txns, active_users, tpv_kes,
        LAG(tpv_kes) OVER (ORDER BY txn_month) AS prev_tpv_kes
    FROM monthly
)
SELECT
    txn_month,
    txns,
    active_users,
    tpv_kes,
    prev_tpv_kes,
    ROUND(100.0 * (tpv_kes - prev_tpv_kes) / prev_tpv_kes, 1)   AS mom_growth_pct,
    CASE
        WHEN prev_tpv_kes IS NULL           THEN 'first month'
        WHEN tpv_kes > prev_tpv_kes         THEN 'growing'
        WHEN tpv_kes < prev_tpv_kes         THEN 'declining'
        ELSE 'flat'
    END                                                          AS trend,
    CASE WHEN txn_month IN ('2026-01', '2026-06') THEN 'partial month' ELSE 'full month' END
                                                                 AS month_status
FROM with_prev
ORDER BY txn_month;

-- [h]
-- Business question (h): How quickly do users come back? Distribution of days between
-- consecutive transactions per user. Uses a CTE, LAG and CASE WHEN.
WITH ordered AS (
    SELECT
        user_id,
        txn_date,
        LAG(txn_date) OVER (PARTITION BY user_id ORDER BY txn_date, txn_id) AS prev_txn_date
    FROM valid_txns
),
gaps AS (
    SELECT
        user_id,
        CASE WHEN prev_txn_date IS NULL THEN NULL
             ELSE JULIANDAY(txn_date) - JULIANDAY(prev_txn_date) END        AS days_since_prev
    FROM ordered
)
SELECT
    CASE
        WHEN days_since_prev IS NULL  THEN '0 first transaction'
        WHEN days_since_prev <= 7     THEN '1 within 7 days'
        WHEN days_since_prev <= 30    THEN '2 8-30 days'
        ELSE                               '3 more than 30 days'
    END                                                                     AS return_speed,
    COUNT(*)                                                                AS txns,
    ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM valid_txns), 1)          AS pct_of_txns,
    ROUND(AVG(days_since_prev), 1)                                          AS avg_gap_days
FROM gaps
GROUP BY return_speed
ORDER BY return_speed;
