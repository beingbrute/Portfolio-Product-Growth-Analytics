"""
Generate synthetic data for Foliomate, a fictional online portfolio builder.

Everything here is invented. It is modelled on how portfolio platforms work
(sign up, pick a template, build and publish a portfolio, share it, upgrade
to a paid plan) so the analysis has realistic structure.

Period: sign-ups from 1 Jul 2026 to 30 Nov 2026; data extracted on 1 Dec 2026.

Outputs (data/synthetic/):
  users.csv           one row per account
  events.csv          product events (sign-up, template, create, upload, publish, share, edit, session)
  portfolios.csv      one row per portfolio
  subscriptions.csv   one row per paid subscription
  payments.csv        one row per successful payment
  campaigns_daily.csv daily marketing stats per campaign
  email_ab_test.csv   results of an email subject-line test

Run:  python src/generate_data.py
The same seed always produces the same files.
"""
from pathlib import Path
import numpy as np
import pandas as pd

SEED = 20261213
rng = np.random.default_rng(SEED)

ROOT = Path(__file__).resolve().parents[1]
OUT = ROOT / "data" / "synthetic"
OUT.mkdir(parents=True, exist_ok=True)

START = pd.Timestamp("2026-07-01")
END = pd.Timestamp("2026-12-01")          # extract date (exclusive)
N_DAYS = (END - START).days
ANDROID_RELEASE = pd.Timestamp("2026-10-01")   # app version 2.4.0 on Android
INDIA_PRICE_CHANGE = pd.Timestamp("2026-10-01")

# ---------------------------------------------------------------- reference data
COUNTRIES = ["India", "United States", "United Kingdom", "Nigeria", "Philippines", "Canada", "Other"]
COUNTRY_P = [0.45, 0.20, 0.08, 0.06, 0.06, 0.05, 0.10]

PLATFORM_BY_COUNTRY = {   # web, android, ios
    "India": [0.48, 0.45, 0.07], "United States": [0.60, 0.15, 0.25],
    "United Kingdom": [0.60, 0.18, 0.22], "Nigeria": [0.45, 0.50, 0.05],
    "Philippines": [0.45, 0.47, 0.08], "Canada": [0.60, 0.16, 0.24], "Other": [0.55, 0.33, 0.12],
}
PLATFORMS = ["web", "android", "ios"]

CHANNELS = ["organic_search", "linkedin", "social", "email", "referral", "direct"]
CHANNEL_P = [0.27, 0.22, 0.19, 0.12, 0.10, 0.10]
CAMPAIGNS = {
    "linkedin": ["li_jobseekers_q3", "li_freshers_q4"],
    "social": ["ig_reels_portfolio", "fb_templates"],
    "email": ["newsletter_weekly", "reactivation_oct"],
}

TEMPLATES = ["Classic", "Minimal", "Developer", "Designer Grid", "One-Page Resume",
             "Photo Story", "Dark Pro", "Academic"]
TEMPLATE_P = [0.20, 0.18, 0.14, 0.10, 0.16, 0.10, 0.07, 0.05]
NEEDS_PHOTOS = {"Designer Grid": 0.95, "Photo Story": 1.0}   # others: 0.7 chance a photo is uploaded

# funnel step probabilities (base), adjusted by channel and platform below
P_PROFILE = 0.86
P_TEMPLATE = 0.82
P_CREATE = 0.88
P_PUBLISH_AFTER_CONTENT = 0.86
P_SHARE = 0.62

CHANNEL_INTENT = {"organic_search": 1.05, "linkedin": 1.08, "social": 0.72,
                  "email": 1.00, "referral": 1.06, "direct": 1.00}
PLATFORM_EASE = {"web": 1.03, "android": 0.97, "ios": 1.02}

# paid plans
PRICES = {  # (monthly, annual)
    "INR": {"old": (199, 1799), "new": (299, 1799)},
    "USD": {"old": (8, 72), "new": (8, 72)},
}
P_PAID_30D = {"organic_search": 0.150, "linkedin": 0.060, "social": 0.070,
              "email": 0.125, "referral": 0.140, "direct": 0.130}


def pick(options, p, size):
    return rng.choice(options, size=size, p=np.array(p) / np.sum(p))


