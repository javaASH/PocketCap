# TDD Evidence: PocketCap Budget Core (Milestone 1)

**Source plan**: `.claude/plans/pocketcap-budget-core.plan.md`
**Date**: 2026-11-10 · Flutter 3.47.9 · runner `flutter test`

## User journeys (from plan)
- As a salaried user, I want to enter my salary and pick a plan, so I can see how much goes to needs, lifestyle and savings.
- As a user, I want a daily cap that carries leftovers forward and absorbs overspends gently, so one bad day doesn't ruin the month.
- As a user paid mid-month, I want the budget to follow my pay date, so the cap matches when money actually arrives.

## RED / GREEN
| Stage | Command | Result |
|---|---|---|
| RED (engine) | `flutter test test/budget` | Compile-time RED: `Error when reading 'lib/budget/*.dart'` for all 5 files, because the modules didn't exist yet |
| GREEN (engine) | `flutter test test/budget` | `+40: All tests passed!` |
| RED (screen) | `flutter test test/screens` | Compile-time RED: `Error when reading 'lib/screens/plan_screen.dart'` |
| GREEN (all) | `flutter test` | `+44: All tests passed!` |
| Lint | `flutter analyze` | `No issues found!` (after fixing 1 info: `use_null_aware_elements`) |

## Test specification
| # | What is guaranteed | Test | Type | Result |
|---|---|---|---|---|
| 1 | Starter = 50/30/20, Wealth Builder = 40/20/25/10/5, both add up to 100 | `test/budget/plan_test.dart` presets | unit | PASS |
| 2 | Custom split must add up to 100; the message names the actual total; negatives rejected | plan_test validatePercentages | unit | PASS |
| 3 | ₹30,000 splits to ₹15,000 / ₹9,000 / ₹6,000; no paisa lost on odd incomes | plan_test splitIncome | unit | PASS |
| 4 | Pay period runs pay date to pay date; pay day 31 clamps in Feb; crosses the new year; time of day ignored; pay day outside 1–31 rejected | `test/budget/pay_period_test.dart` | unit | PASS |
| 5 | Prototype worked example: ₹300 base → ₹380 → ₹180 → ₹150 floor with ₹270 spread | `test/budget/rollover_test.dart` | unit | PASS |
| 6 | Cap never exceeds lifestyle money left; zero when the period is over or overspent; base never negative; spread rounds up | rollover_test | unit | PASS |
| 7 | ₹ formatting uses Indian grouping (₹1,00,00,000); rupee input parsing rejects invalid and negative values | `test/budget/money_test.dart` | unit | PASS |
| 8 | Start on payday gives life ÷ period days; mid-period start spreads over the days left | `test/budget/budget_engine_test.dart` | unit | PASS |
| 9 | Missed days close in order; closing is idempotent | budget_engine_test | unit | PASS |
| 10 | Payday starts a new period; lifestyle leftover goes to savings (0 if overspent) | budget_engine_test | unit | PASS |
| 11 | Income or pay-day change mid-period recalculates from what's left | budget_engine_test | unit | PASS |
| 12 | Plan screen previews ₹9,000 lifestyle and a ₹300/day cap and saves the right settings | `test/screens/plan_screen_test.dart` | widget | PASS |
| 13 | Plan screen blocks a 90% custom split, missing salary; warns when bills exceed needs | plan_screen_test | widget | PASS |

## Known gaps
- `BudgetStore` (SQLite) and `BudgetController` have no automated tests. They're covered by the manual on-device check (plan Task 8), which needs a device run.
- `TodayScreen` has no widget test. It only displays engine values that are already tested.
- Coverage % not measured yet.
- Spends are always ₹0 in this milestone (`BudgetController._spentOn`), so on device the cap can only grow. Real spends arrive in milestone 2.
- No git checkpoint commits: the user hasn't asked for commits. The repo was initialised but nothing is committed.
