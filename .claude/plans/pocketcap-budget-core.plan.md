# Plan: PocketCap Budget Core

**Source PRD**: `.claude/prds/pocketcap.prd.md`
**Selected Milestone**: 1 — Budget core
**Complexity**: Medium

## Summary
Create the Flutter app and its budget engine. The user enters income, picks a plan (Starter, Wealth Builder or Custom), enters fixed bills and pay date, and chooses which categories use the daily cap. The app shows the split and today's cap. When the date changes, it closes every past day using the rollover rules (carry leftover, 50% floor plus spread, capped by the budget left), so the cap is correct each time the app opens. Spend entry is milestone 2. In this milestone the engine is fully tested with spend amounts, but the UI records no spends yet.

## Patterns to Mirror
| Category | Source | Pattern |
|---|---|---|
| Naming | none, new project | No existing code. Use Dart conventions: `snake_case.dart` files, `UpperCamel` types |
| Errors | none | No existing code. Invalid input is rejected at the form with a plain message; engine functions are pure and assert their inputs |
| Data access | none | No existing code. One small store class wraps SQLite; nothing else touches the database |
| Tests | none | No existing code. `flutter_test`, files under `test/` matching `lib/` paths |
| Reference logic | prototype `closeDay()` (https://claude.ai/artifact/Jrqifr5eyhrV3VkemKbffn) | Rollover rules and the 5 checks it already passes become the first unit tests |

## Key decisions
- **Money as whole paise (`int`)**, never `double`, so rounding never loses money. The remainder from dividing by days stays in the budget left and moves to savings at period end.
- **State**: Flutter's built-in `ChangeNotifier` + `ListenableBuilder`. No state-management package until a screen needs one.
- **Storage**: `sqflite` (the only new dependency) with two tables: `settings` (one row) and `day_close` (one row per closed day). On-device only.
- **Budget period**: from the most recent pay date to the day before the next one. A pay day past the end of the month (e.g. 31 in February) uses that month's last day.
- **Closing days**: automatic on app open/resume. Every day between the last closed day and yesterday is closed in order. No manual "End day" button (that was for the prototype).

## Files to Change
| File | Action | Why |
|---|---|---|
| `pubspec.yaml` etc. | CREATE (`flutter create --org in.pocketcap --platforms android pocketcap`) | Project scaffold, Android only |
| `lib/budget/plan.dart` | CREATE | Plan presets, custom split check (adds up to 100), `split(incomePaise, pct)` |
| `lib/budget/pay_period.dart` | CREATE | Period start/end and days left for a pay day and date, with month-end clamping |
| `lib/budget/rollover.dart` | CREATE | `closeDay(...)` port of the prototype in paise |
| `lib/budget/budget_engine.dart` | CREATE | Catch-up closing of missed days; today's cap; resets at a new period and sends leftover to savings |
| `lib/budget/budget_store.dart` | CREATE | SQLite read/write of settings and day closes |
| `lib/budget/budget_controller.dart` | CREATE | `ChangeNotifier` connecting engine, store and screens |
| `lib/screens/plan_screen.dart` | CREATE | Setup form: income, plan cards, custom %, fixed bills, pay day, daily categories, live preview |
| `lib/screens/today_screen.dart` | CREATE | "₹X left today", cap breakdown (base + carried), period progress |
| `lib/main.dart` | UPDATE | Routes to Plan the first time, then Today; closes missed days on resume |
| `test/budget/plan_test.dart` | CREATE | Split maths, custom validation |
| `test/budget/pay_period_test.dart` | CREATE | Period edges: pay day today, mid-month, 31st in a 30-day month, February, year change |
| `test/budget/rollover_test.dart` | CREATE | The 5 prototype checks plus paise rounding |
| `test/budget/budget_engine_test.dart` | CREATE | Catch-up over several days, new period resets the cap, leftover to savings |
| `test/screens/plan_screen_test.dart` | CREATE | Form blocks a custom split that isn't 100%; preview shows the cap |

## Tasks
### Task 1: Scaffold
- **Action**: `flutter create --org in.pocketcap --platforms android pocketcap` in the existing folder (keep `.claude/`), add `sqflite`, `git init`.
- **Mirror**: Flutter defaults.
- **Validate**: `flutter analyze` and `flutter test` pass on the fresh project.

### Task 2: Plan split (test first)
- **Action**: presets 50/30/20 and 40/20/25/10/5; custom must add up to 100; split income in paise.
- **Mirror**: prototype `PLANS` and `splitIncome`.
- **Validate**: `flutter test test/budget/plan_test.dart`

### Task 3: Pay period (test first)
- **Action**: `periodFor(payDay, date)` gives start, end, total days and days left including today.
- **Validate**: `flutter test test/budget/pay_period_test.dart`

### Task 4: Rollover (test first)
- **Action**: port `closeDay` to integer paise: carry, 50% floor, spread over the remaining days, cap by budget left, 0 once the period ends.
- **Mirror**: prototype `closeDay` and its 5 asserts.
- **Validate**: `flutter test test/budget/rollover_test.dart`

### Task 5: Engine (test first)
- **Action**: given settings, the last close and today's date, close the missed days in order (no spends in this milestone means a spend of 0) and return today's cap. On a new period, reset the base and record the previous period's lifestyle leftover as savings.
- **Validate**: `flutter test test/budget/budget_engine_test.dart`

### Task 6: Store + controller
- **Action**: SQLite tables `settings` and `day_close`; the controller loads, runs the engine, saves and notifies.
- **Validate**: engine tests still pass; covered by the manual run in Task 8.

### Task 7: Screens
- **Action**: Plan screen (form plus live preview, the same copy and warnings as the prototype, the "general guidance, not financial advice" note) and Today screen.
- **Validate**: `flutter test test/screens/plan_screen_test.dart`

### Task 8: Run on device
- **Action**: run on the connected device or emulator, set a plan, change the phone's date forward 2 days, reopen and check the cap carried.
- **Validate**: `flutter run`; the manual check matches a hand calculation.

## Validation
```bash
cd C:\Users\Fluxusforge\pocketcap
flutter analyze
flutter test
flutter build apk --debug
```

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| Changing the pay day or income mid-period produces a confusing cap | Medium | Recalculate the base from the budget left ÷ days left on any settings change; test it |
| The phone's clock or time zone changes cause days to close twice or be skipped | Low | Close by calendar date with a unique key per date; closing is idempotent |
| Paise rounding drifts from the prototype numbers | Low | Tests compare against the prototype values in rupees ×100 |
| `flutter create` in a non-empty folder overwrites `.claude/` | Low | `flutter create` only adds missing files; check `.claude/` is still there after Task 1 |

## Out of this milestone
Spend entry, the 10 pm notification (M2), SMS capture (M3), multiple incomes, refunds and lending (M4), history screen (M5), premium (M6).

## Acceptance
- [ ] All tasks complete
- [ ] `flutter analyze` clean, all tests pass, debug APK builds
- [ ] Rollover numbers match the prototype's worked example
- [ ] Patterns mirrored, not reinvented