# ---------------------------------------------------------------- 1. users
def daily_signups():
    days = pd.date_range(START, END - pd.Timedelta(days=1), freq="D")
    t = np.arange(len(days))
    base = 95 + 55 * t / len(days)                       # steady growth
    weekday = np.where(days.dayofweek >= 5, 0.78, 1.0)   # quieter weekends
    spike = np.ones(len(days))
    spike[(days >= "2026-08-18") & (days <= "2026-08-24")] = 1.35   # LinkedIn campaign push
    spike[(days >= "2026-10-06") & (days <= "2026-10-12")] = 1.25   # reactivation email
    return days, rng.poisson(base * weekday * spike)


days, counts = daily_signups()
n_users = int(counts.sum())
signup_day = np.repeat(days.values, counts)
signup_ts = pd.to_datetime(signup_day) + pd.to_timedelta(rng.integers(0, 86400, n_users), unit="s")

country = pick(COUNTRIES, COUNTRY_P, n_users)
platform = np.array([rng.choice(PLATFORMS, p=PLATFORM_BY_COUNTRY[c]) for c in country])
channel = pick(CHANNELS, CHANNEL_P, n_users)
campaign = np.array([rng.choice(CAMPAIGNS[ch]) if ch in CAMPAIGNS else "" for ch in channel], dtype=object)

# last touch differs from first touch for about a quarter of users (for attribution)
last_channel = channel.copy()
switch = rng.random(n_users) < 0.25
last_channel[switch] = pick(CHANNELS, [0.20, 0.18, 0.10, 0.25, 0.07, 0.20], switch.sum())

users = pd.DataFrame({
    "user_id": [f"U{100000 + i}" for i in range(n_users)],
    "signup_ts": signup_ts,
    "country": country,
    "signup_platform": platform,
    "first_touch_channel": channel,
    "first_touch_campaign": campaign,
    "last_touch_channel": last_channel,
})
users = users.sort_values("signup_ts").reset_index(drop=True)
users["user_id"] = [f"U{100000 + i}" for i in range(len(users))]

# ---------------------------------------------------------------- 2. funnel events
ev_rows = []        # (user_id, ts, event_name, platform, template, portfolio_id)
portfolios = []     # (portfolio_id, user_id, template, created_ts, published_ts)
pid = 0


def delay(mean_minutes):
    return pd.Timedelta(minutes=float(rng.exponential(mean_minutes)) + 1)


user_state = {}     # user_id -> dict(published_first_ts, platform)
for u in users.itertuples(index=False):
    ts = u.signup_ts
    pl = u.signup_platform
    ease = PLATFORM_EASE[pl]                                  # affects every step
    k = CHANNEL_INTENT[u.first_touch_channel] * ease          # intent matters once they start building
    ev_rows.append((u.user_id, ts, "sign_up", pl, "", ""))

    if rng.random() > min(P_PROFILE * ease, 0.97):
        continue
    ts = ts + delay(6)
    ev_rows.append((u.user_id, ts, "profile_completed", pl, "", ""))

    if rng.random() > min(P_TEMPLATE * k, 0.97):
        continue
    ts = ts + delay(8)
    tmpl = rng.choice(TEMPLATES, p=TEMPLATE_P)
    ev_rows.append((u.user_id, ts, "template_selected", pl, tmpl, ""))

    if rng.random() > min(P_CREATE * k, 0.97):
        continue
    ts = ts + delay(20)
    pid += 1
    p_id = f"P{200000 + pid}"
    created_ts = ts
    ev_rows.append((u.user_id, ts, "portfolio_created", pl, tmpl, p_id))

    # photo upload step (PLANTED: Android 2.4.0 upload failures from 1 Oct)
    wants_photo = rng.random() < NEEDS_PHOTOS.get(tmpl, 0.70)
    publish_p = P_PUBLISH_AFTER_CONTENT * ease
    if wants_photo:
        ts = ts + delay(15)
        ev_rows.append((u.user_id, ts, "photo_upload_started", pl, tmpl, p_id))
        ok_p = 0.95
        if pl == "android" and ts >= ANDROID_RELEASE:
            ok_p = 0.52
        if rng.random() < ok_p:
            ts = ts + pd.Timedelta(seconds=int(rng.integers(5, 90)))
            ev_rows.append((u.user_id, ts, "photo_upload_completed", pl, tmpl, p_id))
        else:
            ev_rows.append((u.user_id, ts + pd.Timedelta(seconds=int(rng.integers(20, 120))),
                            "photo_upload_failed", pl, tmpl, p_id))
            publish_p *= 0.25 if NEEDS_PHOTOS.get(tmpl, 0) > 0.9 else 0.55

    published_ts = None
    if rng.random() < min(publish_p, 0.97):
        # most publish within hours; some take days
        wait = delay(90) if rng.random() < 0.75 else pd.Timedelta(days=float(rng.exponential(4)) + 0.2)
        ts = ts + wait
        if ts < END:
            published_ts = ts
            ev_rows.append((u.user_id, ts, "portfolio_published", pl, tmpl, p_id))
            if rng.random() < min(P_SHARE * ease, 0.95):
                ev_rows.append((u.user_id, ts + delay(30), "portfolio_shared", pl, tmpl, p_id))
    portfolios.append((p_id, u.user_id, tmpl, created_ts, published_ts))
    if published_ts is not None:
        user_state[u.user_id] = {"first_pub": published_ts, "platform": pl, "template": tmpl,
                                 "channel": u.first_touch_channel, "country": u.country}

