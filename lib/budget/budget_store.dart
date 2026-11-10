import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'budget_engine.dart';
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
        version: 2,
        onCreate: (db, _) async {
          await _createV1(db);
          await _addSpends(db);
        },
        // Upgrades only add tables, so a user's saved plan is never touched.
        onUpgrade: (db, from, _) async {
          if (from < 2) await _addSpends(db);
        },
      ),
    );
    return BudgetStore._(db);
  }

  static Future<void> _createV1(Database db) async {
    await db.execute('CREATE TABLE kv (key TEXT PRIMARY KEY, value TEXT NOT NULL)');
    await db.execute('CREATE TABLE day_close (day TEXT PRIMARY KEY, cap INTEGER NOT NULL, spent INTEGER NOT NULL, '
        'next INTEGER NOT NULL, spread INTEGER NOT NULL)');
    await db.execute('CREATE TABLE period_end (start TEXT PRIMARY KEY, end_day TEXT NOT NULL, leftover INTEGER NOT NULL)');
  }

  static Future<void> _addSpends(Database db) async {
    await db.execute('CREATE TABLE spend (id INTEGER PRIMARY KEY AUTOINCREMENT, day TEXT NOT NULL, '
        'amount_paise INTEGER NOT NULL CHECK (amount_paise > 0), category TEXT NOT NULL, '
        "note TEXT NOT NULL DEFAULT '', created_at TEXT NOT NULL)");
    await db.execute('CREATE INDEX spend_day ON spend (day)');
  }

  Future<void> close() => _db.close();

  Future<Settings?> loadSettings() => _get('settings', Settings.fromJson);
  Future<BudgetState?> loadState() => _get('state', BudgetState.fromJson);

  Future<T?> _get<T>(String key, T Function(Map<String, dynamic>) parse) async {
    final rows = await _db.query('kv', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : parse(jsonDecode(rows.first['value'] as String) as Map<String, dynamic>);
  }

  /// Saves everything in one transaction so a crash never leaves half a day closed.
  Future<void> save(Settings s, BudgetState st, List<ClosedDay> closed, List<PeriodEnd> ended) =>
      _db.transaction((tx) async {
        const replace = ConflictAlgorithm.replace;
        await tx.insert('kv', {'key': 'settings', 'value': jsonEncode(s.toJson())}, conflictAlgorithm: replace);
        await tx.insert('kv', {'key': 'state', 'value': jsonEncode(st.toJson())}, conflictAlgorithm: replace);
        for (final c in closed) {
          await tx.insert('day_close',
              {'day': c.day.toIso8601String(), 'cap': c.cap, 'spent': c.spent, 'next': c.next, 'spread': c.spread},
              conflictAlgorithm: replace);
        }
        for (final e in ended) {
          await tx.insert('period_end',
              {'start': e.start.toIso8601String(), 'end_day': e.end.toIso8601String(), 'leftover': e.leftoverToSavings},
              conflictAlgorithm: replace);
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
    final rows = await _db.query('spend',
        where: 'day >= ? AND day < ?',
        whereArgs: [from.toIso8601String(), until.toIso8601String()],
        orderBy: 'created_at, id');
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
