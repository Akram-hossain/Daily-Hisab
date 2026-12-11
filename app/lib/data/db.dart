import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Schema version 1. Every future change gets a numbered step in
/// [_migrate] and never an edit to [_v1] — the only way an installed app
/// keeps its data.
const int schemaVersion = 1;

class Db {
  Db._();

  static final Db instance = Db._();

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<String> path() async =>
      p.join(await getDatabasesPath(), 'daily_hisab.db');

  Future<Database> _open() async {
    return openDatabase(
      await path(),
      version: schemaVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await _v1(db);
        await _seed(db);
      },
      onUpgrade: _migrate,
    );
  }

  Future<void> close() async {
    await _db?.close();
    _db = null;
  }

  /// Replaces the live database file with another one (restore).
  Future<void> reopen() async {
    await close();
    _db = await _open();
  }

  static Future<void> _v1(Database db) async {
    await db.execute('''
      CREATE TABLE categories (
        id          INTEGER PRIMARY KEY AUTOINCREMENT,
        key         TEXT    NOT NULL UNIQUE,
        name_en     TEXT    NOT NULL,
        name_bn     TEXT    NOT NULL,
        kind        TEXT    NOT NULL CHECK (kind IN ('expense','income')),
        icon        TEXT    NOT NULL,
        color       TEXT    NOT NULL,
        sort_order  INTEGER NOT NULL DEFAULT 0,
        is_archived INTEGER NOT NULL DEFAULT 0
      )''');

    await db.execute('''
      CREATE TABLE accounts (
        id   INTEGER PRIMARY KEY AUTOINCREMENT,
        key  TEXT    NOT NULL UNIQUE,
        name TEXT    NOT NULL
      )''');

    await db.execute('''
      CREATE TABLE transactions (
        id            INTEGER PRIMARY KEY AUTOINCREMENT,
        amount_minor  INTEGER NOT NULL CHECK (amount_minor > 0),
        kind          TEXT    NOT NULL CHECK (kind IN ('expense','income')),
        category_id   INTEGER NOT NULL REFERENCES categories(id),
        account_id    INTEGER REFERENCES accounts(id),
        occurred_on   TEXT    NOT NULL,
        occurred_at   INTEGER NOT NULL,
        note          TEXT,
        created_at    INTEGER NOT NULL,
        updated_at    INTEGER NOT NULL,
        deleted_at    INTEGER
      )''');

    // The three reads the app does constantly: a day, a month, a category.
    await db.execute(
        'CREATE INDEX idx_txn_day ON transactions(occurred_on, deleted_at)');
    await db.execute(
        'CREATE INDEX idx_txn_cat ON transactions(category_id, occurred_on)');

    await db.execute('''
      CREATE TABLE budgets (
        id             INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id    INTEGER REFERENCES categories(id),
        amount_minor   INTEGER NOT NULL CHECK (amount_minor >= 0),
        period         TEXT    NOT NULL DEFAULT 'month',
        effective_from TEXT    NOT NULL,
        effective_to   TEXT
      )''');

    await db.execute('''
      CREATE TABLE settings (
        key   TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )''');
  }

  static Future<void> _migrate(Database db, int from, int to) async {
    // for (var v = from + 1; v <= to; v++) { ... }
    // Nothing yet: v1 is the first shipped schema.
  }

  static Future<void> _seed(Database db) async {
    const expense = [
      ['groceries', 'Bazar', 'বাজার', 'bazar', 'jade'],
      ['eating_out', 'Eating out', 'বাইরে খাওয়া', 'food', 'amber'],
      ['transport', 'Transport', 'যাতায়াত', 'travel', 'blue'],
      ['bills', 'Bills', 'বিল', 'bill', 'lilac'],
      ['other', 'Other', 'অন্যান্য', 'more', 'grey'],
    ];
    const income = [
      ['salary', 'Salary', 'বেতন', 'wage', 'jade'],
      ['business', 'Business', 'ব্যবসা', 'biz', 'jade'],
      ['other_income', 'Other', 'অন্যান্য', 'more', 'grey'],
    ];

    final batch = db.batch();
    var order = 0;
    for (final c in expense) {
      batch.insert('categories', {
        'key': c[0],
        'name_en': c[1],
        'name_bn': c[2],
        'kind': 'expense',
        'icon': c[3],
        'color': c[4],
        'sort_order': order++,
      });
    }
    order = 0;
    for (final c in income) {
      batch.insert('categories', {
        'key': c[0],
        'name_en': c[1],
        'name_bn': c[2],
        'kind': 'income',
        'icon': c[3],
        'color': c[4],
        'sort_order': order++,
      });
    }
    for (final a in const [
      ['cash', 'Cash'],
      ['bkash', 'bKash'],
      ['bank', 'Bank'],
    ]) {
      batch.insert('accounts', {'key': a[0], 'name': a[1]});
    }
    batch.insert('settings', {'key': 'month_start_day', 'value': '1'});
    batch.insert('settings', {'key': 'currency', 'value': 'BDT'});
    batch.insert('settings', {'key': 'schema_born', 'value': '$schemaVersion'});
    await batch.commit(noResult: true);
  }
}