# ---------------------------------------------------------------- 3. return activity
# Users who published come back in later weeks to edit, share or start new portfolios.
WEEKLY_RETURN = {"organic_search": 0.42, "linkedin": 0.46, "social": 0.30,
                 "email": 0.40, "referral": 0.44, "direct": 0.40}
for uid, s in user_state.items():
    week_start = s["first_pub"]
    p_return = WEEKLY_RETURN[s["channel"]]
    w = 1
    while True:
        ws = week_start + pd.Timedelta(weeks=w)
        if ws >= END:
            break
        p_week = p_return * (0.80 ** (w - 1)) + 0.04
        if rng.random() < p_week:
            n_sessions = 1 + rng.poisson(0.8)
            for _ in range(n_sessions):
                t = ws + pd.Timedelta(seconds=int(rng.integers(0, 7 * 86400)))
                if t >= END:
                    continue
                pl = s["platform"] if rng.random() < 0.8 else rng.choice(PLATFORMS)
                ev_rows.append((uid, t, "session_start", pl, "", ""))
                r = rng.random()
                if r < 0.55:
                    ev_rows.append((uid, t + delay(5), "portfolio_edited", pl, s["template"], ""))
                elif r < 0.75:
                    ev_rows.append((uid, t + delay(5), "portfolio_shared", pl, s["template"], ""))
                elif r < 0.83:
                    pid += 1
                    p_id = f"P{200000 + pid}"
                    tmpl2 = rng.choice(TEMPLATES, p=TEMPLATE_P)
                    ct = t + delay(10)
                    ev_rows.append((uid, ct, "portfolio_created", pl, tmpl2, p_id))
                    pt = None
                    if rng.random() < 0.7 and ct + pd.Timedelta(hours=2) < END:
                        pt = ct + delay(60)
                        ev_rows.append((uid, pt, "portfolio_published", pl, tmpl2, p_id))
                    portfolios.append((p_id, uid, tmpl2, ct, pt))
        else:
            # some users stop for good after a missed week
            if rng.random() < 0.35:
                break
        w += 1

events = pd.DataFrame(ev_rows, columns=["user_id", "event_ts", "event_name", "platform",
                                        "template", "portfolio_id"])
events = events[events["event_ts"] < END]

# ---------------------------------------------------------------- 4. subscriptions and payments
subs, pays = [], []
sid = 0
for uid, s in user_state.items():
    p30 = P_PAID_30D[s["channel"]]
    currency = "INR" if s["country"] == "India" else "USD"
    if rng.random() >= p30:
        continue
    start = s["first_pub"] + pd.Timedelta(days=float(rng.exponential(6)))
    if start >= END:
        continue
    era = "new" if (currency == "INR" and start >= INDIA_PRICE_CHANGE) else "old"
    # PLANTED: India conversion falls after the price rise (fewer start at the new price)
    if currency == "INR" and era == "new" and rng.random() < 0.30:
        continue
    plan = "pro_annual" if rng.random() < 0.22 else "pro_monthly"
    sid += 1
    sub_id = f"S{300000 + sid}"
    cancel_ts = None
    pay_date = start
    while pay_date < END:
        era_now = "new" if (currency == "INR" and pay_date >= INDIA_PRICE_CHANGE) else "old"
        monthly, annual = PRICES[currency][era_now]
        amount = monthly if plan == "pro_monthly" else annual
        pays.append((f"PAY{len(pays) + 1:07d}", sub_id, uid, pay_date, amount, currency))
        if plan == "pro_annual":
            break
        nxt = pay_date + pd.DateOffset(months=1)
        # decide before each renewal whether the user cancels (a few days before it)
        churn = 0.07
        if currency == "INR" and nxt >= INDIA_PRICE_CHANGE:
            churn = 0.17          # PLANTED: India renewals at the higher price churn more
        if rng.random() < churn:
            c = nxt - pd.Timedelta(days=float(rng.uniform(1, 10)))
            if c < END:
                cancel_ts = c
            break
        if nxt >= END:
            break
        pay_date = nxt
    subs.append((sub_id, uid, plan, currency, start, cancel_ts))

