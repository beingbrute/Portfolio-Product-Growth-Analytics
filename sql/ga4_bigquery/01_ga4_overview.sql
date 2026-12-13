-- 01  GA4 sample e-commerce data in BigQuery: first look
--     Data: bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*
--     Google Merchandise Store, real GA4 export (obfuscated), 1 Nov 2020 - 31 Jan 2021.
--     Project: portfolio-analytics-517612 (BigQuery sandbox, no billing).
--     Run each query on its own. Check "This query will process ..." before running.


-- G01  Size and date range: one row per day
SELECT
  PARSE_DATE('%Y%m%d', event_date)  AS day,
  COUNT(*)                          AS events,
  COUNT(DISTINCT user_pseudo_id)    AS users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY day
ORDER BY day;


-- G02  Which events exist, and how often
SELECT event_name,
       COUNT(*)                       AS events,
       COUNT(DISTINCT user_pseudo_id) AS users
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
GROUP BY event_name
ORDER BY events DESC;


-- G03  E-commerce funnel: users reaching each step (any order, whole period)
WITH steps AS (
  SELECT user_pseudo_id,
         MAX(IF(event_name = 'session_start',     1, 0)) AS s1_visit,
         MAX(IF(event_name = 'view_item',         1, 0)) AS s2_view_item,
         MAX(IF(event_name = 'add_to_cart',       1, 0)) AS s3_add_to_cart,
         MAX(IF(event_name = 'begin_checkout',    1, 0)) AS s4_checkout,
         MAX(IF(event_name = 'add_payment_info',  1, 0)) AS s5_payment,
         MAX(IF(event_name = 'purchase',          1, 0)) AS s6_purchase
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  GROUP BY user_pseudo_id
)
SELECT COUNT(*)            AS all_users,
       SUM(s1_visit)       AS visit,
       SUM(s2_view_item)   AS view_item,
       SUM(s3_add_to_cart) AS add_to_cart,
       SUM(s4_checkout)    AS checkout,
       SUM(s5_payment)     AS payment,
       SUM(s6_purchase)    AS purchase,
       ROUND(100 * SUM(s2_view_item)   / SUM(s1_visit), 1)          AS view_pct_of_visit,
       ROUND(100 * SUM(s3_add_to_cart) / SUM(s2_view_item), 1)      AS cart_pct_of_view,
       ROUND(100 * SUM(s4_checkout)    / SUM(s3_add_to_cart), 1)    AS checkout_pct_of_cart,
       ROUND(100 * SUM(s6_purchase)    / SUM(s4_checkout), 1)       AS purchase_pct_of_checkout,
       ROUND(100 * SUM(s6_purchase)    / SUM(s1_visit), 2)          AS purchase_pct_of_visit
FROM steps;


-- G04  Funnel by device: does mobile convert worse than desktop?
--      Device = the user's first recorded device category.
WITH u AS (
  SELECT user_pseudo_id,
         ARRAY_AGG(device.category ORDER BY event_timestamp LIMIT 1)[OFFSET(0)] AS device,
         MAX(IF(event_name = 'view_item',      1, 0)) AS viewed,
         MAX(IF(event_name = 'add_to_cart',    1, 0)) AS carted,
         MAX(IF(event_name = 'begin_checkout', 1, 0)) AS checkout,
         MAX(IF(event_name = 'purchase',       1, 0)) AS purchased
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  GROUP BY user_pseudo_id
)
SELECT device,
       COUNT(*)        AS users,
       SUM(viewed)     AS view_item,
       SUM(carted)     AS add_to_cart,
       SUM(checkout)   AS checkout,
       SUM(purchased)  AS purchase,
       ROUND(100 * SUM(carted)    / NULLIF(SUM(viewed), 0), 1)   AS cart_pct_of_view,
       ROUND(100 * SUM(purchased) / NULLIF(SUM(checkout), 0), 1) AS purchase_pct_of_checkout,
       ROUND(100 * SUM(purchased) / COUNT(*), 2)                 AS purchase_pct_of_users
FROM u
GROUP BY device
ORDER BY users DESC;


