import 'package:flutter/foundation.dart' hide Category;

import '../capture/captured.dart';
import '../notifications/day_end_notifier.dart';
import 'budget_engine.dart';
import 'budget_store.dart';
import 'categories.dart';
import 'day_summary.dart';
import 'pay_period.dart';
import 'spend.dart';

const _oneDay = Duration(days: 1);

class BudgetController extends ChangeNotifier {
  BudgetController(this._store, {this._scheduler, DateTime Function()? now}) : _now = now ?? DateTime.now;

  final BudgetStore _store;
  final DayEndScheduler? _scheduler;
  final DateTime Function() _now;

  Settings? settings;
  BudgetState? state;
  List<Spend> _periodSpends = [];
  ClosedDay? lastNight;
  List<Spend> _lastNightSpends = [];

  /// Payments the phone noticed that still need "what was it?", newest first.
  List<Captured> toTag = [];

  /// Remembered category per To-tag payment id, loaded with the list so the tag sheet draws instantly.
  Map<int, String> suggestions = {};

  /// Tags the user made themselves, shown after the built-in ones.
  List<Category> customCategories = [];

  /// Built-in categories first, then the user's own tags.
  List<Category> get allCategories => [...categories, ...customCategories];

  DateTime get today => dateOnly(_now());
  Set<String> get _daily => settings?.dailyCategories ?? const {};

  List<Spend> get todaySpends => [if (state != null) ..._periodSpends.where((s) => s.day == state!.day)];
  int get spentToday => dailySpent(todaySpends, _daily);
  int get leftToday => (state?.cap ?? 0) - spentToday;
  int get needsSpentThisPeriod => needsSpent(_periodSpends, _daily);

  DaySummary? get tonightSummary {
    final s = settings, st = state;
    return s == null || st == null ? null : tonight(s, st, todaySpends);
  }

  DaySummary? get lastNightSummary {
    final n = lastNight, s = settings, st = state;
    if (n == null || s == null || st == null) return null;
    final p = periodFor(s.payDay, n.day);
    return daySummary(
      cap: n.cap,
      spent: n.spent,
      next: n.next,
      spread: n.spread,
      breakdown: dailyBreakdown(_lastNightSpends, s.dailyCategories),
      lifestyleLeft: p.start == st.periodStart ? s.lifestylePaise - st.lifeSpent : null,
      lastDay: p.end == n.day,
    );
  }

  static const _captureIntro = 'capture_intro_seen';

  /// Whether the first-launch "Automatic tracking" screen has been shown.
  bool captureIntroSeen = false;

  Future<void> finishCaptureIntro() async {
    await _store.setFlag(_captureIntro);
    captureIntroSeen = true;
    notifyListeners();
  }

  Future<void> load() async {
    settings = await _store.loadSettings();
    state = await _store.loadState();
    captureIntroSeen = await _store.flag(_captureIntro);
    customCategories = await _store.loadCustomCategories();
    await refresh();
  }

  /// A new tag of the user's own, kept for future use. It counts in the daily cap,
  /// so the plan screen can untick it later. Settings are saved without rebasing the day.
  Future<Category> createCategory(String label) async {
    final cat = newCustomCategory(label, allCategories);
    await _store.saveCustomCategories([...customCategories, cat]);
    customCategories = [...customCategories, cat];
    final s = settings, st = state;
    if (s != null && st != null) {
      final next = s.copyWith(dailyCategories: {...s.dailyCategories, cat.id});
      await _store.save(next, st, const [], const []);
      settings = next;
    }
    notifyListeners();
    return cat;
  }

  /// Closes days that passed since the app was last open, using the real spends.
  Future<void> refresh() async {
    final s = settings, st = state;
    if (s != null && st != null) {
      // Payments tagged from the notification must land before their day closes.
      for (final cap in await _store.taggedCaptured()) {
        await _store.importCaptured(cap.id, _spendFor(cap, cap.category!));
      }
      if (st.day.isBefore(today)) {
        final totals = <DateTime, int>{};
        for (final x in await _store.spendsBetween(st.day, today)) {
          if (s.dailyCategories.contains(x.category)) totals[x.day] = (totals[x.day] ?? 0) + x.amountPaise;
        }
        final r = advanceTo(s, st, today, (d) => totals[d] ?? 0);
        await _store.save(s, r.state, r.closed, r.periodsEnded);
        state = r.state;
      }
      await _reload();
    }
    notifyListeners();
  }

  Future<void> _reload() async {
    final st = state!;
    _periodSpends = await _store.spendsBetween(st.periodStart, st.day.add(_oneDay));
    lastNight = await _store.lastClosed();
    _lastNightSpends = lastNight == null ? [] : await _store.spendsBetween(lastNight!.day, lastNight!.day.add(_oneDay));
    toTag = await _store.untaggedCaptured();
    suggestions = {for (final cap in toTag) cap.id: ?await suggestedCategory(cap)};
    await _schedule();
  }