subscriptions = pd.DataFrame(subs, columns=["subscription_id", "user_id", "plan", "currency",
                                            "start_ts", "cancel_ts"])
payments = pd.DataFrame(pays, columns=["payment_id", "subscription_id", "user_id",
                                       "payment_ts", "amount", "currency"])
sub_events = []
for r in subscriptions.itertuples(index=False):
    pl = user_state[r.user_id]["platform"]
    sub_events.append((r.user_id, r.start_ts, "subscription_started", pl, "", ""))
    if pd.notna(r.cancel_ts) and r.cancel_ts < END:
        sub_events.append((r.user_id, r.cancel_ts, "subscription_cancelled", pl, "", ""))
events = pd.concat([events, pd.DataFrame(sub_events, columns=events.columns)], ignore_index=True)

portfolio_df = pd.DataFrame(portfolios, columns=["portfolio_id", "user_id", "template",
                                                 "created_ts", "published_ts"])
# keep only what had happened by the extract date
portfolio_df = portfolio_df[portfolio_df["created_ts"] < END].copy()
portfolio_df.loc[portfolio_df["published_ts"] >= END, "published_ts"] = pd.NaT

# ---------------------------------------------------------------- 5. tracking problems (PLANTED, realistic)
# a) QA test accounts that should be excluded
qa_days = pd.to_datetime(["2026-09-09", "2026-09-10"])
qa = pd.DataFrame({
    "user_id": [f"U9{i:05d}" for i in range(30)],
    "signup_ts": [qa_days[i % 2] + pd.Timedelta(minutes=int(10 + 7 * i)) for i in range(30)],
    "country": "India", "signup_platform": pick(PLATFORMS, [0.4, 0.4, 0.2], 30),
    "first_touch_channel": "direct", "first_touch_campaign": "", "last_touch_channel": "direct",
})
users = pd.concat([users, qa], ignore_index=True)
qa_events = []
for r in qa.itertuples(index=False):
    t = r.signup_ts
    for name in ["sign_up", "profile_completed", "template_selected", "portfolio_created",
                 "portfolio_published", "portfolio_shared", "portfolio_shared"]:
        qa_events.append((r.user_id, t, name, r.signup_platform, "Classic", ""))
        t = t + pd.Timedelta(seconds=40)
events = pd.concat([events, pd.DataFrame(qa_events, columns=events.columns)], ignore_index=True)

# b) duplicate events sent twice by the mobile SDK (same user, name, timestamp)
dup = events[events["platform"] != "web"].sample(frac=0.006, random_state=1)
events = pd.concat([events, dup], ignore_index=True)

# c) platform missing on some events
miss = events.sample(frac=0.008, random_state=2).index
events.loc[miss, "platform"] = np.nan

# d) Android offline events with device clock behind (timestamp before sign-up)
cand = events[(events["platform"] == "android") & (events["event_name"] == "profile_completed")].sample(
    n=45, random_state=3).index
events.loc[cand, "event_ts"] = events.loc[cand, "event_ts"] - pd.Timedelta(days=1)

events = events.sort_values(["event_ts", "user_id"]).reset_index(drop=True)
events.insert(0, "event_id", [f"E{i:08d}" for i in range(1, len(events) + 1)])

# ---------------------------------------------------------------- 6. marketing
camp_rows = []

