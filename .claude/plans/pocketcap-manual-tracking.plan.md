# Plan: PocketCap Manual Tracking

**Source PRD**: `.claude/prds/pocketcap.prd.md`
**Selected Milestone**: 2 — Manual tracking
**Complexity**: Medium

## Summary
The user logs spends by hand (amount, category, optional note). "₹X left today" goes down as they spend, spends in non-daily categories count toward the monthly needs budget, and the engine closes days using real spend totals instead of ₹0. A Day end screen shows tonight's summary, and around 10 pm the phone shows the summary as a notification. To keep its numbers correct without any background code, the notification is rescheduled with fresh text every time a spend is added or deleted and every time the app opens.

## Patterns to Mirror
| Category | Source | Pattern |
|---|---|---|
| Money | `lib/budget/money.dart` | Integer paise; `parseRupees` for input, `formatInr` for display |
| Pure logic | `lib/budget/rollover.dart`, `budget_engine.dart` | Pure functions with named args; no Flutter imports; unit-tested |
| Storage | `lib/budget/budget_store.dart` | Only the store touches SQLite; multi-row writes in one transaction; `ConflictAlgorithm.replace` |
| Controller | `lib/budget/budget_controller.dart` | Save to storage first, then update memory, then `notifyListeners()` |
| Screens | `lib/screens/plan_screen.dart` | `Key`s on inputs for widget tests; errors shown as plain sentences; save failures shown in a SnackBar |
| Tests | `test/budget/*`, `test/screens/plan_screen_test.dart` | `flutter_test`, one file per module, tall 1× view for forms |

## Key decisions
- **Spends table** (`spend`: id, day, amount_paise, category, note, created_at). The database goes from **v1 to v2 with a migration that only adds the table**, so the plan already saved on your phone is kept.
- **Spends are for today only** in this milestone. Adding or editing an already-closed day needs those days recalculated; that's deferred to milestone 5 (history).
- **Delete with undo** (SnackBar "Deleted · Undo") instead of a confirmation dialog: faster, and nothing is lost by accident.
- **10 pm notification**: `flutter_local_notifications` + `timezone` (2 new packages). Inexact scheduling ("around 10 pm"), so no exact-alarm permission is needed. Android 13+ asks for notification permission the first time.
- **Notification text** comes from one pure function `daySummary(...)`, also used by the Day end screen, so both always match.
- **Store tests** use a real SQLite database on the computer (`sqflite_common_ffi`, dev-only), including a test that a v1 database keeps its data after the upgrade.

## Files to Change
| File | Action | Why |
|---|---|---|
| `pubspec.yaml` | UPDATE | Add `flutter_local_notifications`, `timezone`; dev: `sqflite_common_ffi` |
| `android/app/build.gradle.kts` | UPDATE | Core library desugaring (required by the notifications package) |
| `android/app/src/main/AndroidManifest.xml` | UPDATE | `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, notification receivers |
| `lib/budget/spend.dart` | CREATE | `Spend` model; `dailySpent(spends, dailyCategories)`; `needsSpent(...)` |
| `lib/budget/day_summary.dart` | CREATE | `daySummary(...)` → title + lines (spent, breakdown, over/under, carried, tomorrow's cap, lifestyle left) |
| `lib/budget/budget_store.dart` | UPDATE | v2 migration; `addSpend`, `deleteSpend`, `spendsOn(day)`, `spendsBetween(...)`; open with an injectable path for tests |
| `lib/budget/budget_controller.dart` | UPDATE | Real `spentOn`; `todaySpends`; `addSpend`/`deleteSpend`/`restoreSpend`; calls the notifier after changes |
| `lib/notifications/day_end_notifier.dart` | CREATE | Initialise, ask permission, (re)schedule tonight's 10 pm notification |
| `lib/screens/add_spend_screen.dart` | CREATE | Amount, category chips (daily first, then monthly needs), note, Save |
| `lib/screens/today_screen.dart` | UPDATE | Real spent/left, today's spend list with swipe-to-delete + undo, "Add spend" button, needs bar includes needs spends |
| `lib/screens/day_end_screen.dart` | CREATE | Tonight's summary (same text as the notification) + last night's |
| `lib/main.dart` | UPDATE | Wire the notifier; navigation to Add spend and Day end |
| `test/budget/spend_test.dart` | CREATE | Daily vs needs totals |
| `test/budget/day_summary_test.dart` | CREATE | Under cap / over cap / floor-and-spread / no spends / last day of period |
| `test/budget/budget_store_test.dart` | CREATE | Add/delete/query spends; v1→v2 upgrade keeps settings and state |
| `test/budget/budget_controller_test.dart` | CREATE | Adding a spend lowers today's left; closing uses real spends; notifier is called |
| `test/screens/add_spend_screen_test.dart` | CREATE | Blocks ₹0 / empty / text amounts; saves amount, category, note |

## Tasks
### Task 1: Dependencies + Android setup
- **Action**: add the packages, enable desugaring, add manifest permissions and receivers.
- **Validate**: `flutter build apk --debug` still builds.

### Task 2: Spend model + totals (test first)
- **Validate**: `flutter test test/budget/spend_test.dart`

### Task 3: Day summary text (test first)
- **Action**: pure function using `closeDay` for tomorrow's cap, with the same wording as the prototype ("Nice! You spent ₹220 of ₹300 · ₹80 added to tomorrow").
- **Validate**: `flutter test test/budget/day_summary_test.dart`

### Task 4: Store v2 (test first)
- **Validate**: `flutter test test/budget/budget_store_test.dart` (includes the upgrade test)

### Task 5: Controller (test first)
- **Action**: fake notifier in tests; real store on the in-memory database.
- **Validate**: `flutter test test/budget/budget_controller_test.dart`

### Task 6: Add spend screen (test first)
- **Validate**: `flutter test test/screens/add_spend_screen_test.dart`

### Task 7: Today + Day end screens, notifier, wiring
- **Validate**: `flutter analyze`, `flutter test`

### Task 8: On your phone
- **Action**: install on the A142P. Add 2 spends, check "left today", delete one and undo, open Day end. To test the notification, temporarily schedule it 2 minutes ahead (debug-only button), then remove the button.
- **Validate**: what you see matches a hand calculation; the notification arrives.

## Validation
```bash
flutter analyze
flutter test
flutter build apk --debug
```

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| Upgrade loses the plan saved on your phone | Low | Migration only adds a table; dedicated upgrade test; check on the phone after install |
| Nothing OS battery saver delays or drops the 10 pm notification | Medium | Inexact is fine for "around 10 pm"; test on your phone; add "turn off battery optimisation" guidance later if needed |
| Notification shows stale numbers if the user spends after 10 pm | Low | It's sent at 10 pm with that moment's numbers; spends after that appear in tomorrow's "last night" view |
| `sqflite_common_ffi` doesn't run on Windows test machine | Low | It ships its own SQLite for Windows; fall back to testing the store on the phone if not |
| Forgot to log yesterday's cash | Medium | Not supported in M2 (today only); planned for M5 with recalculation |

## Out of this milestone
SMS/notification capture (M3), incoming money, lending and refunds (M4), full history, editing past days (M5), premium (M6).

## Acceptance
- [ ] All tasks complete
- [ ] `flutter analyze` clean, all tests pass, debug APK builds
- [ ] Your plan from milestone 1 is still there after the update
- [ ] Notification arrives on your phone with the right numbers
