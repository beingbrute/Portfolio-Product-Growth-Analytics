-- 02  Data-quality checks on the raw tables.
--     Run each check on its own (select it, then F5 in pgAdmin) and record
--     what you find in the notebook BEFORE cleaning anything.

-- DQ01  Row counts and date range per table
SELECT 'users' AS tbl, count(*) AS n_rows, min(signup_ts) AS first_ts, max(signup_ts) AS last_ts FROM raw.users
UNION ALL SELECT 'events', count(*), min(event_ts), max(event_ts) FROM raw.events
UNION ALL SELECT 'portfolios', count(*), min(created_ts), max(created_ts) FROM raw.portfolios
UNION ALL SELECT 'subscriptions', count(*), min(start_ts), max(start_ts) FROM raw.subscriptions
UNION ALL SELECT 'payments', count(*), min(payment_ts), max(payment_ts) FROM raw.payments;

-- DQ02  Duplicate keys (should all be 0)
SELECT 'users.user_id' AS key, count(*) - count(DISTINCT user_id) AS duplicates FROM raw.users
UNION ALL SELECT 'events.event_id', count(*) - count(DISTINCT event_id) FROM raw.events
UNION ALL SELECT 'portfolios.portfolio_id', count(*) - count(DISTINCT portfolio_id) FROM raw.portfolios
UNION ALL SELECT 'subscriptions.subscription_id', count(*) - count(DISTINCT subscription_id) FROM raw.subscriptions
UNION ALL SELECT 'payments.payment_id', count(*) - count(DISTINCT payment_id) FROM raw.payments;

-- DQ03  Duplicate events: same user, same event name, same timestamp, different event_id
SELECT platform, event_name, count(*) AS extra_rows
FROM (
    SELECT platform, event_name,
           row_number() OVER (PARTITION BY user_id, event_name, event_ts ORDER BY event_id) AS rn
    FROM raw.events
) t
WHERE rn > 1
GROUP BY platform, event_name
ORDER BY extra_rows DESC;

-- DQ04  Missing values in key event columns
SELECT count(*) FILTER (WHERE user_id IS NULL)    AS missing_user,
       count(*) FILTER (WHERE event_ts IS NULL)   AS missing_ts,
       count(*) FILTER (WHERE event_name IS NULL) AS missing_name,
       count(*) FILTER (WHERE platform IS NULL)   AS missing_platform,
       round(100.0 * count(*) FILTER (WHERE platform IS NULL) / count(*), 2) AS pct_missing_platform
FROM raw.events;

-- DQ05  Allowed values: anything unexpected?
SELECT 'platform' AS col, coalesce(platform, '(null)') AS value, count(*) FROM raw.events GROUP BY 2
UNION ALL SELECT 'signup_platform', signup_platform, count(*) FROM raw.users GROUP BY 2
UNION ALL SELECT 'first_touch_channel', first_touch_channel, count(*) FROM raw.users GROUP BY 2
UNION ALL SELECT 'country', country, count(*) FROM raw.users GROUP BY 2
ORDER BY 1, 3 DESC;

-- DQ06  Referential integrity: events, portfolios, subscriptions for users that don't exist
SELECT 'events without user' AS check_name, count(*) FROM raw.events e
    WHERE NOT EXISTS (SELECT 1 FROM raw.users u WHERE u.user_id = e.user_id)
UNION ALL SELECT 'portfolios without user', count(*) FROM raw.portfolios p
    WHERE NOT EXISTS (SELECT 1 FROM raw.users u WHERE u.user_id = p.user_id)
UNION ALL SELECT 'payments without subscription', count(*) FROM raw.payments p
    WHERE NOT EXISTS (SELECT 1 FROM raw.subscriptions s WHERE s.subscription_id = p.subscription_id)
UNION ALL SELECT 'users without sign_up event', count(*) FROM raw.users u
    WHERE NOT EXISTS (SELECT 1 FROM raw.events e WHERE e.user_id = u.user_id AND e.event_name = 'sign_up');

-- DQ07  Event order: events timestamped before the user's sign-up
SELECT e.platform, e.event_name, count(*) AS events_before_signup,
       min(e.event_ts - u.signup_ts) AS earliest_gap, max(e.event_ts - u.signup_ts) AS latest_gap
FROM raw.events e
JOIN raw.users u USING (user_id)
WHERE e.event_ts < u.signup_ts
GROUP BY e.platform, e.event_name
ORDER BY events_before_signup DESC;

-- DQ08  Busiest sign-up days compared with the average day
WITH d AS (
    SELECT signup_ts::date AS day, count(*) AS signups FROM raw.users GROUP BY 1
)
SELECT day, signups, round(avg(signups) OVER (), 1) AS avg_day
FROM d
ORDER BY signups DESC
LIMIT 10;

-- DQ09  Accounts that look like testing: all funnel steps done within 10 minutes of sign-up
WITH f AS (
    SELECT user_id,
           min(event_ts) FILTER (WHERE event_name = 'sign_up')             AS t_signup,
           min(event_ts) FILTER (WHERE event_name = 'portfolio_published') AS t_publish,
           count(*) FILTER (WHERE event_name = 'portfolio_shared')         AS shares
    FROM raw.events GROUP BY user_id
)
SELECT u.user_id, u.signup_ts, u.country, u.signup_platform, u.first_touch_channel,
       f.t_publish - f.t_signup AS signup_to_publish, f.shares
FROM f JOIN raw.users u USING (user_id)
WHERE f.t_publish - f.t_signup < interval '10 minutes'
ORDER BY signup_to_publish
LIMIT 50;

-- DQ10  Payments: amounts by currency and plan (any odd values?)
SELECT s.currency, s.plan, p.amount, count(*) AS payments
FROM raw.payments p JOIN raw.subscriptions s USING (subscription_id)
GROUP BY 1, 2, 3
ORDER BY 1, 2, 3;


-- DQ11  India monthly plan: price paid by month (follow-up to DQ10)
SELECT date_trunc('month', p.payment_ts)::date AS month,
       p.amount, count(*) AS payments
FROM raw.payments p
JOIN raw.subscriptions s USING (subscription_id)
WHERE s.currency = 'INR' AND s.plan = 'pro_monthly'
GROUP BY 1, 2
ORDER BY 1, 2;