# A sign-up can only come from a campaign that was live on its sign-up day.
# (Fix found in Module D: the first version picked a campaign at random, so some
# users were credited to campaigns that had not started or had already ended.)
# A separate random stream is used so every other table stays exactly the same.
rng_c = np.random.default_rng(SEED + 1)
def live_campaign(ch, ts):
    d = ts.normalize()
    if ch == "linkedin":
        return "li_jobseekers_q3" if d < pd.Timestamp("2026-10-01") else "li_freshers_q4"
    if ch == "social":
        return "ig_reels_portfolio" if d < pd.Timestamp("2026-07-15") else rng_c.choice(["ig_reels_portfolio", "fb_templates"])
    if ch == "email":
        in_window = pd.Timestamp("2026-10-06") <= d <= pd.Timestamp("2026-10-12")
        return "reactivation_oct" if in_window and rng_c.random() < 0.5 else "newsletter_weekly"
    return ""
users["first_touch_campaign"] = [live_campaign(ch, ts) if camp != "" else ""
                                 for ch, ts, camp in zip(users["first_touch_channel"], users["signup_ts"],
                                                         users["first_touch_campaign"])]

signups_by = users[users["first_touch_campaign"] != ""].assign(
    d=lambda x: x["signup_ts"].dt.normalize()).groupby(["d", "first_touch_campaign"]).size()
CAMP_INFO = {  # channel, cost per click USD, CTR, live from, live to
    "li_jobseekers_q3": ("linkedin", 1.10, 0.0075, "2026-07-01", "2026-09-30"),
    "li_freshers_q4": ("linkedin", 1.25, 0.0068, "2026-10-01", "2026-11-30"),
    "ig_reels_portfolio": ("social", 0.18, 0.0140, "2026-07-01", "2026-11-30"),
    "fb_templates": ("social", 0.22, 0.0110, "2026-07-15", "2026-11-30"),
    "newsletter_weekly": ("email", 0.0, 0.0, "2026-07-01", "2026-11-30"),
    "reactivation_oct": ("email", 0.0, 0.0, "2026-10-06", "2026-10-12"),
}
for cid, (ch, cpc, ctr, a, b) in CAMP_INFO.items():
    for d in pd.date_range(a, b, freq="D"):
        s = int(signups_by.get((d, cid), 0))
        if ch == "email":
            sent = int(rng.integers(9000, 11000)) if cid == "newsletter_weekly" and d.dayofweek == 1 else 0
            if cid == "reactivation_oct":
                sent = int(rng.integers(5500, 6500))
            if sent == 0 and s == 0:
                continue
            opened = int(sent * rng.uniform(0.22, 0.30))
            clicked = int(opened * rng.uniform(0.08, 0.13))
            camp_rows.append((d.date(), ch, cid, 0, sent, opened, clicked, max(clicked, s), s, 40.0 if sent else 0.0))
        else:
            clicks = int(max(s / rng.uniform(0.045, 0.075), s))
            impressions = int(clicks / ctr * rng.uniform(0.9, 1.1))
            spend = round(clicks * cpc * rng.uniform(0.9, 1.1), 2)
            camp_rows.append((d.date(), ch, cid, impressions, 0, 0, 0, clicks, s, spend))
campaigns = pd.DataFrame(camp_rows, columns=["date", "channel", "campaign_id", "impressions",
                                             "emails_sent", "emails_opened", "email_clicks",
                                             "clicks", "signups_first_touch", "spend_usd"])

# email subject-line A/B test (newsletter, Tuesday 20 Oct 2026)
ab = pd.DataFrame({
    "test_id": "subject_line_oct20", "variant": ["A", "B"],
    "subject_line": ["Your portfolio, ready in 5 minutes", "Recruiters are looking. Is your portfolio live?"],
    "emails_delivered": [5020, 4985],
})
ab["opens"] = [int(5020 * 0.241), int(4985 * 0.268)]
ab["clicks"] = [int(ab.loc[0, "opens"] * 0.105), int(ab.loc[1, "opens"] * 0.112)]
ab["signups"] = [41, 52]

# ---------------------------------------------------------------- 7. save
users.sort_values("signup_ts").to_csv(OUT / "users.csv", index=False)
events.to_csv(OUT / "events.csv", index=False)
portfolio_df.to_csv(OUT / "portfolios.csv", index=False)
subscriptions.to_csv(OUT / "subscriptions.csv", index=False)
payments.to_csv(OUT / "payments.csv", index=False)
campaigns.to_csv(OUT / "campaigns_daily.csv", index=False)
ab.to_csv(OUT / "email_ab_test.csv", index=False)

for f in sorted(OUT.glob("*.csv")):
    print(f"{f.name:22s} {sum(1 for _ in open(f, encoding='utf-8')) - 1:>9,} rows")
