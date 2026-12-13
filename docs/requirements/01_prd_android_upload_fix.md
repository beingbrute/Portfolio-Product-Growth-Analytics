# PRD: Fix Android photo uploads and add an upload-health alert

Product: Foliomate (fictional portfolio builder; all data synthetic, see `docs/data_dictionary.md`)
Author: Aditya Ranjan
Date: 13 Dec 2026
Status: Draft for review

---

## 1. Problem

Since 1 October 2026, about half of photo uploads on the Android app fail. Web and iOS are not affected.

Users who fail an upload are much less likely to publish their portfolio, and publishing comes before paying. Nobody noticed for two months because no alert watches upload success.

## 2. Evidence (from `sql/product_metrics/04_funnel.sql`)

| Measure | Before (Jul-Sep) | After (Oct-Nov) | Source |
|---|---|---|---|
| Android upload success | 93.6-94.2% | 50.8-51.4% | F06 |
| Android failed uploads per month | about 30 | about 300 | F06 |
| Web and iOS upload success | about 95% | about 95% (no change) | F06 |
| Android 48-hour activation | 37.0-39.4% | 32.0-32.2% | F04 |
| Published after a successful upload | 83-88% | | F09 |
| Published after a failed upload | 37-40% | | F09 |

Day level (F08): upload success was 100% on 30 Sep and 46.2% on 1 Oct. The drop starts on one day, which points to a release or config change on 1 Oct. The data cannot prove this; the release log has to confirm it.

Estimated cost: about 120 fewer published portfolios and about 12 fewer paying users per month while the bug is live.

## 3. Goals

1. Android upload success back to at least 93% (the Jul-Sep level).
2. Android 48-hour activation back to at least 37%.
3. Any future drop in upload success on any platform is noticed within 1 day, not 2 months.

## 4. Non-goals

- Redesigning the upload screen.
- Changing image size limits or formats (unless the root cause needs it).
- Fixing other Android issues not linked to uploads.

## 5. Users affected

New and existing users on the Android app who add a photo to their portfolio (profile photo or project images). Android is 35% of sign-ups.

## 6. Requirements

### 6.1 Fix

| ID | Requirement | Priority |
|---|---|---|
| R1 | Engineering finds the cause of failed uploads on Android starting 1 Oct 2026 (release, API change, permission change, image library). | Must |
| R2 | Android upload success is at least 93% over 7 days after the fix ships. | Must |
| R3 | When an upload fails, the app shows a clear message and a "Try again" button instead of failing silently. | Must |
| R4 | A failed upload does not lose the rest of the user's portfolio draft. | Must |
| R5 | The app logs the failure reason (network, file size, permission, server error) with each `photo_upload_failed` event. | Should |

### 6.2 Upload-health alert

| ID | Requirement | Priority |
|---|---|---|
| R6 | A daily check computes upload success rate by platform for the previous day. | Must |
| R7 | If any platform is below 85% for a day with at least 50 uploads, the alert goes to the product and engineering channel. | Must |
| R8 | The alert message shows the platform, the day's rate, the 14-day average and the app version with the most failures. | Should |
| R9 | Upload success by platform is added as a chart in the weekly product dashboard (Module H). | Should |

### 6.3 Win-back

| ID | Requirement | Priority |
|---|---|---|
| R10 | Users who had a failed upload since 1 Oct and never published get one email after the fix: "Uploads are fixed, your draft is waiting." | Could |

## 7. Success metrics

| Metric | Today | Target | When |
|---|---|---|---|
| Android upload success | about 51% | 93% or more | 7 days after release |
| Android 48-hour activation | about 32% | 37% or more | 30 days after release |
| Days to detect an upload drop | about 60 | 1 or less | From alert launch |
| Win-back email: drafts published | n/a | Measure only (no target yet) | 14 days after send |

## 8. Rollout

1. Fix released to 10% of Android users for 2 days; check upload success for that group.
2. If upload success is 93% or more and crash rate is unchanged, release to 100%.
3. Alert goes live at the same time as the fix.
4. Win-back email sent 7 days after full release.

## 9. Risks and open questions

- Is the cause really the 1 Oct Android release? Needs the release log.
- Did some users retry and succeed? Current data counts attempts, not users who eventually got a photo up. Worth checking before sizing the win-back email.
- The 85% alert threshold is a starting point. It may need tuning after 2-4 weeks so it doesn't fire on small days.
