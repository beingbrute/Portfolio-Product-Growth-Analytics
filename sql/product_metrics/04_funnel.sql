-- 04  Funnel and activation.
--     Part A builds one row per user with the first time they reached each step.
--     Part B: run each query (F01...) on its own and look for where users drop off.
--
-- Definitions (also in the notebook):
--   Activated = published a first portfolio within 48 hours of sign-up.
--   Step conversion = users reaching a step / users reaching the previous step.

-- ---------------------------------------------------------------- Part A
DROP SCHEMA IF EXISTS metrics CASCADE;
CREATE SCHEMA metrics;

CREATE TABLE metrics.user_funnel AS
SELECT u.user_id,
       u.signup_ts,
       date_trunc('month', u.signup_ts)::date                              AS signup_month,
       u.country,
       u.signup_platform,
       u.first_touch_channel,
       min(e.event_ts) FILTER (WHERE e.event_name = 'profile_completed')     AS t_profile,
       min(e.event_ts) FILTER (WHERE e.event_name = 'template_selected')     AS t_template,
       min(e.event_ts) FILTER (WHERE e.event_name = 'portfolio_created')     AS t_created,
       min(e.event_ts) FILTER (WHERE e.event_name = 'portfolio_published')   AS t_published,
       min(e.event_ts) FILTER (WHERE e.event_name = 'portfolio_shared')      AS t_shared,
       min(e.event_ts) FILTER (WHERE e.event_name = 'subscription_started')  AS t_paid,
       (array_agg(e.template ORDER BY e.event_ts)
            FILTER (WHERE e.event_name = 'template_selected'))[1]            AS first_template
FROM clean.users u
LEFT JOIN clean.events e USING (user_id)
GROUP BY u.user_id, u.signup_ts, u.country, u.signup_platform, u.first_touch_channel;

ALTER TABLE metrics.user_funnel
    ADD COLUMN activated_48h boolean;
UPDATE metrics.user_funnel
SET activated_48h = coalesce(t_published <= signup_ts + interval '48 hours', false);

-- Users who signed up in the last 2 days of data can't have had 48 hours yet.
ALTER TABLE metrics.user_funnel ADD COLUMN full_48h_window boolean;
UPDATE metrics.user_funnel
SET full_48h_window = signup_ts <= timestamp '2026-12-01' - interval '48 hours';

-- ---------------------------------------------------------------- Part B

-- F01  Overall funnel (users reaching each step, and step-to-step conversion)
WITH s AS (
    SELECT count(*)                       AS signed_up,
           count(t_profile)               AS profile_completed,
           count(t_template)              AS template_selected,
           count(t_created)               AS portfolio_created,
           count(t_published)             AS portfolio_published,
           count(t_shared)                AS portfolio_shared,
           count(t_paid)                  AS paid
    FROM metrics.user_funnel
)
SELECT step, users,
       round(100.0 * users / first_value(users) OVER (ORDER BY ord), 1) AS pct_of_signups,
       round(100.0 * users / lag(users) OVER (ORDER BY ord), 1)         AS pct_of_previous_step
FROM s, LATERAL (VALUES
    (1, '1 signed up', signed_up), (2, '2 profile completed', profile_completed),
    (3, '3 template selected', template_selected), (4, '4 portfolio created', portfolio_created),
    (5, '5 portfolio published', portfolio_published), (6, '6 portfolio shared', portfolio_shared),
    (7, '7 paid', paid)) v(ord, step, users)
ORDER BY ord;

-- F02  Funnel by sign-up platform (% of sign-ups reaching each step)
SELECT signup_platform,
       count(*)                                                      AS signed_up,
       round(100.0 * count(t_profile)   / count(*), 1)               AS pct_profile,
       round(100.0 * count(t_template)  / count(*), 1)               AS pct_template,
       round(100.0 * count(t_created)   / count(*), 1)               AS pct_created,
       round(100.0 * count(t_published) / count(*), 1)               AS pct_published,
       round(100.0 * count(t_shared)    / count(*), 1)               AS pct_shared,
       round(100.0 * count(t_paid)      / count(*), 1)               AS pct_paid
FROM metrics.user_funnel
GROUP BY signup_platform
ORDER BY signed_up DESC;