-- G05  Traffic sources (the user's first-touch medium): users, buyers, revenue
--      Medium is taken from the user's FIRST event. (First version used ANY_VALUE,
--      which picks an arbitrary row, so results changed slightly between runs.)
WITH u AS (
  SELECT user_pseudo_id,
         ARRAY_AGG(traffic_source.medium ORDER BY event_timestamp LIMIT 1)[OFFSET(0)] AS medium,
         MAX(IF(event_name = 'purchase', 1, 0)) AS purchased,
         SUM(IF(event_name = 'purchase', ecommerce.purchase_revenue_in_usd, 0)) AS revenue_usd
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  GROUP BY user_pseudo_id
)
SELECT medium,
       COUNT(*)                                AS users,
       SUM(purchased)                          AS buyers,
       ROUND(100 * SUM(purchased) / COUNT(*), 2) AS buyer_pct,
       ROUND(SUM(revenue_usd), 0)              AS revenue_usd,
       ROUND(SUM(revenue_usd) / NULLIF(SUM(purchased), 0), 2) AS revenue_per_buyer
FROM u
GROUP BY medium
ORDER BY users DESC;


-- G06  Data-quality checks on purchases
SELECT
  COUNT(*)                                                         AS purchase_events,
  COUNTIF(ecommerce.transaction_id IS NULL
          OR ecommerce.transaction_id = '(not set)')               AS missing_transaction_id,
  COUNT(DISTINCT ecommerce.transaction_id)                         AS distinct_transaction_ids,
  COUNTIF(ecommerce.purchase_revenue_in_usd IS NULL)               AS missing_revenue,
  COUNTIF(ecommerce.purchase_revenue_in_usd = 0)                   AS zero_revenue,
  ROUND(SUM(ecommerce.purchase_revenue_in_usd), 0)                 AS revenue_usd
FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
WHERE event_name = 'purchase';


-- G07  Buyers who skipped steps (funnel steps are not always recorded in order)
WITH u AS (
  SELECT user_pseudo_id,
         MAX(IF(event_name = 'begin_checkout', 1, 0)) AS checkout,
         MAX(IF(event_name = 'add_to_cart',    1, 0)) AS carted,
         MAX(IF(event_name = 'purchase',       1, 0)) AS purchased
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  GROUP BY user_pseudo_id
)
SELECT COUNTIF(purchased = 1)                     AS buyers,
       COUNTIF(purchased = 1 AND checkout = 0)    AS buyers_without_checkout,
       COUNTIF(purchased = 1 AND carted = 0)      AS buyers_without_add_to_cart
FROM u;


-- G08  Revenue with duplicate purchases removed
--      Same transaction_id recorded more than once = one order.
--      Purchases with no transaction_id cannot be de-duplicated, so they are kept but shown separately.
WITH p AS (
  SELECT ecommerce.transaction_id AS tid,
         ecommerce.purchase_revenue_in_usd AS revenue
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  WHERE event_name = 'purchase'
), with_id AS (
  SELECT tid, COUNT(*) AS times_recorded, MAX(revenue) AS revenue
  FROM p
  WHERE tid IS NOT NULL AND tid <> '(not set)'
  GROUP BY tid
)
SELECT
  (SELECT COUNT(*) FROM with_id)                                AS orders_with_id,
  (SELECT COUNTIF(times_recorded > 1) FROM with_id)             AS orders_recorded_more_than_once,
  (SELECT SUM(times_recorded) - COUNT(*) FROM with_id)          AS extra_duplicate_events,
  ROUND((SELECT SUM(revenue) FROM p), 0)                        AS revenue_raw,
  ROUND((SELECT SUM(revenue) FROM with_id), 0)                  AS revenue_deduplicated_with_id,
  ROUND((SELECT SUM(revenue) FROM p
         WHERE tid IS NULL OR tid = '(not set)'), 0)            AS revenue_no_id;


-- G09  How many users have more than one traffic medium recorded?
--      In GA4's export, traffic_source is meant to be the user's first acquisition source,
--      so it should be the same on every event for a user.
WITH u AS (
  SELECT user_pseudo_id, COUNT(DISTINCT traffic_source.medium) AS mediums
  FROM `bigquery-public-data.ga4_obfuscated_sample_ecommerce.events_*`
  GROUP BY user_pseudo_id
)
SELECT COUNT(*)                                  AS users,
       COUNTIF(mediums > 1)                      AS users_with_2plus_mediums,
       ROUND(100 * COUNTIF(mediums > 1) / COUNT(*), 1) AS pct
FROM u;
