# PocketCap

## Problem
Salaried people in India pay for many small things through UPI across several apps every day. A day later they can't remember what most payments were for, because payment apps only show vague tags like "Shopping", "Miscellaneous" or "Money transfer". By month end the salary is gone, they can't say where it went, and they have no daily number that tells them how much they can safely spend. If this stays unsolved, they keep running short before payday and never save.

## Evidence
- Founder's own experience: "when I pay by UPI there are small small transactions and I forget what and why I made those, and sometimes I have no clue. At the end I just check and have no idea what to do."
- Founder's observation: friends spend money recklessly without knowing what budget they have.
- Web prototype built and working (https://claude.ai/artifact/Jrqifr5eyhrV3VkemKbffn); not yet tested with other users.
- Assumption: that this pain is widespread among the target users and that they will tag payments consistently. Needs checking with prototype testing (20–50 users) and short user interviews.

## Users
- **Primary**: salaried people in Indian cities with roughly ₹20k–₹60k monthly take-home pay, who pay mostly by UPI through more than one app. The trigger is reaching the end of the month short of money without knowing why.
- **Secondary**: people with more than one income (salary plus freelance or side income) who want to spend from one and save another.
- **Not for**: business or shared expense tracking, investment management, iPhone users (in v1), and people who mostly pay cash and won't log manually.

## Hypothesis
We believe **a daily spending cap with rollover, plus an instant "what was it?" prompt after every payment**, will **help people know where their money goes and stay within their monthly budget** for **salaried UPI users in India**.
We'll know we're right when **at least 40% of test users are still tagging payments after 14 days, and at least 60% of those finish the month within their lifestyle budget**. These targets are initial guesses, to be set properly after the prototype test.

## Success Metrics
| Metric | Target | How measured |
|---|---|---|
| 14-day retention (still tagging payments) | ≥ 40% | On-device usage stats, reported with the user's consent |
| Detected payments that get tagged | ≥ 70% | Tagged ÷ detected payments |
| Users who finish the month within their lifestyle budget | ≥ 60% of retained users | End-of-month summary |
| Time to tag a payment | ≤ 5 seconds (2 taps) | Usability test |
| Free-to-premium conversion | TBD, needs checking once there's a user base | Store purchase data |

## Scope
**MVP**
- **Plan setup**: monthly take-home income; plan choice of Starter (50/30/20), Wealth Builder (40/20/25/10/5) or Custom (percentages must add up to 100); fixed monthly bills; which categories count against the daily cap. The user can edit income at any time, for example after a raise.
- **Pay date**: the user sets or changes their salary date by hand. The budget period runs from one pay date to the next (not by calendar month), so salaries paid mid-month work.
- **Multiple incomes**: the user adds more than one income and chooses for each whether it goes to spending, is split by the plan, or goes entirely to savings. Each income can be tracked separately if the user wants.
- **Daily cap**: the lifestyle budget divided by the days left in the budget period. Rollover rules:
  - unspent money is added to tomorrow
  - overspending is taken from tomorrow
  - tomorrow never drops below 50% of the base cap; anything below that is spread over the remaining days
  - the cap can never exceed the lifestyle budget left for the period
  - lifestyle money left at the end of the period moves to savings
- **Refunds** go to savings and don't increase the daily cap.
- **Lending to friends**: money lent is tagged "Lent to friend" and doesn't use the daily cap. When the friend pays it back, the repayment cancels the loan and returns to the balance. It isn't counted as new income or as savings, because it was already counted as income when first earned. The app shows who still owes money.
- **Incoming payments**: when money arrives, the app reads the sender name and amount from the SMS or notification, suggests what it is, and asks the user to confirm with one tap:
  - sender is an organisation and the amount is around the user's salary, on or near the pay date: **salary**
  - sender is a merchant the user recently paid, for the same or a smaller amount: **refund** (goes to savings)
  - sender is a person, especially one with an open "Lent to friend" entry, or a small amount: **friend paying back** (clears the loan, returns to balance)
  - anything else: no suggestion, the user picks
  The user can always change the suggestion. Without SMS permission, the user adds incoming money by hand with the same choices.
- **Payment capture**: detects UPI and card payments from bank SMS and payment-app notifications, then asks right away "₹X to <merchant>. What was it?" with category choices and an optional note. Manual entry is always available, for cash and anything missed.
- **End-of-day summary** around 10 pm: today's total with a breakdown by category, how much over or under the cap, the amount carried into tomorrow, tomorrow's cap, and lifestyle money left for the period.
- **Screens**: Plan/setup, Today, Add spend, Day end/history.
- **Privacy**: all financial data stays on the phone.
- **Premium**: new users get a 7-day free trial with every feature, so they can get to know the app before paying. After the trial, non-paying users keep a limited free version: plan setup, the daily cap, manual entry and the daily summary. Premium unlocks automatic SMS/notification capture, multiple incomes and full history.

**Out of scope**
- Bank linking / Account Aggregator: needs regulated partners and a business setup; SMS and notifications are enough to test the idea.
- iOS: iPhones can't read SMS, so automatic capture, the core feature, doesn't work there.
- Cloud sync, accounts, multi-device: conflicts with the on-device privacy promise; revisit once people want backup.
- Investments and net worth: a different product.
- AI insights and spending predictions: not needed to test the idea.
- Shared or family budgets: possible future premium feature.

## Delivery Milestones
<!-- Status: pending | in-progress | complete -->

| # | Milestone | Outcome | Status | Plan |
|---|---|---|---|---|
| 1 | Budget core | User sets income, plan, bills and pay date and sees the split and today's cap; rollover works when a day closes | complete | `.claude/plans/pocketcap-budget-core.plan.md` |
| 2 | Manual tracking | User logs spends by hand, sees "₹X left today", and gets the 10 pm summary | complete | `.claude/plans/pocketcap-manual-tracking.plan.md` |
| 3 | Automatic capture | Payments from SMS and notifications trigger the "what was it?" prompt | in-progress | `.claude/plans/pocketcap-auto-capture.plan.md` |
| 4 | Multiple incomes, refunds and lending | User adds incomes with spend, split or save rules; refunds go to savings; money lent to friends is tracked and cleared when repaid | pending | — |
| 5 | History and month end | Day-by-day history; end-of-period leftover moves to savings | pending | — |
| 6 | Premium and beta launch | Free/premium tiers live; closed test with 20–50 users on Play Store | pending | — |

## Open Questions
- [x] **Google Play SMS permission** (checked 2026-11-10 from a summary of Play's policy; confirm against the official "Use of SMS or Call Log permission groups" page before submitting): "SMS-based money management" is an eligible use case, but approval is still reviewed. Needs: privacy policy, in-app prominent disclosure before the permission prompt, store listing that names payment tracking, Play Console SMS declaration with demo video. "Collecting SMS data for analytics" is **not** allowed, even with consent, so SMS-derived data must stay on the phone. M3 requests RECEIVE_SMS only (not READ_SMS), parses only bank/UPI debit and credit messages, and never stores SMS text. Notification listener remains the fallback if the declaration is refused.
- [ ] **Premium price**: TBD, needs checking against Indian finance-app pricing and willingness to pay.
- [ ] **Accuracy of incoming-payment guesses**: how often does the guess match what the user confirms? Measure in beta; if it's below about 80%, show the question without a suggested answer.
- [ ] **Separate tracking for multiple incomes**: one daily cap per income, or one combined cap? Needs checking in prototype testing.
- [ ] **Repeat merchants**: should the app remember the usual category for a merchant? This could cut tagging work but make tags less accurate.

## Risks
| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Play Store refuses the SMS permission | Medium | High | Use case is eligible ("SMS-based money management"); minimise to RECEIVE_SMS, prominent disclosure, privacy policy, demo video; notification listener + manual entry as fallback |
| Sending SMS-derived data to a server breaks Play policy ("collecting SMS data for analytics" not allowed) | Medium | High | Keep all user data on the phone; any future statistics must be opt-in, anonymous totals, re-checked against policy first |
| Users get tired of tagging and leave | High | High | 2-tap prompt, end-of-day summary as a daily habit, remember merchant categories (open question) |
| Bank SMS formats vary and parsing misses payments | High | Medium | Start with top banks and UPI apps, let users report missed payments, manual fallback |
| Users don't trust an app that reads their SMS | Medium | High | All data on-device, clear privacy promise, a screen showing exactly what is read |
| Users find the plan too strict and give up | Medium | Medium | Starter plan as default, Custom option, the 50% floor stops zero-cap days |
| Crowded market (Axio, Mera Kharcha, PocketGuard and others) | High | Medium | Stand out with the daily cap and instant tagging, not general expense tracking |
| Users read splits as financial advice | Low | Medium | Show a "general guidance, not advice" notice in the app |
| Trademark conflict over "PocketCap" | Low | High | Run IP India search (Classes 9, 36, 42) before launch |

---
*Status: DRAFT. Requirements only. Implementation planning pending via /plan.*