-- F03  Funnel by first-touch channel
SELECT first_touch_channel,
       count(*)                                                      AS signed_up,
       round(100.0 * count(t_template)  / count(*), 1)               AS pct_template,
       round(100.0 * count(t_created)   / count(*), 1)               AS pct_created,
       round(100.0 * count(t_published) / count(*), 1)               AS pct_published,
       round(100.0 * count(t_paid)      / count(*), 1)               AS pct_paid,
       round(100.0 * count(t_paid) / nullif(count(t_published), 0), 1) AS pct_paid_of_published
FROM metrics.user_funnel
GROUP BY first_touch_channel
ORDER BY signed_up DESC;

-- F04  48-hour activation by sign-up month and platform
SELECT signup_month,
       round(100.0 * avg(activated_48h::int) FILTER (WHERE signup_platform = 'web'), 1)     AS web,
       round(100.0 * avg(activated_48h::int) FILTER (WHERE signup_platform = 'android'), 1) AS android,
       round(100.0 * avg(activated_48h::int) FILTER (WHERE signup_platform = 'ios'), 1)     AS ios,
       round(100.0 * avg(activated_48h::int), 1)                                            AS all_platforms,
       count(*)                                                                             AS signups
FROM metrics.user_funnel
WHERE full_48h_window
GROUP BY signup_month
ORDER BY signup_month;

-- F05  Where do users stop? Created a portfolio but never published, by platform and month
SELECT signup_month, signup_platform,
       count(t_created)                                              AS created,
       count(*) FILTER (WHERE t_created IS NOT NULL AND t_published IS NULL) AS created_not_published,
       round(100.0 * count(*) FILTER (WHERE t_created IS NOT NULL AND t_published IS NULL)
             / nullif(count(t_created), 0), 1)                       AS pct_stuck_after_create
FROM metrics.user_funnel
GROUP BY signup_month, signup_platform
ORDER BY signup_platform, signup_month;

-- F06  Steps between "created" and "published": photo uploads, by platform and month
SELECT date_trunc('month', event_ts)::date                            AS month,
       platform,
       count(*) FILTER (WHERE event_name = 'photo_upload_started')    AS started,
       count(*) FILTER (WHERE event_name = 'photo_upload_completed')  AS completed,
       count(*) FILTER (WHERE event_name = 'photo_upload_failed')     AS failed,
       round(100.0 * count(*) FILTER (WHERE event_name = 'photo_upload_completed')
             / nullif(count(*) FILTER (WHERE event_name = 'photo_upload_started'), 0), 1) AS pct_success
FROM clean.events
WHERE event_name LIKE 'photo_upload%'
GROUP BY 1, 2
ORDER BY platform, month;

-- F07  48-hour activation by first template chosen
SELECT first_template,
       count(*)                                         AS users,
       round(100.0 * avg(activated_48h::int), 1)        AS pct_activated_48h
FROM metrics.user_funnel
WHERE first_template IS NOT NULL AND full_48h_window
GROUP BY first_template
ORDER BY pct_activated_48h;

-- F08  Android photo uploads by day around the change (25 Sep - 8 Oct)
SELECT event_ts::date                                                  AS day,
       count(*) FILTER (WHERE event_name = 'photo_upload_started')     AS started,
       count(*) FILTER (WHERE event_name = 'photo_upload_failed')      AS failed,
       round(100.0 * count(*) FILTER (WHERE event_name = 'photo_upload_completed')
             / nullif(count(*) FILTER (WHERE event_name = 'photo_upload_started'), 0), 1) AS pct_success
FROM clean.events
WHERE platform = 'android' AND event_name LIKE 'photo_upload%'
  AND event_ts >= '2026-09-25' AND event_ts < '2026-10-09'
GROUP BY 1
ORDER BY 1;

-- F09  Does a failed upload stop people publishing? (portfolios with an upload attempt)
WITH p AS (
    SELECT portfolio_id,
           min(platform)                                                    AS platform,
           bool_or(event_name = 'photo_upload_failed')                      AS had_failure,
           bool_or(event_name = 'photo_upload_completed')                   AS had_success
    FROM clean.events
    WHERE event_name LIKE 'photo_upload%' AND portfolio_id IS NOT NULL
    GROUP BY portfolio_id
)
SELECT p.platform,
       CASE WHEN p.had_success THEN 'upload succeeded' ELSE 'upload failed' END AS upload_result,
       count(*)                                                             AS portfolios,
       round(100.0 * count(cp.published_ts) / count(*), 1)                  AS pct_published
FROM p
JOIN clean.portfolios cp USING (portfolio_id)
GROUP BY 1, 2
ORDER BY 1, 2;
