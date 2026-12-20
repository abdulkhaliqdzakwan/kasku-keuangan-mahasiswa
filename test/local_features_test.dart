import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:kasku/models/transaction.dart';
import 'package:kasku/state/finance_provider.dart';
import 'package:kasku/storage/local_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('kategori, perbandingan bulan, dan pemulihan cadangan', () async {
    final db = await LocalDatabase.open(databasePath: inMemoryDatabasePath);
    final finance = FinanceProvider(db);
    await finance.loadMonth(DateTime(2026, 12));
    await finance.addCategory('Praktikum', 'expense');
    await expectLater(
      finance.addCategory('Praktikum', 'expense'),
      throwsArgumentError,
    );
    final category = finance.categories.firstWhere(
      (c) => c.name == 'Praktikum',
    );
    await finance.addTransaction(
      TransactionRecord(
        id: null,
        amountMinor: 42000,
        categoryId: category.id,
        categoryName: category.name,
        type: 'expense',
        transactionDate: DateTime(2026, 11, 5),
      ),
    );
    expect(await finance.previousMonthExpenses(), 42000);
    final backup = await finance.exportData();
    final november = DateTime(2026, 11);
    await finance.loadMonth(november);
    await finance.deleteTransaction(finance.transactions.single.id!);
    expect(finance.transactions, isEmpty);
    await finance.restoreData(Map<String, dynamic>.from(backup));
    expect(finance.transactions.single.amountMinor, 42000);
    expect(finance.categories.any((c) => c.name == 'Praktikum'), isTrue);
    await expectLater(
      finance.restoreData({'version': 99}),
      throwsFormatException,
    );
    await finance.loadMonth(november);
    expect(finance.transactions.single.amountMinor, 42000);
    finance.dispose();
    await db.close();
  });
}
