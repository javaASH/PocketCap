import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../capture/captured.dart';
import 'budget_engine.dart';
import 'categories.dart';
import 'spend.dart';

/// On-device storage. Nothing else touches the database.
class BudgetStore {
  BudgetStore._(this._db);
  final Database _db;

  /// [path] and [factory] are for tests; the app uses the default database location.
  static Future<BudgetStore> open({String? path, DatabaseFactory? factory}) async {
    final db = await (factory ?? databaseFactory).openDatabase(
      path ?? '${await getDatabasesPath()}/pocketcap.db',
      options: OpenDatabaseOptions(
        version: 3,
        onCreate: (db, _) async {
          await _createV1(db);
          await _addSpends(db);
          await _addCapture(db);
        },
        // Upgrades only add tables, so a user's saved plan is never touched.
        onUpgrade: (db, from, _) async {
          if (from < 2) await _addSpends(db);
          if (from < 3) await _addCapture(db);
        },
      ),
    );
    return BudgetStore._(db);
  }

  static Future<void> _createV1(Database db) async {
    await db.execute('CREATE TABLE kv (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
    await db.execute(
      'CREATE TABLE day_close (day TEXT PRIMARY KEY, cap INTEGER NOT NULL, spent INTEGER NOT NULL, '
      'next INTEGER NOT NULL, spread INTEGER NOT NULL)',
    );
    await db.execute('CREATE TABLE period_end (start TEXT PRIMARY KEY, end_day TEXT NOT NULL, leftover INTEGER NOT NULL)');
  }

  static Future<void> _addSpends(Database db) async {
    await db.execute(
      'CREATE TABLE spend (id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT NOT NULL, '
      'amount_paise INTEGER NOT NULL CHECK (amount_paise > 0), category TEXT NOT NULL, '
      "note TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL)",
    );
    await db.execute('CREATE INDEX spend_day ON spend (day)');
  }

  /// v3. The Kotlin side (android/.../capture/CaptureQueue.kt) inserts into `captured` and may set
  /// `category` from the notification buttons; Dart turns rows into spends. Keep both in sync.
  static Future<void> _addCapture(Database db) async {
    await db.execute(
      'CREATE TABLE captured (id INTEGER PRIMARY KEY AUTOINCREMENT, captured_at TEXT NOT NULL, '
      'amount_paise INTEGER NOT NULL CHECK (amount_paise > 0), merchant TEXT, source TEXT NOT NULL, '
      "category TEXT, status TEXT NOT NULL DEFAULT 'new')",
    );
    await db.execute('CREATE INDEX captured_status ON captured (status)');
    await db.execute('CREATE TABLE merchant_category (merchant_key TEXT PRIMARY KEY, category TEXT NOT NULL)');
  }

  Future<void> close() => _db.close();

  Future<Settings?> loadSettings() => _get('settings', Settings.fromJson);
  Future<BudgetState?> loadState() => _get('state', BudgetState.fromJson);

  /// Light / dark choice ('light', 'dark' or 'system'); null until the user picks one.
  /// One-time markers such as "first-launch screen seen".
  Future<bool> flag(String key) async => (await _db.query('kv', where: 'key = ?', whereArgs: ['flag:$key'])).isNotEmpty;

  Future<void> setFlag(String key) => _db.insert('kv', {'key': 'flag:$key', 'value': '1'}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<String?> loadThemeMode() async {
    final rows = await _db.query('kv', where: 'key = ?', whereArgs: ['theme']);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  Future<void> saveThemeMode(String name) =>
      _db.insert('kv', {'key': 'theme', 'value': name}, conflictAlgorithm: ConflictAlgorithm.replace);

  /// Tags the user made themselves, kept as one JSON list so no schema change is needed.
  Future<List<Category>> loadCustomCategories() async {
    final rows = await _db.query('kv', where: 'key = ?', whereArgs: ['custom_categories']);
    if (rows.isEmpty) return [];
    final list = jsonDecode(rows.first['value'] as String) as List;
    return [for (final j in list) categoryFromJson((j as Map).cast<String, dynamic>())];
  }

  Future<void> saveCustomCategories(List<Category> cats) => _db.insert('kv', {
    'key': 'custom_categories',
    'value': jsonEncode([for (final c in cats) categoryToJson(c)]),
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<T?> _get<T>(String key, T Function(Map<String, dynamic>) parse) async {
    final rows = await _db.query('kv', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : parse(jsonDecode(rows.first['value'] as String) as Map<String, dynamic>);
  }

  /// Saves everything in one transaction so a crash never leaves half a day closed.
  Future<void> save(Settings s, BudgetState st, List<ClosedDay> closed, List<PeriodEnd> ended) => _db.transaction((tx) async {
    const replace = ConflictAlgorithm.replace;
    await tx.insert('kv', {'key': 'settings', 'value': jsonEncode(s.toJson())}, conflictAlgorithm: replace);
    await tx.insert('kv', {'key': 'state', 'value': jsonEncode(st.toJson())}, conflictAlgorithm: replace);
    for (final c in closed) {
      await tx.insert('day_close', {
        'day': c.day.toIso8601String(),
        'cap': c.cap,
        'spent': c.spent,
        'next': c.next,
        'spread': c.spread,
      }, conflictAlgorithm: replace);
    }
    for (final e in ended) {
      await tx.insert('period_end', {
        'start': e.start.toIso8601String(),
        'end_day': e.end.toIso8601String(),
        'leftover': e.leftoverToSavings,
      }, conflictAlgorithm: replace);
    }
  });

  Map<String, Object?> _row(Spend s) => {
    if (s.id != null) 'id': s.id,
    'day': s.day.toIso8601String(),
    'amount_paise': s.amountPaise,
    'category': s.category,
    'note': s.note,
    'created_at': s.createdAt.toIso8601String(),
  };

  Future<Spend> addSpend(Spend s) async => s.withId(await _db.insert('spend', _row(s)));

  Future<void> deleteSpend(int id) => _db.delete('spend', where: 'id = ?', whereArgs: [id]);

  /// Undo for [deleteSpend]: puts the spend back with its original id.
  Future<void> restoreSpend(Spend s) => _db.insert('spend', _row(s), conflictAlgorithm: ConflictAlgorithm.replace);

  /// Spends with day in [from, until), oldest first.
  Future<List<Spend>> spendsBetween(DateTime from, DateTime until) async {
    final rows = await _db.query(
      'spend',
      where: 'day >= ? AND day < ?',
      whereArgs: [from.toIso8601String(), until.toIso8601String()],
      orderBy: 'created_at, id',
    );
    return [
      for (final r in rows)
        Spend(
          id: r['id'] as int,
          day: DateTime.parse(r['day'] as String),
          amountPaise: r['amount_paise'] as int,
          category: r['category'] as String,
          note: r['note'] as String,
          createdAt: DateTime.parse(r['created_at'] as String),
        ),
    ];
  }

  // ---- Captured payments ----

  /// What the Kotlin side writes when a payment arrives. Also used by tests.
  Future<int> insertCaptured({
    required int amountPaise,
    required String? merchant,
    required String source,
    required DateTime capturedAt,
    String? category,
  }) => _db.insert('captured', {
    'captured_at': capturedAt.toIso8601String(),
    'amount_paise': amountPaise,
    'merchant': merchant,
    'source': source,
    'category': category,
    'status': CaptureStatus.pending.db,
  });

  Future<List<Captured>> _captured(String where) async => [
    for (final r in await _db.query(
      'captured',
      where: 'status = ? AND $where',
      whereArgs: [CaptureStatus.pending.db],
      orderBy: 'captured_at DESC, id DESC',
    ))
      Captured(
        id: r['id'] as int,
        capturedAt: DateTime.parse(r['captured_at'] as String),
        amountPaise: r['amount_paise'] as int,
        merchant: r['merchant'] as String?,
        source: r['source'] as String,
        category: r['category'] as String?,
      ),
  ];

  /// Waiting for the user to say what they were (the To-tag list), newest first.
  Future<List<Captured>> untaggedCaptured() => _captured('category IS NULL');

  /// Tagged from the notification, not yet turned into spends.
  Future<List<Captured>> taggedCaptured() => _captured('category IS NOT NULL');

  Future<void> markCaptured(int id, CaptureStatus status) =>
      _db.update('captured', {'status': status.db}, where: 'id = ?', whereArgs: [id]);

  /// Turns a captured payment into a spend, in one transaction so it can never be imported twice.
  Future<Spend> importCaptured(int capturedId, Spend spend) => _db.transaction((tx) async {
    final id = await tx.insert('spend', _row(spend));
    await tx.update('captured', {'status': CaptureStatus.imported.db}, where: 'id = ?', whereArgs: [capturedId]);
    return spend.withId(id);
  });

  static String _merchantKey(String merchant) => merchant.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');

  Future<void> rememberMerchant(String merchant, String category) => _db.insert('merchant_category', {
    'merchant_key': _merchantKey(merchant),
    'category': category,
  }, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<String?> merchantCategory(String merchant) async {
    final rows = await _db.query('merchant_category', where: 'merchant_key = ?', whereArgs: [_merchantKey(merchant)]);
    return rows.isEmpty ? null : rows.first['category'] as String;
  }

  /// Most recent distinct spends (same amount, category and note count once), newest first.
  Future<List<Spend>> recentSpends({int limit = 5}) async => [
    for (final r in await _db.rawQuery(
      'SELECT amount_paise, category, note, MAX(created_at) AS last FROM spend '
      'GROUP BY amount_paise, category, note ORDER BY last DESC LIMIT ?',
      [limit],
    ))
      Spend(
        day: DateTime.parse(r['last'] as String),
        amountPaise: r['amount_paise'] as int,
        category: r['category'] as String,
        note: r['note'] as String,
        createdAt: DateTime.parse(r['last'] as String),
      ),
  ];

  Future<ClosedDay?> lastClosed() async {
    final rows = await _db.query('day_close', orderBy: 'day DESC', limit: 1);
    if (rows.isEmpty) return null;
    final r = rows.first;
    return ClosedDay(
      day: DateTime.parse(r['day'] as String),
      cap: r['cap'] as int,
      spent: r['spent'] as int,
      next: r['next'] as int,
      spread: r['spread'] as int,
    );
  }
}
