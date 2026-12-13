# Process improvement: catching problems earlier

Product: Foliomate (fictional; synthetic data) plus lessons from the GA4 sample data (Module A)
Author: Aditya Ranjan
Date: 13 Dec 2026

Each problem in this project was found weeks or months late, or could have led to a wrong decision. This note proposes four process changes, what each one costs, and how we'd know it worked.

---

## 1. Product health check (daily)

**What went wrong.** Android uploads failed about half the time from 1 Oct to the end of the data (2 months). Nothing in the team's routine looked at upload success by platform.

**Today**
1. Engineering releases the app.
2. Someone notices a problem only if users complain or a monthly report looks odd.

**Proposed**
1. Every morning a scheduled query computes, for the previous day and by platform: upload success, sign-ups, publish rate and payments.
2. Any metric outside its normal range (see thresholds below) posts an alert to the product and engineering channel.
3. The on-call analyst confirms or dismisses the alert the same day and writes one line in an alert log.
4. Every app release is noted in the same log, so a drop can be matched to a release.

| Metric | Alert if | Minimum volume |
|---|---|---|
| Upload success, by platform | below 85% | 50 uploads |
| 48-hour activation, by platform | 5+ points below 14-day average | 100 sign-ups |
| Payments | 30%+ below same weekday average of last 4 weeks | 10 payments |

**Owner:** Analytics. **Effort:** about 2 days to build, 10 minutes a day to run.
**How we know it works:** time from a problem starting to someone acting on it. Upload bug: about 60 days. Target: 1 day.

## 2. A/B testing

**What went wrong.** The 20 Oct email subject-line test sent about 5,000 emails per variant. That was enough to judge opens but not sign-ups, which needed about 28,000 per variant. The test was run first and the sample size checked afterwards.

**Today**
1. Write two variants.
2. Send to whatever list is available.
3. Look at the results and pick the higher number.

**Proposed**
1. Before the test, write a one-page test plan:
   - the single main metric (for example, sign-ups per email delivered)
   - the smallest lift worth acting on
   - the sample size needed for that lift (5% significance, 80% power)
   - how long it will run, and the decision rule
2. If the list is too small for one send, plan the test across several sends.
3. Don't stop early because the numbers look good on day 1.
4. After the test, report the main metric with its 95% confidence interval. Other metrics are reported as "for information", not as wins.

**Owner:** Analytics with Marketing. **Effort:** 30 minutes per test.
**How we know it works:** every test in the test log has a plan written before its start date.

## 3. Data reconciliation (weekly)

**What went wrong.**
- The campaign table and the user table disagreed on how many sign-ups each campaign brought (for example, 59 vs 1,106 for `reactivation_oct`) until the data was fixed.
- In the GA4 data:
  - 326 orders were recorded more than once, overstating revenue by about 6%.
  - 16% of purchases had no transaction ID.
  - 34% of buyers had no add-to-cart event.

**Proposed weekly checks** (one SQL file, run every Monday):

| Check | Pass rule | Source query |
|---|---|---|
| Campaign sign-ups match users credited to each campaign | difference = 0 | M00 |
| Purchase events with no transaction ID | under 1% | G06 |
| Orders recorded more than once | 0 after de-duplication | G08 |
| Buyers with every earlier funnel step recorded | over 95% | G07 |
| Users with more than one traffic source | under 2% | G09 |
| Test / QA accounts in the user table | 0 after exclusion | DQ09 |

A failed check goes into the requirements log as a tracking requirement (like R5 and R17).

**Owner:** Analytics. **Effort:** half a day to set up, 15 minutes a week.
**How we know it works:** number of reports reissued because of data errors (target: 0 per quarter).

## 4. Judging marketing channels

**What went wrong.** On sign-ups and activation, LinkedIn ads looked like the best channel (about 60% publish). On paying users, they were the most expensive: CAC $734 against $8.82 for email. Spend on LinkedIn rose 56% from July to October without lowering CAC.

**Proposed**
1. The monthly marketing review uses one table per channel: spend, sign-ups, paying users within 30 days, CAC and payback months.
2. Show first-touch and last-touch attribution side by side. Move budget only on findings that hold under both.
3. Any channel with payback over 24 months is flagged for a budget review.

**Owner:** Marketing with Analytics. **Effort:** the table already exists (06_marketing.sql M03/M04); about 1 hour a month.
**How we know it works:** share of paid spend going to channels with payback under 24 months.

---

## Summary

| # | Change | Owner | Effort | Success measure |
|---|---|---|---|---|
| 1 | Daily product health check and alerts | Analytics | 2 days + 10 min/day | Days to detect a problem: 60 -> 1 |
| 2 | Written test plan before every A/B test | Analytics + Marketing | 30 min per test | 100% of tests planned before start |
| 3 | Weekly data reconciliation checks | Analytics | Half a day + 15 min/week | 0 reissued reports per quarter |
| 4 | Judge channels on CAC and payback | Marketing + Analytics | 1 hour/month | Share of spend on channels paying back within 24 months |
