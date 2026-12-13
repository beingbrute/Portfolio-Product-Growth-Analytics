-- 06  Marketing: campaign performance, CAC, payback, attribution, email A/B test
--     Database: foliomate. Run 03_clean.sql and 04_funnel.sql first.
--     Run each query on its own (highlight it, then F5).
--
--     Notes:
--     - Spend exists only for paid LinkedIn ads, paid social ads and email sending.
--       Organic search, referral and direct have no spend, so no CAC.
--     - Revenue is in two currencies. To compare with spend (USD) the INR amounts
--       are converted at a fixed planning rate of 88 INR = 1 USD (an assumption;
--       change it in the CTE if needed).
--     - "Monthly value" of a subscription = the monthly price, or the annual
--       price / 12, at the price the user first paid.


-- M00  Reconciliation: sign-ups in the campaign table vs users table.
--      Each campaign's daily sign-up total must equal the users credited to it.
SELECT c.campaign_id,
       c.signups_in_campaign_table,
       u.users_with_campaign,
       c.signups_in_campaign_table - u.users_with_campaign AS difference
FROM (SELECT campaign_id, sum(signups_first_touch) AS signups_in_campaign_table
      FROM clean.campaigns_daily GROUP BY 1) c
LEFT JOIN (SELECT first_touch_campaign AS campaign_id, count(*) AS users_with_campaign
           FROM clean.users WHERE first_touch_campaign <> '' GROUP BY 1) u USING (campaign_id)
ORDER BY 1;


-- M01  Campaign performance: top of the funnel
SELECT channel, campaign_id,
       min(date) AS live_from, max(date) AS live_to,
       round(sum(spend_usd), 0)                                        AS spend_usd,
       sum(impressions)                                                AS impressions,
       sum(clicks)                                                     AS clicks,
       round(100.0 * sum(clicks) / nullif(sum(impressions), 0), 2)     AS ctr_pct,
       round(sum(spend_usd) / nullif(sum(clicks), 0), 2)               AS cost_per_click,
       sum(signups_first_touch)                                        AS signups,
       round(100.0 * sum(signups_first_touch) / nullif(sum(clicks), 0), 1) AS click_to_signup_pct,
       round(sum(spend_usd) / nullif(sum(signups_first_touch), 0), 2)  AS cost_per_signup
FROM clean.campaigns_daily
GROUP BY 1, 2
ORDER BY 1, 2;


-- M02  Campaign full funnel: sign-up -> published -> paid, and CAC
WITH spend AS (
    SELECT campaign_id, sum(spend_usd) AS spend_usd
    FROM clean.campaigns_daily GROUP BY 1
), users AS (
    SELECT u.first_touch_campaign AS campaign_id,
           count(*)               AS signups,
           count(f.t_published)   AS published,
           count(f.t_paid)        AS paid
    FROM clean.users u JOIN metrics.user_funnel f USING (user_id)
    WHERE u.first_touch_campaign <> ''
    GROUP BY 1
)
SELECT campaign_id, round(spend_usd, 0) AS spend_usd, signups, published, paid,
       round(100.0 * published / signups, 1)        AS published_pct,
       round(100.0 * paid / nullif(published, 0), 1) AS paid_pct_of_published,
       round(spend_usd / nullif(published, 0), 2)   AS cost_per_publisher,
       round(spend_usd / nullif(paid, 0), 2)        AS cac_usd
FROM users JOIN spend USING (campaign_id)
ORDER BY cac_usd;


-- M03  CAC and payback by channel (paid channels only)
--      payback_months = CAC / average monthly value of that channel's paying users
WITH fx AS (SELECT 88.0 AS inr_per_usd),
first_pay AS (
    SELECT DISTINCT ON (p.subscription_id)
           p.subscription_id, p.user_id, s.plan, p.amount, p.currency
    FROM clean.payments p JOIN clean.subscriptions s USING (subscription_id)
    ORDER BY p.subscription_id, p.payment_ts
), value AS (
    SELECT fp.user_id,
           (CASE WHEN fp.plan = 'pro_annual' THEN fp.amount / 12 ELSE fp.amount END)
           / CASE WHEN fp.currency = 'INR' THEN (SELECT inr_per_usd FROM fx) ELSE 1 END AS monthly_value_usd
    FROM first_pay fp
), spend AS (
    SELECT channel, sum(spend_usd) AS spend_usd FROM clean.campaigns_daily GROUP BY 1
), ch AS (
    SELECT f.first_touch_channel AS channel,
           count(*)               AS signups,
           count(f.t_paid)        AS paid,
           avg(v.monthly_value_usd) AS avg_monthly_value_usd
    FROM metrics.user_funnel f LEFT JOIN value v USING (user_id)
    GROUP BY 1
)
SELECT ch.channel, round(s.spend_usd, 0) AS spend_usd, ch.signups, ch.paid,
       round(s.spend_usd / ch.signups, 2)                 AS cost_per_signup,
       round(s.spend_usd / nullif(ch.paid, 0), 2)         AS cac_usd,
       round(ch.avg_monthly_value_usd, 2)                 AS avg_monthly_value_usd,
       round(s.spend_usd / nullif(ch.paid, 0) / ch.avg_monthly_value_usd, 1) AS payback_months
