# TDD Evidence: PocketCap Manual Tracking (Milestone 2)

**Source plan**: `.claude/plans/pocketcap-manual-tracking.plan.md`
**Date**: 2026-11-10 · Flutter 3.47.9 · runner `flutter test`

## RED / GREEN
| Stage | Command | Result |
|---|---|---|
| RED | `flutter test` on the 5 new test files | Compile-time RED: `Error when reading 'lib/budget/spend.dart'`, `'lib/budget/day_summary.dart'`; `No named parameter with the name 'path'`; `The method 'addSpend' isn't defined for the type 'BudgetStore'` |
| GREEN | `flutter test` | `+70: All tests passed!` (44 from M1 + 26 new) |
| Lint | `flutter analyze` | `No issues found!` (after fixing 2 infos) |
| Build | `flutter build apk --debug` | exit 0 (installed Android SDK Platform 37 on the way) |

## Test specification
| # | What is guaranteed | Test | Type | Result |
|---|---|---|---|---|
| 1 | Daily-cap vs monthly-needs totals; breakdown in first-spent order | `test/budget/spend_test.dart` | unit | PASS |
| 2 | Summary wording: under cap, over cap with floor + spread, nothing logged, last day of period | `test/budget/day_summary_test.dart` | unit | PASS |
| 3 | `tonight()` ignores needs spends and matches the prototype (₹220 of ₹300 → ₹380) | day_summary_test | unit | PASS |
| 4 | Spends saved, read back by day, deleted and restored with the same id | `test/budget/budget_store_test.dart` | integration (SQLite) | PASS |
| 5 | **A milestone 1 (v1) database keeps its saved plan and state after upgrading to v2** | budget_store_test | integration (SQLite) | PASS |
| 6 | Daily spend lowers "left today"; needs spend doesn't; needs total tracked | `test/budget/budget_controller_test.dart` | integration | PASS |
| 7 | Closing a day uses real spends; "last night" is recorded | budget_controller_test | integration | PASS |
| 8 | Each spend reschedules the 10 pm notification with fresh numbers; after 10 pm it schedules tomorrow's | budget_controller_test | integration | PASS |
| 9 | Delete + undo; spends after midnight go to the new day; ₹0 rejected | budget_controller_test | integration | PASS |
| 10 | Add spend screen: saves paise/category/trimmed note; blocks empty, 0, text, missing category; shows monthly needs separately | `test/screens/add_spend_screen_test.dart` | widget | PASS |

## Known gaps
- `LocalDayEndScheduler` (the real Android notification) has no automated test. It must be checked on the phone with the debug-only "Send a test notification" button on the Day end screen.
- `TodayScreen` and `DayEndScreen` have no widget tests; they show controller values that are tested.
- On-device check (plan Task 8) still pending: the phone was disconnected when installing.
- Spends can only be added for today (by design for M2; past-day edits are M5).
- No git commits yet (not requested).
