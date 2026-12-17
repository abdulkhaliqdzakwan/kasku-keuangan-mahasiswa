import 'package:flutter_test/flutter_test.dart';
import 'package:kasku/models/transaction.dart';

void main() {
  group('TransactionRecord', () {
    test('serializes amounts as integer minor units and date-only text', () {
      final record = TransactionRecord(
        id: null,
        amountMinor: 125000,
        categoryId: 2,
        categoryName: 'Transportasi',
        type: 'expense',
        transactionDate: DateTime(2026, 12, 18, 15, 30),
        note: 'Bus kampus',
      );

      final map = record.toMap();

      expect(map['amount_minor'], 125000);
      expect(map['transaction_date'], '2026-12-18');
      expect(map['note'], 'Bus kampus');
      expect(map.containsKey('id'), isFalse);
    });

    test('identifies income transactions', () {
      final record = TransactionRecord(
        id: 1,
        amountMinor: 1000000,
        categoryId: 7,
        categoryName: 'Uang bulanan',
        type: 'income',
        transactionDate: DateTime(2026, 12, 1),
      );

      expect(record.isIncome, isTrue);
    });
  });
}
