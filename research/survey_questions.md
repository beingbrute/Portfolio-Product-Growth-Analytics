# Survey: online portfolios and what people would pay (Module F)

Tool: Google Forms (personal Gmail). Target: 15-20+ responses from students, freshers and early-career professionals.
Time to complete: about 3 minutes. No name or email required.

Purpose: real answers about how people build portfolios today, what is hard, and what price feels right for a portfolio website builder. Used for the pricing recommendation in this project.

---

## Form title
Online portfolios: 3-minute survey

## Form description (paste as is)
I'm doing a data analytics project on portfolio website tools. This survey asks how you show your work online and what you would pay for a tool that helps. It takes about 3 minutes. It is anonymous: no name or email is needed. Answers are only used in summary form for this project.

---

## Section 1: About you

**Q1. Which best describes you?** (multiple choice, required)
- Student
- Job seeker, 0-1 year of experience
- Working, 1-3 years of experience
- Working, 3+ years of experience
- Freelancer
- Other

**Q2. What field are you in?** (multiple choice, required)
- Data / analytics
- Software / engineering
- Design / UX
- Marketing / content
- Business / finance / operations
- Other

**Q3. Where are you based?** (multiple choice, required)
- India
- Outside India

## Section 2: Your portfolio today

**Q4. Do you have an online portfolio?** (multiple choice, required)
- Yes, my own website
- Yes, on a platform (GitHub, Behance, Notion, LinkedIn Featured, etc.)
- No, but I plan to make one
- No, and I don't think I need one

**Q5. Which of these have you used to show your work?** (checkboxes, required)
- GitHub / GitHub Pages
- Notion
- Behance / Dribbble
- Wix / Squarespace / WordPress
- Canva websites
- Carrd
- A PDF or Google Drive link
- None
- Other

**Q6. What is hardest about making a portfolio?** (checkboxes, pick up to 2, required; set "Limit to 2" in response validation)
- Making it look good
- Knowing what to write
- Choosing which projects to show
- Domain / hosting / technical setup
- Finding the time
- Keeping it up to date

**Q7. Have you ever paid for a portfolio or website tool?** (multiple choice, required)
- Yes, I pay now
- Yes, in the past
- No

## Section 3: Price (Van Westendorp price questions)

Description for this section: "Imagine a tool that builds a professional portfolio website in about 10 minutes: templates, your own link, and a resume download button. Answer in rupees per month. Rough numbers are fine."

**Q8. At what price per month would it be so cheap that you'd doubt the quality?** (short answer, number, required)
**Q9. At what price per month would it be a bargain, a great buy for the money?** (short answer, number, required)
**Q10. At what price per month would it start to feel expensive, but you'd still think about it?** (short answer, number, required)
**Q11. At what price per month would it be too expensive to consider?** (short answer, number, required)

For Q8-Q11 set Response validation: Number, Greater than or equal to 0.

**Q12. How would you prefer to pay?** (multiple choice, required)
- Monthly
- Yearly (costs less per month)
- One-time payment for a fixed period (e.g. 3 months while job hunting)
- I would only use a free version

**Q13. Which features would make you pay?** (checkboxes, pick up to 3, required; "Limit to 3")
- My own domain (yourname.com)
- Remove the tool's branding
- See who viewed my portfolio and what they clicked
- Know when my resume was downloaded
- More / better templates
- Help writing project descriptions
- Several portfolios for different job types

## Section 4: Optional

**Q14. Would you be open to a 20-minute call about how you built your portfolio? If yes, leave an email or LinkedIn link.** (short answer, optional)
Description: "Optional. Only used to contact you for this one call, then deleted."

---

## Analysis plan (decide before reading results)
- Q1-Q3: who answered; report counts, not percentages, if n < 30.
- Q4-Q7: current behaviour and pain points; check if "paid before" differs by Q1 group (only if groups have 5+ people).
- Q8-Q11: Van Westendorp. For each price, % who call it too cheap / not a bargain / expensive / too expensive. Range of acceptable prices = between where "too cheap" and "too expensive" lines cross the others. With n = 15-20 report it as a rough range, not a precise point.
- Q12: share preferring yearly or one-time vs monthly (supports or argues against the annual-plan push from Module C).
- Q13: top features ranked by count.
- Compare survey price range with Foliomate's India price (Rs 199 -> Rs 299) and with competitor prices (competitor matrix).
- Q14 emails: stored only in the Google Sheet, never committed to GitHub; deleted after Module E.

## Cleaning rules and expectations for Q8-Q11 (added 13 Dec 2026, before any responses were read)
- Expected rough ranges (from competitor prices Rs 140-810/month and a mostly student / fresher audience): Q8 Rs 10-50, Q9 Rs 50-150, Q10 Rs 200-400, Q11 Rs 400-800 typical.
- A response whose four prices do not rise (Q8 <= Q9 <= Q10 <= Q11) is left out of the price analysis; its other answers are kept.
- Any price above Rs 5,000/month is flagged and left out of the price analysis (likely a typo or a yearly price).
- All-zero answers are kept (a real "free only" answer); check they match Q12.
- Report medians, not means.