  /// A captured payment as a spend. Its own day, unless that day has already closed:
  /// shortcut: closed days are never recalculated, so a late tag counts today (revisit with M5 history edits).
  Spend _spendFor(Captured cap, String category, {String note = ''}) {
    final own = dateOnly(cap.capturedAt);
    final st = state;
    return Spend(
      day: st != null && own.isBefore(st.day) ? st.day : own,
      amountPaise: cap.amountPaise,
      category: category,
      note: note.isNotEmpty ? note : cap.merchant ?? '',
      createdAt: cap.capturedAt,
    );
  }

  /// "What was it?" answered in the app: becomes a spend, and the merchant is remembered.
  /// [note] is the user's own words; empty keeps the merchant name.
  Future<void> tagCaptured(Captured cap, String category, {String note = ''}) async {
    if (state != null && state!.day.isBefore(today)) await refresh(); // app stayed open past midnight
    if (cap.merchant != null) await _store.rememberMerchant(cap.merchant!, category);
    final spend = await _store.importCaptured(cap.id, _spendFor(cap, category, note: note));
    toTag = toTag.where((c) => c.id != cap.id).toList();
    if (spend.day == state?.day) _periodSpends = [..._periodSpends, spend];
    await _schedule();
    notifyListeners();
  }

  /// Not a spend (a transfer to yourself, a duplicate): removed without counting.
  Future<void> dismissCaptured(Captured cap) async {
    await _store.markCaptured(cap.id, CaptureStatus.dismissed);
    toTag = toTag.where((c) => c.id != cap.id).toList();
    notifyListeners();
  }

  /// The category last used for this merchant, to pre-select it.
  Future<String?> suggestedCategory(Captured cap) async => cap.merchant == null ? null : _store.merchantCategory(cap.merchant!);

  /// Last few distinct spends, for one-tap repeat on the Add spend screen.
  Future<List<Spend>> recentSpends() => _store.recentSpends(limit: 5);

  /// Saves first, then updates memory, so a failed write never shows unsaved numbers.
  Future<void> saveSettings(Settings next) async {
    if (state != null && state!.day.isBefore(today)) await refresh();
    final st = state;
    final fresh = st == null ? startPeriod(next, today) : rebase(next, st);
    await _store.save(next, fresh, const [], const []);
    settings = next;
    state = fresh;
    await _reload();
    notifyListeners();
  }

  Future<Spend> addSpend({required int amountPaise, required String category, String note = ''}) async {
    if (amountPaise <= 0) throw ArgumentError.value(amountPaise, 'amountPaise', 'must be above 0');
    if (state != null && state!.day.isBefore(today)) await refresh(); // app stayed open past midnight
    final saved = await _store.addSpend(
      Spend(day: state?.day ?? today, amountPaise: amountPaise, category: category, note: note, createdAt: _now()),
    );
    _periodSpends = [..._periodSpends, saved];
    await _schedule();
    notifyListeners();
    return saved;
  }

  Future<void> deleteSpend(Spend s) async {
    await _store.deleteSpend(s.id!);
    _periodSpends = _periodSpends.where((x) => x.id != s.id).toList();
    await _schedule();
    notifyListeners();
  }

  Future<void> restoreSpend(Spend s) async {
    await _store.restoreSpend(s);
    _periodSpends = [..._periodSpends, s]..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    await _schedule();
    notifyListeners();
  }

  /// Debug-only: shows tonight's summary now, to check notifications work on a phone.
  Future<void> sendTestNotification() async {
    final t = tonightSummary;
    if (t != null) await _scheduler?.showNow(t);
  }

  /// Keeps exactly one pending 10 pm notification with up-to-date numbers.
  Future<void> _schedule() async {
    final sch = _scheduler, s = settings, st = state;
    if (sch == null || s == null || st == null) return;
    final now = _now();
    var at = DateTime(now.year, now.month, now.day, 22);
    DaySummary summary;
    if (now.isBefore(at)) {
      summary = tonight(s, st, todaySpends);
    } else {
      // Past 10 pm: schedule tomorrow's, assuming nothing is logged yet. Any spend reschedules it.
      at = DateTime(now.year, now.month, now.day + 1, 22);
      final spent = spentToday;
      final r = advanceTo(s, st, st.day.add(_oneDay), (_) => spent);
      summary = tonight(s, r.state, const []);
    }
    try {
      await sch.scheduleAt(at, summary);
    } catch (e) {
      debugPrint('Day-end notification not scheduled: $e'); // a missed reminder must not block saving spends
    }
  }
}
