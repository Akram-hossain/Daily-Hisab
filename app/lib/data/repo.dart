// `show` rather than a bare import: foundation also exports a Category,
// which would make every mention of our own Category ambiguous.
import 'package:flutter/foundation.dart' show ChangeNotifier;
import 'package:sqflite/sqflite.dart';

import 'db.dart';
import 'models.dart';

String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

DateTime startOfMonth(DateTime d, int monthStartDay) {
  if (d.day >= monthStartDay) {
    return DateTime(d.year, d.month, monthStartDay);
  }
  final prev = DateTime(d.year, d.month - 1, 1);
  return DateTime(prev.year, prev.month, monthStartDay);
}

DateTime endOfMonthWindow(DateTime start) =>
    DateTime(start.year, start.month + 1, start.day)
        .subtract(const Duration(days: 1));

/// Everything the UI reads goes through here, and every write bumps
/// [revision] so open screens rebuild. One notifier is enough for an app
/// this size — no state-management library earns its keep yet.
class Repo extends ChangeNotifier {
  Repo._();

  static final Repo instance = Repo._();

  int monthStartDay = 1;

  Future<Database> get _db async => Db.instance.database;

  Future<void> load() async {
    final db = await _db;
    final rows = await db.query('settings',
        where: 'key = ?', whereArgs: ['month_start_day']);
    if (rows.isNotEmpty) {
      monthStartDay = int.tryParse(rows.first['value'] as String) ?? 1;
    }
  }

  // ---------------------------------------------------------------- reads

  Future<List<Category>> categories({TxnKind? kind}) async {
    final db = await _db;
    final rows = await db.query(
      'categories',
      where: kind == null ? 'is_archived = 0' : 'is_archived = 0 AND kind = ?',
      whereArgs: kind == null ? null : [kindToDb(kind)],
      orderBy: 'sort_order, id',
    );
    return rows.map(Category.fromRow).toList();
  }

  /// Includes hidden ones — the manage screen needs to show them to let
  /// the user bring one back.
  Future<List<Category>> allCategories({TxnKind? kind}) async {
    final db = await _db;
    final rows = await db.query(
      'categories',
      where: kind == null ? null : 'kind = ?',
      whereArgs: kind == null ? null : [kindToDb(kind)],
      orderBy: 'is_archived, sort_order, id',
    );
    return rows.map(Category.fromRow).toList();
  }

