import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:kasku/models/transaction.dart';
import 'package:kasku/storage/local_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'offline transaction is saved locally, editable, and removable',
    () async {
      final database = await LocalDatabase.open(
        databasePath: inMemoryDatabasePath,
      );
      final expenseCategory = (await database.getCategories(type: 'expense'))
          .first;
      final date = DateTime(2026, 12, 18);

      final localId = await database.insertTransaction(
        TransactionRecord(
          id: null,
          amountMinor: 28500,
          categoryId: expenseCategory.id,
          categoryName: expenseCategory.name,
          type: 'expense',
          transactionDate: date,
          note: 'Makan siang',
          syncStatus: 'pending',
        ),
      );
      var rows = await database.getTransactions(
        from: DateTime(2026, 12),
        until: DateTime(2027, 1),
      );
      expect(rows, hasLength(1));
      expect(rows.single.syncStatus, 'pending');
      expect(rows.single.amountMinor, 28500);

      await database.updateTransaction(
        TransactionRecord(
          id: localId,
          amountMinor: 32000,
          categoryId: expenseCategory.id,
          categoryName: expenseCategory.name,
          type: 'expense',
          transactionDate: date,
          note: 'Makan siang edit',
          syncStatus: 'pending',
        ),
      );
      rows = await database.getTransactions(
        from: DateTime(2026, 12),
        until: DateTime(2027, 1),
      );
      expect(rows.single.amountMinor, 32000);
      expect(rows.single.note, 'Makan siang edit');

      await database.deleteTransaction(localId);
      expect(
        await database.getTransactions(
          from: DateTime(2026, 12),
          until: DateTime(2027, 1),
        ),
        isEmpty,
      );
      await database.close();
    },
  );
}
