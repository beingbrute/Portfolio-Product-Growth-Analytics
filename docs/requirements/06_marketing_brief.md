# Marketing brief: move budget from LinkedIn ads to email and referral (Q1 2027)

Product: Foliomate (fictional; synthetic data)
Author: Aditya Ranjan
Date: 13 Dec 2026
Based on: `sql/product_metrics/06_marketing.sql` (M01-M07), `notebooks/02_marketing_ab_test.ipynb`, Module C retention queries

---

## 1. Background

From July to November 2026 Foliomate spent $94,154 on marketing. LinkedIn ads took $81,495 (87%). LinkedIn sign-ups publish more than any other channel, but few of them pay:

| Channel | Spend | Paying users | CAC | Payback (months of revenue) |
|---|---|---|---|---|
| Email | $1,120 | 127 | $8.82 | 1.7 |
| Social ads | $11,539 | 49 | $235 | 47 |
| LinkedIn ads | $81,495 | 111 | $734 | 141 |
| Organic, direct, referral | $0 | 613 | - | - |

LinkedIn spend rose 56% from July to October, and CAC stayed at $600-730. More spend bought more sign-ups, not cheaper payers.

## 2. Objective

Get the same or more paying users in Q1 2027 for less money:
- Paying users from marketing in Q1: at least as many as Sep-Nov 2026.
- Blended CAC for paid channels: down from about $330 to under $150.
- No paid channel with payback over 24 months by the end of Q1.

## 3. Audience

- Students and early-career job seekers building their first portfolio (most sign-ups).
- Existing users who published a portfolio (for referral).
- Newsletter subscribers (email).

## 4. Key insights

1. **Email works.** The newsletter brings sign-ups for $0.39 each and paying users for $6.77 each (M02).
2. **Referral users are the best users.** They have the highest week-4 retention (15.3%, R06), and 12.2% of their publishers pay.
3. **LinkedIn users like the product but don't pay.** They publish the most (about 60%), but only about 4.4% of publishers pay. They may need a different offer, not more ads.
4. **Subject lines that mention recruiters get more opens.** Subject B ("Recruiters are looking. Is your portfolio live?") lifted opens by 2.7 points (p = 0.002). Its effect on sign-ups is unproven.

## 5. Plan

| Workstream | What | Budget change (per month) |
|---|---|---|
| A. LinkedIn ads | Cut broad LinkedIn campaigns. Keep a small retargeting campaign aimed only at users who published but didn't pay, offering the annual plan. | about $20,600 (Nov) -> $5,000 |
| B. Email | Grow the newsletter list with a sign-up box on every published portfolio's footer ("Made with Foliomate - get tips"). Use recruiter-focused subject lines. | +$200 (sending cost) |
| C. Referral pilot | Users who publish can invite friends. Both get one free month of Pro when the friend publishes. | Reward cost only (one month of Pro per successful referral) |
| D. Social ads | Pause until the template step is fixed for social sign-ups (requirement R14). | about $2,600 -> $0 |

Money saved (about $18,000 a month) is held back, not spent elsewhere, until the referral pilot shows its CAC.

## 6. Measurement

| KPI | Baseline (Jul-Nov 2026) | Target (Q1 2027) | Source |
|---|---|---|---|
| Paying users from marketing per month | measure Sep-Nov before start | equal or higher | M03 by month |
| Blended paid CAC | about $330 | under $150 | M03 |
| LinkedIn retargeting CAC | $734 (broad) | under $150 | M02 |
| Referral: invites sent per publisher | new | measure only in month 1 | new event |
| Referral: CAC (reward cost / paying users) | new | under $20 | new event + payments |
| Newsletter sign-ups per 100 sent | 1.03 | 1.0 or higher | M05 |

Both first-touch and last-touch numbers will be reported (M06).

## 7. Tests

- **Referral reward test:** half of publishers see "1 free month for both", half see "1 free month for you". Main metric: referred friends who publish. Sample size worked out before launch (process improvement, section 2).
- **Email subject lines:** keep recruiter-focused subjects. Re-test the effect on sign-ups across about 6 weekly sends, which is enough for that metric.

## 8. Timeline

| Week | Step |
|---|---|
| 1 | Cut broad LinkedIn and social spend; set up retargeting audience; write test plans |
| 2 | Launch newsletter sign-up box on published portfolios |
| 3-4 | Build referral invite flow and tracking events; QA |
| 5 | Launch referral pilot (50/50 reward test) |
| 9 | Mid-quarter review: CAC by channel, referral results |
| 13 | Quarter review; decide budget for Q2 |

## 9. Risks

- **Sign-ups will fall** when LinkedIn spend is cut. That's expected. The test is whether paying users hold up.
- **Free months cost revenue** if referred users would have paid anyway. Check how many referred users pay after the free month ends.
- **The LinkedIn numbers are first-touch.** Last-touch gives LinkedIn 8 more payers (119 vs 111). CAC is still over $680 either way.
- **Data is synthetic.** In a real company these numbers would need checking against the ad platform's own reports.
