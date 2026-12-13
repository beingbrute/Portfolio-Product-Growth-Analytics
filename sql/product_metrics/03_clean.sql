-- 03  Clean layer: one fix per data-quality finding from 02.
--     Nothing in raw is changed. Every fix is counted in clean.cleaning_log.

DROP SCHEMA IF EXISTS clean CASCADE;
CREATE SCHEMA clean;

-- Fix 4: QA / test accounts (U900000-U900029, signed up 9-10 Sep in a scripted
-- pattern: 14 minutes apart, identical 2m40s to publish, 2 shares each)
CREATE TABLE clean.excluded_users AS
SELECT user_id, 'QA test account' AS reason
FROM raw.users
WHERE user_id ~ '^U9[0-9]{5}$';

CREATE TABLE clean.users AS
SELECT u.*
FROM raw.users u
WHERE u.user_id NOT IN (SELECT user_id FROM clean.excluded_users);

-- Events: drop excluded users, remove duplicates, fill platform, fix clock errors
CREATE TABLE clean.events AS
WITH dedup AS (                       -- Fix 2: keep one copy per user + event + timestamp
    SELECT e.*,
           row_number() OVER (PARTITION BY e.user_id, e.event_name, e.event_ts
                              ORDER BY e.event_id) AS rn
    FROM raw.events e
    WHERE e.user_id IN (SELECT user_id FROM clean.users)
)
SELECT d.event_id,
       d.user_id,
       greatest(d.event_ts, u.signup_ts)                AS event_ts,        -- Fix 1
       d.event_ts < u.signup_ts                          AS ts_corrected,
       d.event_name,
       coalesce(d.platform, u.signup_platform)           AS platform,        -- Fix 3
       d.platform IS NULL                                AS platform_filled,
       nullif(d.template, '')                            AS template,
       nullif(d.portfolio_id, '')                        AS portfolio_id
FROM dedup d
JOIN clean.users u USING (user_id)
WHERE d.rn = 1;

CREATE TABLE clean.portfolios AS
SELECT * FROM raw.portfolios
WHERE user_id IN (SELECT user_id FROM clean.users);

CREATE TABLE clean.subscriptions AS
SELECT * FROM raw.subscriptions
WHERE user_id IN (SELECT user_id FROM clean.users);

CREATE TABLE clean.payments AS
SELECT * FROM raw.payments
WHERE user_id IN (SELECT user_id FROM clean.users);

CREATE TABLE clean.campaigns_daily AS SELECT * FROM raw.campaigns_daily;
CREATE TABLE clean.email_ab_test   AS SELECT * FROM raw.email_ab_test;

-- Cleaning log: what each fix did
CREATE TABLE clean.cleaning_log AS
SELECT 1 AS step, 'Excluded QA test accounts' AS fix,
       (SELECT count(*) FROM clean.excluded_users) AS rows_affected
UNION ALL
SELECT 2, 'Events removed with the QA accounts',
       (SELECT count(*) FROM raw.events WHERE user_id IN (SELECT user_id FROM clean.excluded_users))
UNION ALL
SELECT 3, 'Duplicate events removed (same user, event, timestamp)',
       (SELECT count(*) FROM raw.events WHERE user_id IN (SELECT user_id FROM clean.users))
       - (SELECT count(*) FROM clean.events)
UNION ALL
SELECT 4, 'Events with missing platform filled from sign-up platform',
       (SELECT count(*) FROM clean.events WHERE platform_filled)
UNION ALL
SELECT 5, 'Events timestamped before sign-up, set to sign-up time',
       (SELECT count(*) FROM clean.events WHERE ts_corrected);

-- Indexes for the metric queries
CREATE INDEX ON clean.events (user_id, event_name, event_ts);
CREATE INDEX ON clean.events (event_name, event_ts);
CREATE INDEX ON clean.users (user_id);
ANALYZE clean.events;
ANALYZE clean.users;

-- Reconciliation: raw vs clean
SELECT 'users'  AS tbl, (SELECT count(*) FROM raw.users)  AS raw_rows, (SELECT count(*) FROM clean.users)  AS clean_rows
UNION ALL SELECT 'events', (SELECT count(*) FROM raw.events), (SELECT count(*) FROM clean.events)
UNION ALL SELECT 'portfolios', (SELECT count(*) FROM raw.portfolios), (SELECT count(*) FROM clean.portfolios)
UNION ALL SELECT 'subscriptions', (SELECT count(*) FROM raw.subscriptions), (SELECT count(*) FROM clean.subscriptions)
UNION ALL SELECT 'payments', (SELECT count(*) FROM raw.payments), (SELECT count(*) FROM clean.payments);
