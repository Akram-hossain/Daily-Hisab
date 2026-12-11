import 'dart:io';

import 'package:daily_hisab/data/models.dart';
import 'package:daily_hisab/export/pdf_export.dart';
import 'package:daily_hisab/l10n/strings.dart';
import 'package:flutter/services.dart' show ByteData;
import 'package:flutter_test/flutter_test.dart';

/// A statement is built from bytes to bytes, so the whole layout — fonts,
/// table, page breaks — can be run here. A PDF that throws while being
/// laid out would otherwise only show itself when someone taps Export.
void main() {
  late ByteData font;

  setUpAll(() async {
    final bytes = await File('fonts/NotoSansBengali.ttf').readAsBytes();
    font = ByteData.sublistView(bytes);
  });

  TxnView entry(int minor, TxnKind kind, String note) => TxnView(
        txn: Txn(
          id: minor,
          amount: Money(minor),
          kind: kind,
          categoryId: 1,
          accountId: 1,
          occurredOn: '2026-12-11',
          occurredAt: DateTime(2026, 12, 11, 9, 30),
          note: note,
        ),
        category: const Category(
          id: 1,
          key: 'groceries',
          nameEn: 'Bazar',
          nameBn: 'বাজার',
          kind: TxnKind.expense,
          icon: 'bazar',
          colorKey: 'green',
          sortOrder: 0,
          isArchived: false,
        ),
        accountKey: 'cash',
        accountName: 'Cash',
      );

  for (final lang in AppLang.values) {
    test('builds a statement in ${lang.name}', () async {
      final bytes = await buildStatementPdf(
        l: L(lang),
        entries: [
          entry(25000, TxnKind.expense, 'rice and fish'),
          entry(500000, TxnKind.income, 'মাসের বেতন'),
        ],
        from: DateTime(2026, 12, 1),
        to: DateTime(2026, 12, 31),
        fontData: font,
        madeOn: DateTime(2026, 12, 11),
      );
      expect(bytes.length, greaterThan(1000));
      expect(String.fromCharCodes(bytes.take(5)), '%PDF-');
    });
  }

  test('a month with many entries still lays out', () async {
    final bytes = await buildStatementPdf(
      l: const L(AppLang.bn),
      entries: [
        for (var i = 0; i < 200; i++)
          entry(1000 + i, TxnKind.expense, 'note $i'),
      ],
      from: DateTime(2026, 12, 1),
      to: DateTime(2026, 12, 31),
      fontData: font,
      madeOn: DateTime(2026, 12, 11),
    );
    expect(bytes.length, greaterThan(5000));
  });
}
