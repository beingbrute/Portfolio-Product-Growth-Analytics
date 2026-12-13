-- 01  Raw tables: the CSVs exactly as generated, nothing cleaned yet.
--     Every column is loaded as it arrives; cleaning happens in 02.

DROP SCHEMA IF EXISTS raw CASCADE;
CREATE SCHEMA raw;

CREATE TABLE raw.users (
    user_id               text,
    signup_ts             timestamp,
    country               text,
    signup_platform       text,
    first_touch_channel   text,
    first_touch_campaign  text,
    last_touch_channel    text
);

CREATE TABLE raw.events (
    event_id      text,
    user_id       text,
    event_ts      timestamp,
    event_name    text,
    platform      text,
    template      text,
    portfolio_id  text
);

CREATE TABLE raw.portfolios (
    portfolio_id  text,
    user_id       text,
    template      text,
    created_ts    timestamp,
    published_ts  timestamp
);

CREATE TABLE raw.subscriptions (
    subscription_id  text,
    user_id          text,
    plan             text,
    currency         text,
    start_ts         timestamp,
    cancel_ts        timestamp
);

CREATE TABLE raw.payments (
    payment_id       text,
    subscription_id  text,
    user_id          text,
    payment_ts       timestamp,
    amount           numeric(12,2),
    currency         text
);

CREATE TABLE raw.campaigns_daily (
    date                 date,
    channel              text,
    campaign_id          text,
    impressions          integer,
    emails_sent          integer,
    emails_opened        integer,
    email_clicks         integer,
    clicks               integer,
    signups_first_touch  integer,
    spend_usd            numeric(12,2)
);

CREATE TABLE raw.email_ab_test (
    test_id           text,
    variant           text,
    subject_line      text,
    emails_delivered  integer,
    opens             integer,
    clicks            integer,
    signups           integer
);
