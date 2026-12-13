-- 05  Revenue, churn and retention.
--     Run each query (R01...) on its own.
--
-- Definitions:
--   Paying user (month)  = had an active paid subscription at the start of the month.
--   Monthly churn        = subscriptions cancelled during the month / active at the start of the month
--                          (monthly plans only; annual plans pay once a year).
--   Active user (period) = edited, created, published or shared a portfolio in the period
--                          (just opening the app does not count).

-- R01  Revenue collected per month, by currency
SELECT date_trunc('month', payment_ts)::date AS month,
       currency,
       count(*)                              AS payments,
       count(DISTINCT user_id)               AS paying_users,
       sum(amount)                           AS revenue
FROM clean.payments
GROUP BY 1, 2
ORDER BY 2, 1;

-- R02  Monthly-plan churn by currency
--      active = started before the month and not cancelled before it starts
WITH months AS (
    SELECT generate_series('2026-08-01'::date, '2026-11-01'::date, interval '1 month')::date AS m
)
SELECT m AS month, s.currency,
       count(*) FILTER (WHERE s.start_ts < m AND (s.cancel_ts IS NULL OR s.cancel_ts >= m))   AS active_at_start,
       count(*) FILTER (WHERE s.start_ts < m AND s.cancel_ts >= m
                          AND s.cancel_ts < m + interval '1 month')                          AS cancelled_in_month,
       round(100.0 * count(*) FILTER (WHERE s.start_ts < m AND s.cancel_ts >= m
                                         AND s.cancel_ts < m + interval '1 month')
             / nullif(count(*) FILTER (WHERE s.start_ts < m AND (s.cancel_ts IS NULL OR s.cancel_ts >= m)), 0), 1)
                                                                                             AS churn_pct
FROM months
CROSS JOIN clean.subscriptions s
WHERE s.plan = 'pro_monthly'
GROUP BY m, s.currency
ORDER BY s.currency, m;

-- R03  New paying users per month, India (INR) vs everyone else (USD)
SELECT date_trunc('month', start_ts)::date AS month,
       count(*) FILTER (WHERE currency = 'INR') AS new_india,
       count(*) FILTER (WHERE currency = 'USD') AS new_other
FROM clean.subscriptions
GROUP BY 1
ORDER BY 1;

-- R04  Paid conversion: % of users who published (by publish month) and then paid, India vs others
SELECT date_trunc('month', f.t_published)::date                           AS publish_month,
       round(100.0 * count(f.t_paid) FILTER (WHERE f.country = 'India')
             / nullif(count(*) FILTER (WHERE f.country = 'India'), 0), 1)     AS india_pct_paid,
       round(100.0 * count(f.t_paid) FILTER (WHERE f.country <> 'India')
             / nullif(count(*) FILTER (WHERE f.country <> 'India'), 0), 1)    AS others_pct_paid,
       count(*) FILTER (WHERE f.country = 'India')                             AS india_publishers,
       count(*) FILTER (WHERE f.country <> 'India')                            AS other_publishers
FROM metrics.user_funnel f
WHERE f.t_published IS NOT NULL
  AND f.t_published < '2026-11-01'          -- give everyone at least a month to decide
GROUP BY 1
ORDER BY 1;

-- R05  Weekly retention after publishing, by sign-up month
--      Week n = days 7n to 7n+6 after the first publish. A user only counts towards
--      week n if the data covers that whole week for them (no penalty for recent users).
DROP TABLE IF EXISTS metrics.user_activity;
CREATE TABLE metrics.user_activity AS
SELECT DISTINCT e.user_id, e.event_ts::date AS active_day
FROM clean.events e
WHERE e.event_name IN ('portfolio_created', 'portfolio_published', 'portfolio_edited', 'portfolio_shared');
CREATE INDEX ON metrics.user_activity (user_id, active_day);
ANALYZE metrics.user_activity;

WITH base AS (
    SELECT user_id, signup_month, t_published
    FROM metrics.user_funnel
    WHERE t_published IS NOT NULL
),
weeks AS (SELECT unnest(ARRAY[1, 2, 4, 8]) AS n),
cell AS (
    SELECT b.signup_month, w.n, b.user_id,
           EXISTS (SELECT 1 FROM metrics.user_activity a
                   WHERE a.user_id = b.user_id
                     AND a.active_day >= (b.t_published + make_interval(days => 7 * w.n))::date
                     AND a.active_day <  (b.t_published + make_interval(days => 7 * w.n + 7))::date) AS active
    FROM base b CROSS JOIN weeks w
    WHERE b.t_published + make_interval(days => 7 * w.n + 7) <= timestamp '2026-12-01'
)
SELECT signup_month,
       round(100.0 * avg(active::int) FILTER (WHERE n = 1), 1) AS wk1,
       round(100.0 * avg(active::int) FILTER (WHERE n = 2), 1) AS wk2,
       round(100.0 * avg(active::int) FILTER (WHERE n = 4), 1) AS wk4,
       round(100.0 * avg(active::int) FILTER (WHERE n = 8), 1) AS wk8,
       count(*) FILTER (WHERE n = 1)                            AS users_in_wk1
FROM cell
GROUP BY signup_month
ORDER BY signup_month;

-- R06  Week-4 retention by first-touch channel (users whose week 4 is fully inside the data)
WITH base AS (
    SELECT user_id, first_touch_channel, t_published
    FROM metrics.user_funnel
    WHERE t_published IS NOT NULL
      AND t_published + interval '35 days' <= timestamp '2026-12-01'
)
SELECT b.first_touch_channel,
       count(*)                                                        AS publishers,
       round(100.0 * avg((EXISTS (SELECT 1 FROM metrics.user_activity a
                                  WHERE a.user_id = b.user_id
                                    AND a.active_day >= (b.t_published + interval '28 days')::date
                                    AND a.active_day <  (b.t_published + interval '35 days')::date))::int), 1)
                                                                       AS pct_active_week4
FROM base b
GROUP BY b.first_touch_channel
ORDER BY pct_active_week4 DESC;

-- R07  Monthly active users (MAU), average daily active users (DAU) and DAU/MAU
WITH d AS (
    SELECT active_day, count(DISTINCT user_id) AS dau
    FROM metrics.user_activity GROUP BY 1
),
m AS (
    SELECT date_trunc('month', active_day)::date AS month, count(DISTINCT user_id) AS mau
    FROM metrics.user_activity GROUP BY 1
)
SELECT m.month, m.mau,
       round(avg(d.dau))                     AS avg_dau,
       round(100.0 * avg(d.dau) / m.mau, 1)  AS dau_mau_pct
FROM m
JOIN d ON date_trunc('month', d.active_day)::date = m.month
GROUP BY m.month, m.mau
ORDER BY m.month;

-- R08  Portfolios per user (users with at least one portfolio)
SELECT portfolios_per_user, count(*) AS users
FROM (SELECT user_id, count(*) AS portfolios_per_user FROM clean.portfolios GROUP BY user_id) t
GROUP BY 1
ORDER BY 1;
