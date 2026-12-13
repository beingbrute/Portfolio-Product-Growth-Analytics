# Foliomate weekly memo: week of 23-29 November 2026

To: Product and Marketing leads
From: Aditya Ranjan (Analytics)
Data: Foliomate dashboard (Data Studio) and `dashboard/data/*.csv`. Foliomate is fictional and its data is synthetic.
Compared with: the week before (16-22 Nov) and the 4-week average (26 Oct-22 Nov).

---

## Summary

1. **Android photo uploads are still broken: 51.3% success**, the 8th full week under 60% since the 1 October drop. Web is 93.4%. This is still the biggest problem in the product (PRD: `docs/requirements/01_prd_android_upload_fix.md`).
2. **Sign-ups grew to 1,012** (+5.6% on last week, +7.8% on the 4-week average), but **48-hour activation slipped to 43.1%** (from 45.1%).
3. **Revenue grew 1.7% to $1,634**. USD payments grew; INR payments did not. **INR revenue fell 17%** ($218 vs $262), in line with the higher India churn since the 1 October price rise.
4. **LinkedIn ads were 88% of this week's spend** ($4,992 of $5,700) at $21.99 per sign-up, against $3.53 for social and $0.36 for email.

## Numbers

| Metric | This week | Last week | 4-week avg | Change vs last week |
|---|---|---|---|---|
| Sign-ups | 1,012 | 958 | 939 | +5.6% |
| 48-hour activation (published within 48 h)* | 43.1% | 45.1% | 44.2% | -2.0 pts |
| - web | 50.2% | 52.0% | 50.9% | -1.8 pts |
| - iOS | 47.3% | 50.0% | 49.5% | -2.7 pts |
| - Android | 30.5% | 33.1% | 32.6% | -2.6 pts |
| Photo upload success - Android | 51.3% | 47.4% | 53.0% | +3.9 pts |
| Photo upload success - web | 93.4% | 95.3% | 94.7% | -1.9 pts |
| Revenue (USD, INR at 88/USD) | $1,634 | $1,606 | $1,289 | +1.7% |
| - from USD payments | $1,416 | $1,344 | $1,056 | +5.4% |
| - from INR payments | $218 | $262 | $233 | -16.9% |
| Marketing spend | $5,700 | $5,674 | $5,310 | +0.5% |
| Cost per sign-up - LinkedIn | $21.99 | $22.92 | $21.14 | -$0.93 |
| Cost per sign-up - social | $3.53 | $3.12 | $3.36 | +$0.41 |
| Cost per sign-up - email | $0.36 | $0.33 | $0.36 | +$0.03 |

*Users who signed up on 28-29 Nov have not yet had a full 48 hours inside the data, so this week's activation is based on 887 of the 1,012 sign-ups.

## What this means

- **Android is holding back activation.** It is 35% of sign-ups and activates at about 30%, against about 50% on web and iOS. Until the upload fix ships, more Android sign-ups mean more people who start and never publish.
- **India revenue is slipping.** INR payments fell for the second week in a row (57, then 52, then 44), while USD payments held at 96-103 a week.
- **Spend is still going to the most expensive channel.** Each LinkedIn sign-up costs about 60 times an email sign-up, and LinkedIn's CAC over Jul-Nov is $734 per paying user.

## Asks

| # | Ask | Owner | Linked requirement |
|---|---|---|---|
| 1 | Confirm a date for the Android upload fix and switch on the upload-health alert | Engineering | R1-R7 |
| 2 | Agree the Q1 budget move from LinkedIn to email and referral | Marketing | R13, marketing brief |
| 3 | Approve a Rs 249 vs Rs 299 India price test once the survey price range is in | Product | R11 |

## Watch next week

- Android upload success (any move above 60% would suggest a partial fix or a different user mix).
- INR payments (a third weekly fall would confirm the trend).
- Sign-ups for 23-29 Nov again, once their full 48-hour window is in.