FROM ch LEFT JOIN spend s USING (channel)
ORDER BY payback_months NULLS LAST;


-- M04  CAC by sign-up month and channel (is a channel getting more expensive?)
--      Counts only users who paid within 30 days of signing up, and only sign-ups
--      up to 31 Oct, so every month has had the same 30 days to convert.
--      (Without this, November looks worse just because it has had less time.)
WITH spend AS (
    SELECT date_trunc('month', date)::date AS month, channel, sum(spend_usd) AS spend_usd
    FROM clean.campaigns_daily GROUP BY 1, 2
), paid AS (
    SELECT signup_month AS month, first_touch_channel AS channel,
           count(*) AS signups,
           count(*) FILTER (WHERE t_paid <= signup_ts + interval '30 days') AS paid_30d
    FROM metrics.user_funnel
    WHERE first_touch_channel IN ('linkedin', 'social', 'email')
      AND signup_ts < '2026-11-01'
    GROUP BY 1, 2
)
SELECT month, channel, round(spend_usd, 0) AS spend_usd, signups, paid_30d,
       round(spend_usd / signups, 2)              AS cost_per_signup,
       round(spend_usd / nullif(paid_30d, 0), 0)  AS cac_30d_usd
FROM spend JOIN paid USING (month, channel)
ORDER BY channel, month;


-- M05  Email funnel by campaign: sent -> opened -> clicked -> signed up
SELECT campaign_id,
       sum(emails_sent)   AS sent,
       sum(emails_opened) AS opened,
       sum(email_clicks)  AS clicked,
       sum(signups_first_touch) AS signups,
       round(100.0 * sum(emails_opened) / nullif(sum(emails_sent), 0), 1)   AS open_rate_pct,
       round(100.0 * sum(email_clicks) / nullif(sum(emails_opened), 0), 1)  AS click_to_open_pct,
       round(100.0 * sum(signups_first_touch) / nullif(sum(emails_sent), 0), 2) AS signups_per_100_sent
FROM clean.campaigns_daily
WHERE channel = 'email'
GROUP BY 1
ORDER BY 1;


-- M06  Attribution: first touch vs last touch
--      Same users, credited to a channel two different ways.
WITH f AS (
    SELECT u.first_touch_channel AS channel, count(*) AS signups, count(uf.t_paid) AS paid
    FROM clean.users u JOIN metrics.user_funnel uf USING (user_id) GROUP BY 1
), l AS (
    SELECT u.last_touch_channel AS channel, count(*) AS signups, count(uf.t_paid) AS paid
    FROM clean.users u JOIN metrics.user_funnel uf USING (user_id) GROUP BY 1
)
SELECT channel,
       f.signups AS signups_first_touch, l.signups AS signups_last_touch,
       f.paid    AS paid_first_touch,    l.paid    AS paid_last_touch,
       l.paid - f.paid AS paid_change
FROM f JOIN l USING (channel)
ORDER BY channel;


-- M07  How often first and last touch differ
SELECT count(*) AS users,
       count(*) FILTER (WHERE first_touch_channel <> last_touch_channel) AS different_channel,
       round(100.0 * count(*) FILTER (WHERE first_touch_channel <> last_touch_channel) / count(*), 1) AS pct_different
FROM clean.users;


-- M08  Email subject-line A/B test, 20 Oct 2026: raw rates per variant
--      (significance and sample size are worked out in notebooks/02_marketing_ab_test.ipynb)
SELECT variant, subject_line, emails_delivered, opens, clicks, signups,
       round(100.0 * opens   / emails_delivered, 2) AS open_rate_pct,
       round(100.0 * clicks  / emails_delivered, 2) AS click_rate_pct,
       round(100.0 * signups / emails_delivered, 2) AS signup_rate_pct
FROM clean.email_ab_test
ORDER BY variant;
