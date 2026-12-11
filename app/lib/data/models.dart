/// Money is an int of the smallest unit (poisha). Never a double:
/// 0.1 + 0.2 != 0.3 and a budgeting app cannot afford that.
class Money {
  const Money(this.minor);

  final int minor;

  double get major => minor / 100.0;

  static const zero = Money(0);

  Money operator +(Money o) => Money(minor + o.minor);
  Money operator -(Money o) => Money(minor - o.minor);

  bool get isZero => minor == 0;
}

enum TxnKind { expense, income }

TxnKind kindFromDb(String s) => s == 'income' ? TxnKind.income : TxnKind.expense;
String kindToDb(TxnKind k) => k == TxnKind.income ? 'income' : 'expense';

class Category {
  const Category({
    required this.id,
    required this.key,
    required this.nameEn,
    required this.nameBn,
    required this.kind,
    required this.icon,
    required this.colorKey,
    required this.sortOrder,
    this.isArchived = false,
  });

  final int id;
  final String key;
  final String nameEn;
  final String nameBn;
  final TxnKind kind;
  final String icon;
  final String colorKey;
  final int sortOrder;
  final bool isArchived;

  factory Category.fromRow(Map<String, Object?> r) => Category(
        id: r['id'] as int,
        key: r['key'] as String,
        nameEn: r['name_en'] as String,
        nameBn: r['name_bn'] as String,
        kind: kindFromDb(r['kind'] as String),
        icon: r['icon'] as String,
        colorKey: r['color'] as String,
        sortOrder: r['sort_order'] as int,
        isArchived: (r['is_archived'] as int? ?? 0) == 1,
      );
}

class Account {
  const Account({required this.id, required this.key, required this.name});

  final int id;
  final String key;
  final String name;

  factory Account.fromRow(Map<String, Object?> r) => Account(
        id: r['id'] as int,
        key: r['key'] as String,
        name: r['name'] as String,
      );
}

class Txn {
  const Txn({
    required this.id,
    required this.amount,
    required this.kind,
    required this.categoryId,
    required this.accountId,
    required this.occurredOn,
    required this.occurredAt,
    this.note,
  });

  final int id;
  final Money amount;
  final TxnKind kind;
  final int categoryId;
  final int? accountId;

  /// Local calendar date, 'YYYY-MM-DD'. Stored as text so a day is a day
  /// regardless of time zone — an entry made at 11pm stays on that day.
  final String occurredOn;
  final DateTime occurredAt;
  final String? note;

  factory Txn.fromRow(Map<String, Object?> r) => Txn(
        id: r['id'] as int,
        amount: Money(r['amount_minor'] as int),
        kind: kindFromDb(r['kind'] as String),
        categoryId: r['category_id'] as int,
        accountId: r['account_id'] as int?,
        occurredOn: r['occurred_on'] as String,
        occurredAt:
            DateTime.fromMillisecondsSinceEpoch(r['occurred_at'] as int),
        note: r['note'] as String?,
      );
}

/// A transaction joined with the bits every list needs.
class TxnView {
  const TxnView({
    required this.txn,
    required this.category,
    required this.accountKey,
    required this.accountName,
  });

  final Txn txn;
  final Category category;
  final String? accountKey;
  final String? accountName;
}

class Budget {
  const Budget({
    required this.id,
    required this.categoryId,
    required this.amount,
    required this.effectiveFrom,
    this.effectiveTo,
  });

  final int id;

  /// null means the whole-month target rather than one category.
  final int? categoryId;
  final Money amount;
  final String effectiveFrom;
  final String? effectiveTo;

  factory Budget.fromRow(Map<String, Object?> r) => Budget(
        id: r['id'] as int,
        categoryId: r['category_id'] as int?,
        amount: Money(r['amount_minor'] as int),
        effectiveFrom: r['effective_from'] as String,
        effectiveTo: r['effective_to'] as String?,
      );
}

