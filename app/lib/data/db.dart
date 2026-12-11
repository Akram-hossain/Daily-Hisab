import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Schema version 4. Every future change gets a numbered step in
/// [_migrate] and never an edit to [_v1] — the only way an installed app
/// keeps its data.
const int schemaVersion = 4;

/// The categories a new install starts with: enough to record a normal day
/// without stopping to set anything up, and all of them editable or
/// hideable afterwards in Settings.
const defaultExpenseCategories = [
  ['bike_oil', 'Bike oil', 'বাইকের তেল', 'travel', 'blue'],
  ['bike_service', 'Bike servicing', 'বাইক সার্ভিসিং', 'travel', 'lilac'],
  ['eating_out', 'Eating out', 'বাইরে খাওয়া', 'food', 'amber'],
  ['given_home', 'Given at home', 'বাড়িতে দেওয়া', 'family', 'jade'],
  ['groceries', 'Bazar', 'বাজার করা', 'bazar', 'jade'],
  ['snacks', 'Snacks and bits', 'নাস্তা ও টুকিটাকি', 'more', 'grey'],
];

const defaultIncomeCategories = [
  ['salary', 'Salary', 'বেতন', 'wage', 'jade'],
  ['bonus', 'Bonus', 'বোনাস', 'gift', 'amber'],
  ['freelancing', 'Freelancing', 'ফ্রিল্যান্সিং', 'biz', 'blue'],
  ['part_time', 'Part-time job', 'পার্ট টাইম কাজ', 'wage', 'lilac'],
  ['overtime', 'Overtime', 'ওভারটাইম', 'wage', 'jade'],
  ['selling', 'Selling something', 'কিছু বিক্রি', 'biz', 'amber'],
];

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
        await _v3(db);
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
    if (from < 4) {
      // The categories that used to be defaults and no longer are. They
      // are hidden rather than deleted: an entry may still point at one,
      // and a hidden category keeps showing on the entries it already has
      // while staying out of the picker. Unhiding is one tap in Settings.
      await db.update(
        'categories',
        {'is_archived': 1},
        where: "key IN ('transport', 'bills', 'other', 'business', "
            "'other_income')",
      );
    }
    if (from < 3) {
      // Debts and the info book. Both are additions, so an upgrade only
      // creates the tables and leaves every existing row where it is.
      await _v3(db);
    }
    if (from < 2) {
      // The defaults changed. Only the missing ones are added: a category
      // already there may have entries against it, or a name its owner
      // edited, and an upgrade has no business touching either.
      await _writeCategories(db, onlyMissing: true);
    }
  }

  /// Debts owed in either direction, and the info book: the few details
  /// worth keeping beside the money — a bank account, a bike's papers.
  /// Both soft-delete, like transactions, so a slip is recoverable.
  static Future<void> _v3(Database db) async {
    await db.execute('''
      CREATE TABLE debts (
        id           INTEGER PRIMARY KEY AUTOINCREMENT,
        person       TEXT    NOT NULL,
        amount_minor INTEGER NOT NULL,
        direction    TEXT    NOT NULL,
        occurred_on  TEXT    NOT NULL,
        due_on       TEXT,
        note         TEXT,
        settled_on   TEXT,
        created_at   INTEGER NOT NULL,
        updated_at   INTEGER NOT NULL,
        deleted_at   INTEGER
      )''');
    await db.execute(
        'CREATE INDEX idx_debts_open ON debts (deleted_at, settled_on)');
    await db.execute('''
      CREATE TABLE notes (
        id         INTEGER PRIMARY KEY AUTOINCREMENT,
        title      TEXT    NOT NULL,
        kind       TEXT    NOT NULL,
        body       TEXT    NOT NULL,
        sort_order INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL,
        updated_at INTEGER NOT NULL,
        deleted_at INTEGER
      )''');
  }

  /// Writes the default categories. With [onlyMissing] it adds the ones
  /// whose key is not in the table yet and leaves everything else alone,
  /// which is what an upgrade needs; a fresh database simply has none of
  /// them, so the same code seeds it.
  static Future<void> _writeCategories(
    Database db, {
    bool onlyMissing = false,
  }) async {
    final present = <String>{};
    var nextExpense = 0;
    var nextIncome = 0;
    if (onlyMissing) {
      final rows = await db.query('categories',
          columns: ['key', 'kind', 'sort_order']);
      for (final r in rows) {
        present.add(r['key'] as String);
        final order = (r['sort_order'] as int? ?? 0) + 1;
        if (r['kind'] == 'income') {
          if (order > nextIncome) nextIncome = order;
        } else {
          if (order > nextExpense) nextExpense = order;
        }
      }
    }

    final batch = db.batch();
    for (final (kind, list) in [
      ('expense', defaultExpenseCategories),
      ('income', defaultIncomeCategories),
    ]) {
      var order = kind == 'income' ? nextIncome : nextExpense;
      for (final c in list) {
        if (present.contains(c[0])) continue;
        batch.insert('categories', {
          'key': c[0],
          'name_en': c[1],
          'name_bn': c[2],
          'kind': kind,
          'icon': c[3],
          'color': c[4],
          'sort_order': order++,
        });
      }
    }
    await batch.commit(noResult: true);
  }

  /// Seeds a database that has just been emptied — the same defaults a
  /// fresh install gets. Settings calls this after a full delete.
  static Future<void> seedDefaults(Database db) => _seed(db);

  static Future<void> _seed(Database db) async {
    await _writeCategories(db);

    final batch = db.batch();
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