  /// How many entries point at this category, deleted ones included: a
  /// soft-deleted entry can still come back through undo.
  Future<int> categoryUsage(int id) async {
    final db = await _db;
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM transactions WHERE category_id = ?',
      [id],
    );
    return (r.first['c'] as int?) ?? 0;
  }

  Future<int> addCategory({
    required String name,
    required TxnKind kind,
    required String icon,
    required String colorKey,
  }) async {
    final db = await _db;
    final r = await db.rawQuery(
      'SELECT COALESCE(MAX(sort_order), -1) + 1 AS n FROM categories '
      'WHERE kind = ?',
      [kindToDb(kind)],
    );
    final id = await db.insert('categories', {
      'key': 'custom_${DateTime.now().microsecondsSinceEpoch}',
      'name_en': name,
      'name_bn': name,
      'kind': kindToDb(kind),
      'icon': icon,
      'color': colorKey,
      'sort_order': (r.first['n'] as int?) ?? 0,
    });
    notifyListeners();
    return id;
  }

  Future<void> updateCategory(
    int id, {
    String? name,
    String? icon,
    String? colorKey,
  }) async {
    final db = await _db;
    await db.update(
      'categories',
      {
        if (name != null) 'name_en': name,
        if (name != null) 'name_bn': name,
        if (icon != null) 'icon': icon,
        if (colorKey != null) 'color': colorKey,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<void> setCategoryHidden(int id, bool hidden) async {
    final db = await _db;
    await db.update('categories', {'is_archived': hidden ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  /// Deletes only when nothing points at it; otherwise hides it, so no
  /// entry is ever orphaned. Returns true when the row actually went.
  Future<bool> removeCategory(int id) async {
    final used = await categoryUsage(id);
    if (used > 0) {
      await setCategoryHidden(id, true);
      return false;
    }
    final db = await _db;
    await db.delete('budgets', where: 'category_id = ?', whereArgs: [id]);
    await db.delete('categories', where: 'id = ?', whereArgs: [id]);
    notifyListeners();
    return true;
  }

  Future<List<Account>> accounts() async {
    final db = await _db;
    final rows = await db.query('accounts', orderBy: 'id');
    return rows.map(Account.fromRow).toList();
  }

  Future<Money> dayTotal(DateTime day, TxnKind kind) async {
    final db = await _db;
    final r = await db.rawQuery(
      'SELECT COALESCE(SUM(amount_minor), 0) AS s FROM transactions '
      'WHERE occurred_on = ? AND kind = ? AND deleted_at IS NULL',
      [ymd(day), kindToDb(kind)],
    );
    return Money((r.first['s'] as int?) ?? 0);
  }

  Future<int> dayCount(DateTime day) async {
    final db = await _db;
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM transactions '
      'WHERE occurred_on = ? AND deleted_at IS NULL',
      [ymd(day)],
    );
    return (r.first['c'] as int?) ?? 0;
  }

  Future<MonthTotals> totalsBetween(DateTime from, DateTime to) async {
    final db = await _db;
    final r = await db.rawQuery(
      'SELECT kind, COALESCE(SUM(amount_minor), 0) AS s FROM transactions '
      'WHERE occurred_on BETWEEN ? AND ? AND deleted_at IS NULL '
      'GROUP BY kind',
      [ymd(from), ymd(to)],
    );
    var income = 0;
    var expense = 0;
    for (final row in r) {
      final s = (row['s'] as int?) ?? 0;
      if (row['kind'] == 'income') {
        income = s;
      } else {
        expense = s;
      }
    }
    return MonthTotals(income: Money(income), expense: Money(expense));
  }

  Future<List<TxnView>> entries({
    DateTime? on,
    DateTime? from,
    DateTime? to,
    TxnKind? kind,
    String? query,
    int limit = 200,
  }) async {
    final db = await _db;
    final where = <String>['t.deleted_at IS NULL'];
    final args = <Object?>[];

    if (on != null) {
      where.add('t.occurred_on = ?');
      args.add(ymd(on));
    }
    if (from != null && to != null) {
      where.add('t.occurred_on BETWEEN ? AND ?');
      args..add(ymd(from))..add(ymd(to));
    }
    if (kind != null) {
      where.add('t.kind = ?');
      args.add(kindToDb(kind));
    }
    if (query != null && query.trim().isNotEmpty) {
      where.add('(t.note LIKE ? OR c.name_en LIKE ? OR c.name_bn LIKE ?)');
      final q = '%${query.trim()}%';
      args..add(q)..add(q)..add(q);
    }

    final rows = await db.rawQuery(
      'SELECT t.*, '
      'c.id AS c_id, c.key AS c_key, c.name_en AS c_name_en, '
      'c.name_bn AS c_name_bn, c.kind AS c_kind, c.icon AS c_icon, '
      'c.color AS c_color, c.sort_order AS c_sort, '
      'c.is_archived AS c_arch, a.key AS a_key, a.name AS a_name '
      'FROM transactions t '
      'JOIN categories c ON c.id = t.category_id '
      'LEFT JOIN accounts a ON a.id = t.account_id '
      'WHERE ${where.join(' AND ')} '
      'ORDER BY t.occurred_on DESC, t.occurred_at DESC, t.id DESC '
      'LIMIT $limit',
      args,
    );

    return rows.map((r) {
      final category = Category(
        id: r['c_id'] as int,
        key: r['c_key'] as String,
        nameEn: r['c_name_en'] as String,
        nameBn: r['c_name_bn'] as String,
        kind: kindFromDb(r['c_kind'] as String),
        icon: r['c_icon'] as String,
        colorKey: r['c_color'] as String,
        sortOrder: r['c_sort'] as int,
        isArchived: (r['c_arch'] as int? ?? 0) == 1,
      );
      return TxnView(
        txn: Txn.fromRow(r),
        category: category,
        accountKey: r['a_key'] as String?,
        accountName: r['a_name'] as String?,
      );
    }).toList();
  }

  /// Expense total for each day in the window, oldest first.
  Future<List<int>> dailySeries(DateTime from, DateTime to) async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT occurred_on, COALESCE(SUM(amount_minor), 0) AS s '
      'FROM transactions '
      "WHERE kind = 'expense' AND deleted_at IS NULL "
      'AND occurred_on BETWEEN ? AND ? '
      'GROUP BY occurred_on',
      [ymd(from), ymd(to)],
    );
    final byDay = {
      for (final r in rows) r['occurred_on'] as String: (r['s'] as int?) ?? 0
    };
    final out = <int>[];
    for (var d = from;
        !d.isAfter(to);
        d = DateTime(d.year, d.month, d.day + 1)) {
      out.add(byDay[ymd(d)] ?? 0);
    }
    return out;
  }

  Future<List<CategorySlice>> byCategory(
    DateTime from,
    DateTime to, {
    TxnKind kind = TxnKind.expense,
  }) async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT c.*, COALESCE(SUM(t.amount_minor), 0) AS s '
      'FROM transactions t JOIN categories c ON c.id = t.category_id '
      'WHERE t.kind = ? AND t.deleted_at IS NULL '
      'AND t.occurred_on BETWEEN ? AND ? '
      'GROUP BY c.id HAVING s > 0 ORDER BY s DESC',
      [kindToDb(kind), ymd(from), ymd(to)],
    );
    return rows
        .map((r) =>
            CategorySlice(category: Category.fromRow(r), total: Money(r['s'] as int)))
        .toList();
  }

  Future<Money?> monthlyTarget(DateTime month) async {
    final db = await _db;
    final rows = await db.query(
      'budgets',
      where: 'category_id IS NULL AND effective_from <= ? '
          'AND (effective_to IS NULL OR effective_to >= ?)',
      whereArgs: [ymd(month), ymd(month)],
      orderBy: 'effective_from DESC',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return Money(rows.first['amount_minor'] as int);
  }

  Future<List<BudgetLine>> budgetLines(DateTime from, DateTime to) async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT b.amount_minor AS limit_minor, c.* FROM budgets b '
      'JOIN categories c ON c.id = b.category_id '
      'WHERE b.category_id IS NOT NULL AND b.effective_from <= ? '
      'AND (b.effective_to IS NULL OR b.effective_to >= ?) '
      'ORDER BY c.sort_order',
      [ymd(from), ymd(from)],
    );
    final spentRows = await db.rawQuery(
      'SELECT category_id, COALESCE(SUM(amount_minor), 0) AS s '
      "FROM transactions WHERE kind = 'expense' AND deleted_at IS NULL "
      'AND occurred_on BETWEEN ? AND ? GROUP BY category_id',
      [ymd(from), ymd(to)],
    );
    final spent = {
      for (final r in spentRows) r['category_id'] as int: (r['s'] as int?) ?? 0
    };
    return rows.map((r) {
      final c = Category.fromRow(r);
      return BudgetLine(
        category: c,
        limit: Money(r['limit_minor'] as int),
        spent: Money(spent[c.id] ?? 0),
      );
    }).toList();
  }

  Future<int> totalEntryCount() async {
    final db = await _db;
    final r = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM transactions WHERE deleted_at IS NULL',
    );
    return (r.first['c'] as int?) ?? 0;
  }

  // --------------------------------------------------------------- writes

  Future<int> addTxn({
    required Money amount,
    required TxnKind kind,
    required int categoryId,
    int? accountId,
    required DateTime on,
    String? note,
  }) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await db.insert('transactions', {
      'amount_minor': amount.minor,
      'kind': kindToDb(kind),
      'category_id': categoryId,
      'account_id': accountId,
      'occurred_on': ymd(on),
      'occurred_at': now,
      'note': (note == null || note.trim().isEmpty) ? null : note.trim(),
      'created_at': now,
      'updated_at': now,
    });
    notifyListeners();
    return id;
  }

  /// Changes an entry in place. The row keeps its id and its created_at,
  /// so correcting a typo does not move the entry to the top of the day or
  /// make it look newly added.
  Future<void> updateTxn({
    required int id,
    required Money amount,
    required TxnKind kind,
    required int categoryId,
    int? accountId,
    required DateTime on,
    String? note,
  }) async {
    final db = await _db;
    await db.update(
      'transactions',
      {
        'amount_minor': amount.minor,
        'kind': kindToDb(kind),
        'category_id': categoryId,
        'account_id': accountId,
        'occurred_on': ymd(on),
        'note': (note == null || note.trim().isEmpty) ? null : note.trim(),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  /// Soft delete, so undo is a one-line update rather than a re-insert.
  Future<void> deleteTxn(int id) async {
    final db = await _db;
    await db.update(
      'transactions',
      {'deleted_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<void> undoDelete(int id) async {
    final db = await _db;
    await db.update('transactions', {'deleted_at': null},
        where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  Future<void> setMonthlyTarget(Money amount, DateTime from) async {
    final db = await _db;
    await db.update(
      'budgets',
      {'effective_to': ymd(from.subtract(const Duration(days: 1)))},
      where: 'category_id IS NULL AND effective_to IS NULL',
    );
    await db.insert('budgets', {
      'category_id': null,
      'amount_minor': amount.minor,
      'period': 'month',
      'effective_from': ymd(from),
    });
    notifyListeners();
  }

  Future<void> setCategoryLimit(
      int categoryId, Money amount, DateTime from) async {
    final db = await _db;
    await db.update(
      'budgets',
      {'effective_to': ymd(from.subtract(const Duration(days: 1)))},
      where: 'category_id = ? AND effective_to IS NULL',
      whereArgs: [categoryId],
    );
    if (amount.minor > 0) {
      await db.insert('budgets', {
        'category_id': categoryId,
        'amount_minor': amount.minor,
        'period': 'month',
        'effective_from': ymd(from),
      });
    }
    notifyListeners();
  }

  Future<void> setSetting(String key, String value) async {
    final db = await _db;
    await db.insert('settings', {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace);
    if (key == 'month_start_day') {
      monthStartDay = int.tryParse(value) ?? 1;
    }
    notifyListeners();
  }

  /// Tell every open screen to re-read. Used after a restore replaces
  /// the whole database behind their backs.
  void bump() => notifyListeners();

  Future<String?> getSetting(String key) async {
    final db = await _db;
    final rows =
        await db.query('settings', where: 'key = ?', whereArgs: [key]);
    return rows.isEmpty ? null : rows.first['value'] as String;
  }

  // ---- Debts -------------------------------------------------------

  /// Open debts first, oldest first within each group, then the settled
  /// ones newest first: what still needs doing rises, what is done sinks.
  Future<List<Debt>> debts({bool includeSettled = true}) async {
    final db = await _db;
    final rows = await db.query(
      'debts',
      where: includeSettled
          ? 'deleted_at IS NULL'
          : 'deleted_at IS NULL AND settled_on IS NULL',
      orderBy: 'settled_on IS NOT NULL, '
          'CASE WHEN settled_on IS NULL THEN occurred_on END ASC, '
          'settled_on DESC, id DESC',
    );
    return rows.map(Debt.fromRow).toList();
  }

  /// What is still outstanding each way. Settled debts are left out: a
  /// paid loan is history, not a figure anyone needs on screen.
  Future<DebtTotals> debtTotals() async {
    final db = await _db;
    final rows = await db.rawQuery(
      'SELECT direction, SUM(amount_minor) AS total FROM debts '
      'WHERE deleted_at IS NULL AND settled_on IS NULL GROUP BY direction',
    );
    var toMe = 0;
    var byMe = 0;
    for (final r in rows) {
      final total = (r['total'] as int?) ?? 0;
      if (r['direction'] == 'owed_by_me') {
        byMe = total;
      } else {
        toMe = total;
      }
    }
    return DebtTotals(toMe: Money(toMe), byMe: Money(byMe));
  }

  Future<int> addDebt({
    required String person,
    required Money amount,
    required DebtDirection direction,
    required DateTime on,
    DateTime? dueOn,
    String? note,
  }) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await db.insert('debts', {
      'person': person.trim(),
      'amount_minor': amount.minor,
      'direction': debtDirectionToDb(direction),
      'occurred_on': ymd(on),
      'due_on': dueOn == null ? null : ymd(dueOn),
      'note': (note == null || note.trim().isEmpty) ? null : note.trim(),
      'created_at': now,
      'updated_at': now,
    });
    notifyListeners();
    return id;
  }

  Future<void> updateDebt({
    required int id,
    required String person,
    required Money amount,
    required DebtDirection direction,
    required DateTime on,
    DateTime? dueOn,
    String? note,
  }) async {
    final db = await _db;
    await db.update(
      'debts',
      {
        'person': person.trim(),
        'amount_minor': amount.minor,
        'direction': debtDirectionToDb(direction),
        'occurred_on': ymd(on),
        'due_on': dueOn == null ? null : ymd(dueOn),
        'note': (note == null || note.trim().isEmpty) ? null : note.trim(),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  /// Marks a debt paid, or reopens it. Settling keeps the row: the point
  /// of a ledger is that you can still see what was owed and when.
  Future<void> setDebtSettled(int id, bool settled) async {
    final db = await _db;
    await db.update(
      'debts',
      {
        'settled_on': settled ? ymd(DateTime.now()) : null,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<void> deleteDebt(int id) async {
    final db = await _db;
    await db.update(
      'debts',
      {'deleted_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<void> undoDeleteDebt(int id) async {
    final db = await _db;
    await db.update('debts', {'deleted_at': null},
        where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }

  // ---- Info book ---------------------------------------------------

  Future<List<InfoNote>> notes() async {
    final db = await _db;
    final rows = await db.query(
      'notes',
      where: 'deleted_at IS NULL',
      orderBy: 'sort_order ASC, updated_at DESC',
    );
    return rows.map(InfoNote.fromRow).toList();
  }

  Future<int> addNote({
    required String title,
    required String kind,
    required String body,
  }) async {
    final db = await _db;
    final now = DateTime.now().millisecondsSinceEpoch;
    final id = await db.insert('notes', {
      'title': title.trim(),
      'kind': kind,
      'body': body.trim(),
      'created_at': now,
      'updated_at': now,
    });
    notifyListeners();
    return id;
  }

  Future<void> updateNote({
    required int id,
    required String title,
    required String kind,
    required String body,
  }) async {
    final db = await _db;
    await db.update(
      'notes',
      {
        'title': title.trim(),
        'kind': kind,
        'body': body.trim(),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<void> deleteNote(int id) async {
    final db = await _db;
    await db.update(
      'notes',
      {'deleted_at': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [id],
    );
    notifyListeners();
  }

  Future<void> undoDeleteNote(int id) async {
    final db = await _db;
    await db.update('notes', {'deleted_at': null},
        where: 'id = ?', whereArgs: [id]);
    notifyListeners();
  }
}