class BudgetLine {
  const BudgetLine({
    required this.category,
    required this.limit,
    required this.spent,
  });

  final Category category;
  final Money limit;
  final Money spent;

  double get ratio => limit.minor == 0 ? 0 : spent.minor / limit.minor;
  bool get isOver => spent.minor > limit.minor;
  bool get isClose => !isOver && ratio >= 0.8;
  Money get left => Money(limit.minor - spent.minor);
}

class MonthTotals {
  const MonthTotals({required this.income, required this.expense});

  final Money income;
  final Money expense;

  Money get kept => Money(income.minor - expense.minor);

  /// Share of income kept, 0..1. Zero income means nothing was kept.
  double get keptRatio =>
      income.minor <= 0 ? 0 : (kept.minor / income.minor).clamp(0.0, 1.0);
}

class CategorySlice {
  const CategorySlice({required this.category, required this.total});

  final Category category;
  final Money total;
}

/// Which way a debt points. Keeping it as a direction rather than a signed
/// amount means a list can be grouped and totalled without ever having to
/// reason about which side of zero a number is on.
enum DebtDirection { owedToMe, owedByMe }

DebtDirection debtDirectionFromDb(String s) =>
    s == 'owed_by_me' ? DebtDirection.owedByMe : DebtDirection.owedToMe;

String debtDirectionToDb(DebtDirection d) =>
    d == DebtDirection.owedByMe ? 'owed_by_me' : 'owed_to_me';

class Debt {
  const Debt({
    required this.id,
    required this.person,
    required this.amount,
    required this.direction,
    required this.occurredOn,
    this.dueOn,
    this.note,
    this.settledOn,
  });

  final int id;
  final String person;
  final Money amount;
  final DebtDirection direction;

  /// Local calendar dates, 'YYYY-MM-DD', for the same reason transactions
  /// use them: a day should not move with a time zone.
  final String occurredOn;
  final String? dueOn;
  final String? note;
  final String? settledOn;

  bool get isSettled => settledOn != null;

  /// True once the day it was due has passed and it is still open.
  bool isOverdue(DateTime today) {
    final due = dueOn;
    if (due == null || isSettled) return false;
    return DateTime.parse(due).isBefore(DateTime(
      today.year,
      today.month,
      today.day,
    ));
  }

  factory Debt.fromRow(Map<String, Object?> r) => Debt(
        id: r['id'] as int,
        person: r['person'] as String,
        amount: Money(r['amount_minor'] as int),
        direction: debtDirectionFromDb(r['direction'] as String),
        occurredOn: r['occurred_on'] as String,
        dueOn: r['due_on'] as String?,
        note: r['note'] as String?,
        settledOn: r['settled_on'] as String?,
      );
}

/// What is outstanding in each direction, and the difference between them.
class DebtTotals {
  const DebtTotals({required this.toMe, required this.byMe});

  final Money toMe;
  final Money byMe;

  /// Positive when more is owed to you than you owe.
  Money get net => Money(toMe.minor - byMe.minor);
}

/// A page in the info book. [kind] only picks the icon and groups the
/// list; the body is free text, because the details worth keeping never
/// fit the same set of fields twice.
class InfoNote {
  const InfoNote({
    required this.id,
    required this.title,
    required this.kind,
    required this.body,
    required this.updatedAt,
  });

  final int id;
  final String title;
  final String kind;
  final String body;
  final DateTime updatedAt;

  factory InfoNote.fromRow(Map<String, Object?> r) => InfoNote(
        id: r['id'] as int,
        title: r['title'] as String,
        kind: r['kind'] as String,
        body: r['body'] as String,
        updatedAt:
            DateTime.fromMillisecondsSinceEpoch(r['updated_at'] as int),
      );
}

/// The kinds an info page can have, with the icon each one shows.
const infoKinds = <String, String>{
  'bank': 'bill',
  'vehicle': 'travel',
  'document': 'more',
  'person': 'family',
  'other': 'more',
};
