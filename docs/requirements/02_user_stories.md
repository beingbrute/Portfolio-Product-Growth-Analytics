# User stories and acceptance criteria: Android upload fix and upload-health alert

Linked PRD: `01_prd_android_upload_fix.md`
Format: "As a ..., I want ..., so that ...". Acceptance criteria in Given / When / Then.
Date: 13 Dec 2026

---

## US1. Upload a photo on Android (R1, R2) - Must

As an Android user building my portfolio,
I want my photo to upload the first time,
so that I can finish and publish my portfolio.

Acceptance criteria
1. Given I am on the Android app with a working connection, when I pick a JPG or PNG under the size limit, then the photo uploads and appears in my draft within 10 seconds.
2. Given the fix is released, when upload success is measured over 7 days for Android, then it is 93% or more.
3. Given the fix is released, when the same photo is uploaded on Android, web and iOS, then all three succeed.

## US2. See a clear message when an upload fails (R3) - Must

As an Android user whose upload failed,
I want to see what went wrong and try again,
so that I don't think the app is broken and give up.

Acceptance criteria
1. Given an upload fails, when the app gets the error, then it shows a message that says the upload failed, in plain words (no error codes).
2. Given the message is shown, when I tap "Try again", then the app retries the same photo without making me pick it again.
3. Given the failure is caused by the file being too large, when the message is shown, then it tells me the size limit.

## US3. Keep my draft when an upload fails (R4) - Must

As a user in the middle of building my portfolio,
I want everything I've already added to stay saved if a photo fails,
so that I don't have to start again.

Acceptance criteria
1. Given I have added text and projects to my draft, when a photo upload fails, then all other content in the draft is still there.
2. Given an upload failed, when I close and reopen the app, then my draft opens with all content saved before the failure.

## US4. Know why uploads fail (R5) - Should

As a product analyst,
I want each failed upload to record the reason,
so that I can tell network problems from bugs without asking engineering.

Acceptance criteria
1. Given an upload fails, when the `photo_upload_failed` event is sent, then it includes a `failure_reason` with one of: network, file_too_large, permission_denied, server_error, unknown.
2. Given a week of data, when I group failed uploads by `failure_reason`, then "unknown" is under 10% of failures.
3. The event also includes `app_version`.

## US5. Get an alert when upload success drops (R6, R7, R8) - Must

As a product manager,
I want an alert when upload success drops on any platform,
so that a bug like the 1 October one is found in a day, not in two months.

Acceptance criteria
1. Given a day with 50 or more uploads on a platform, when that platform's upload success is below 85%, then an alert is posted to the product and engineering channel by 10:00 the next morning.
2. Given a day with fewer than 50 uploads on a platform, when success is below 85%, then no alert is sent for that platform (too few uploads to judge).
3. Given an alert is sent, then it shows the platform, the day's success rate, the 14-day average and the app version with the most failures.
4. Given the alert has been live for 30 days, when the team reviews it, then the number of false alarms is recorded and the threshold is adjusted if needed.

## US6. See upload health in the weekly dashboard (R9) - Should

As a product manager,
I want upload success by platform in the weekly dashboard,
so that I can see slow declines the daily alert would not catch.

Acceptance criteria
1. Given the weekly dashboard, when I open the product health page, then there is a line chart of weekly upload success with one line each for web, iOS and Android.
2. Given the chart, when I hover over a point, then I see the week, the platform, the success rate and the number of uploads.

## US7. Bring back users who hit the bug (R10) - Could

As a user who failed an upload since 1 October and never published,
I want to know the problem is fixed,
so that I can come back and finish my portfolio.

Acceptance criteria
1. Given the fix has been live for all Android users for 7 days, when the win-back list is built, then it includes only users who had a failed upload on Android after 1 Oct 2026, have not published, and have not unsubscribed from email.
2. Given the email is sent, when a user clicks the link, then they land on their saved draft.
3. Given 14 days after sending, then the number of these users who published is reported (no target set yet).

---

## Definition of done (all stories)
- Acceptance criteria pass in testing (see `04_qa_test_cases.md`).
- Tracking events for the story are checked in the analytics data before release.
- PRD success metrics have a baseline written down before release.
