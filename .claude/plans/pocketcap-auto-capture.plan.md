# Plan: PocketCap Automatic Capture + Faster Entry

**Source PRD**: `.claude/prds/pocketcap.prd.md`
**Selected Milestone**: 3 — Automatic capture
**Complexity**: Large (first native Android code)

## Summary
When the user pays by UPI or card, PocketCap notices the payment from the bank SMS or the payment app's notification and, within seconds, shows its own notification: "₹180 to Third Wave Coffee. What was it?" with one-tap category buttons. Tapping a button saves the spend without opening the app. Payments not tagged from the notification wait in a "To tag" list on the home screen. Manual entry gets faster: categories remembered per merchant, and one-tap "repeat" of recent spends.

## How it works
```
Bank SMS ─────────┐                         ┌─ [☕ Coffee] [🚕 Commute] [More…]  (notification buttons)
                  ├─> Kotlin: parse ─> queue ┤
GPay/PhonePe/     │   (amount, merchant,     └─ "To tag" list in the app (Dart reads the queue on open)
Paytm notification┘    time, source)
```
- **Why parse in Kotlin, not Dart:** the payment arrives while the app is closed. Kotlin code runs straight away without starting Flutter, so the prompt appears in seconds and the battery cost is low.
- **The queue** is a small table in the app's own SQLite database (the same file Dart uses), holding only amount, merchant, time, source and the chosen category. **SMS text is never stored.**
- On app open, Dart **imports the queue before closing past days**, so captured spends always count on the right day.
- **Duplicates:** one payment often produces both an SMS and a GPay notification. Same amount within 3 minutes counts as one payment.
- **Money in (credits) is ignored** in this milestone. Salary, refunds and repayments are milestone 4.

## Permissions and Play policy (from the PRD decision)
- `RECEIVE_SMS` only (not `READ_SMS`): new messages as they arrive, no reading the inbox.
- Notification access (Android settings switch) for GPay/PhonePe/Paytm, as the fallback if Play refuses SMS.
- A **disclosure screen** before either permission: what is read, what is kept (amount, merchant, time), what is never kept (message text, OTPs), and that nothing leaves the phone. Both are optional; manual entry always works.
- Only messages that look like bank debits are parsed; OTPs and everything else are dropped immediately.

## Faster manual entry
- **Merchant memory:** once you tag "Third Wave Coffee" as Coffee, the next payment there is pre-selected (one tap to confirm, or change it).
- **Repeat recent:** the Add spend screen shows your last 5 distinct spends as chips ("₹60 Chai Point"); one tap fills amount, category and note.

## Files to Change
| File | Action | Why |
|---|---|---|
| `android/app/src/main/kotlin/.../capture/PaymentParser.kt` | CREATE | Pure parser: SMS / app-notification text → `Payment(amountPaise, merchant, isDebit, source)` or null |
| `.../capture/SmsReceiver.kt` | CREATE | `SMS_RECEIVED` broadcast → parse → queue → prompt |
| `.../capture/PaymentNotificationListener.kt` | CREATE | `NotificationListenerService` for GPay/PhonePe/Paytm packages |
| `.../capture/CaptureQueue.kt` | CREATE | Insert into / dedupe in the `captured` table |
| `.../capture/TagPrompt.kt` | CREATE | The "What was it?" notification with category action buttons; action receiver records the tag |
| `.../MainActivity.kt` | UPDATE | MethodChannel: permission status/requests, open notification-access settings |
| `android/app/src/test/kotlin/.../PaymentParserTest.kt` | CREATE | JUnit tests for the parser |
| `AndroidManifest.xml` | UPDATE | `RECEIVE_SMS`, receiver, listener service, action receiver |
| `lib/budget/budget_store.dart` | UPDATE | DB v3: `captured` table (+ `merchant_category` table); read/mark imported |
| `lib/budget/budget_controller.dart` | UPDATE | Import queue on load/resume; `toTag` list; `tagCaptured`; merchant memory; recent spends |
| `lib/capture/capture_channel.dart` | CREATE | Dart side of the MethodChannel |
| `lib/screens/capture_setup_screen.dart` | CREATE | Disclosure + turn on SMS / notification access (from the menu panel) |
| `lib/screens/today_screen.dart` | UPDATE | "To tag" card above today's spends |
| `lib/screens/add_spend_screen.dart` | UPDATE | Repeat-recent chips; pre-selected category from merchant memory |
| Tests (Dart) | CREATE/UPDATE | store v2→v3 upgrade keeps data; import + dedupe; tagging; merchant memory; recent spends; disclosure screen; To-tag card |

## Tasks (each test-first)
1. **Parser (Kotlin, JUnit):** debit SMS from major banks and UPI apps; credits recognised but ignored; OTPs and promos rejected; amounts with commas/decimals; merchant from "to X", "at X", "VPA x@y", "Info: X".
2. **Store v3:** `captured` and `merchant_category` tables; upgrade test from v2 keeps settings, state and spends.
3. **Controller:** import queue before closing days; dedupe; tag → spend; merchant memory; recent spends.
4. **Native capture:** receiver, listener, queue writes, tag prompt with actions.
5. **Screens:** disclosure/setup, To-tag card, repeat chips, merchant pre-select.
6. **On your phone:** real payment (₹1 UPI to a friend or yourself) → prompt within seconds → one tap → appears in the app.

## Validation
```bash
flutter analyze
tool\docker_test.ps1                     # Dart tests (Smart App Control blocks the Windows runner)
android\gradlew -p android testDebugUnitTest   # Kotlin parser tests
flutter build apk --debug
```

## Risks
| Risk | Likelihood | Mitigation |
|---|---|---|
| Bank SMS formats vary; parser misses or misreads | High | Test with **your real bank SMS (redacted)**; unknown formats are dropped, never guessed; manual entry always works |
| Nothing OS kills the listener / delays the receiver | Medium | Battery "Unrestricted" guidance on the setup screen; queue survives restarts |
| Double-counting (SMS + app notification) | Medium | 3-minute same-amount dedupe, tested |
| Play rejects RECEIVE_SMS | Medium | Notification listener works without it; feature is optional |
| Kotlin and Dart both touch the same SQLite file | Low | Kotlin only inserts/updates `captured`; Dart only reads/marks it; SQLite handles the locking |
| Kotlin tests blocked by Smart App Control like `flutter_tester.exe` | Low | Gradle runs on the signed JDK; if blocked, run them in the Docker image |

## Out of this milestone
Money received (salary, refunds, friend repayments) and lending (M4); editing past days (M5); premium (M6); reading old SMS from the inbox.

## Acceptance
- [ ] All tasks complete; Dart and Kotlin tests pass; analyzer clean; APK builds
- [ ] A real UPI payment on your phone produces the prompt and a one-tap spend
- [ ] Your existing plan and spends survive the database upgrade
