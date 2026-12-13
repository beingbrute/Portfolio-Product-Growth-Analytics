-- 07  Small summary tables for the Looker Studio dashboard (Module H).
--     Run after 03, 04 and 05. Then run src/export_dashboard.py to write them to dashboard/data/.
--     Every table is daily or weekly so the dashboard can filter by date, platform, country and channel.

DROP SCHEMA IF EXISTS dash CASCADE;
CREATE SCHEMA dash;

-- D1  Sign-up funnel by sign-up day, platform, country group and channel
CREATE TABLE dash.funnel_daily AS
SELECT signup_ts::date                                         AS signup_date,
       signup_platform                                         AS platform,
       CASE WHEN country = 'India' THEN 'India' ELSE 'Other' END AS country_group,
       first_touch_channel                                     AS channel,
       count(*)                                                AS signups,
       count(t_profile)                                        AS profile_completed,
       count(t_template)                                       AS template_selected,
       count(t_created)                                        AS portfolio_created,
       count(t_published)                                      AS published,
       count(t_shared)                                         AS shared,
       count(t_paid)                                           AS paid,
       count(*) FILTER (WHERE full_48h_window)                 AS users_with_48h_window,
       count(*) FILTER (WHERE full_48h_window AND activated_48h) AS activated_48h
FROM metrics.user_funnel
GROUP BY 1, 2, 3, 4;

-- D2  Photo uploads by day and platform
CREATE TABLE dash.uploads_daily AS
SELECT event_ts::date AS event_date,
       platform,
       count(*) FILTER (WHERE event_name = 'photo_upload_started')   AS uploads_started,
       count(*) FILTER (WHERE event_name = 'photo_upload_completed') AS uploads_completed,
       count(*) FILTER (WHERE event_name = 'photo_upload_failed')    AS uploads_failed
FROM clean.events
WHERE event_name LIKE 'photo_upload%'
GROUP BY 1, 2;

-- D3  Marketing by day and campaign, with paying users (first touch) attributed to the sign-up day
CREATE TABLE dash.marketing_daily AS
WITH payers AS (
    SELECT u.first_touch_campaign AS campaign_id, u.signup_ts::date AS d, count(f.t_paid) AS paid
    FROM clean.users u JOIN metrics.user_funnel f USING (user_id)
    WHERE u.first_touch_campaign <> ''
    GROUP BY 1, 2
)
SELECT c.date, c.channel, c.campaign_id,
       c.spend_usd, c.impressions, c.clicks, c.emails_sent, c.emails_opened, c.email_clicks,
       c.signups_first_touch AS signups,
       coalesce(p.paid, 0)   AS paying_users
FROM clean.campaigns_daily c
LEFT JOIN payers p ON p.campaign_id = c.campaign_id AND p.d = c.date;

-- D4  Payments by day, currency and plan, with a USD amount (88 INR = 1 USD, planning rate)
CREATE TABLE dash.revenue_daily AS
SELECT p.payment_ts::date AS payment_date,
       s.currency,
       s.plan,
       count(*)           AS payments,
       sum(p.amount)      AS amount_local,
       round(sum(CASE WHEN s.currency = 'INR' THEN p.amount / 88.0 ELSE p.amount END), 2) AS amount_usd
FROM clean.payments p JOIN clean.subscriptions s USING (subscription_id)
GROUP BY 1, 2, 3;

-- D5  Weekly retention after first publish, by sign-up month and channel
--     week_n 1-8; only users whose week n is fully inside the data are counted.
CREATE TABLE dash.retention_weekly AS
WITH base AS (
    SELECT user_id, signup_month, first_touch_channel AS channel, t_published
    FROM metrics.user_funnel WHERE t_published IS NOT NULL
), weeks AS (SELECT generate_series(1, 8) AS week_n)
SELECT b.signup_month, b.channel, w.week_n,
       count(*) AS users_eligible,
       count(*) FILTER (WHERE EXISTS (
           SELECT 1 FROM metrics.user_activity a
           WHERE a.user_id = b.user_id
             AND a.active_day >= (b.t_published + make_interval(days => 7 * w.week_n))::date
             AND a.active_day <  (b.t_published + make_interval(days => 7 * w.week_n + 7))::date)) AS users_active
FROM base b CROSS JOIN weeks w
WHERE b.t_published + make_interval(days => 7 * w.week_n + 7) <= timestamp '2026-12-01'
GROUP BY 1, 2, 3;

-- Check: row counts and totals that must match earlier results
SELECT 'funnel_daily' AS t, count(*) AS rows, sum(signups) AS check_value FROM dash.funnel_daily        -- 18,084 sign-ups
UNION ALL SELECT 'uploads_daily', count(*), sum(uploads_started) FROM dash.uploads_daily
UNION ALL SELECT 'marketing_daily', count(*), round(sum(spend_usd)) FROM dash.marketing_daily               -- 94,154
UNION ALL SELECT 'revenue_daily', count(*), sum(payments) FROM dash.revenue_daily                           -- 1,973
UNION ALL SELECT 'retention_weekly', count(*), sum(users_eligible) FILTER (WHERE week_n = 1) FROM dash.retention_weekly;
