import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:kasku/models/budget.dart';
import 'package:kasku/models/transaction.dart';
import 'package:kasku/state/finance_provider.dart';
import 'package:kasku/storage/local_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test('monthly budget realization follows local transaction changes', () async {
    final database = await LocalDatabase.open(
      databasePath: inMemoryDatabasePath,
    );
    final finance = FinanceProvider(database);
    final now = DateTime.now();
    await finance.loadMonth(now);
    final category = finance.categories.firstWhere(
      (item) => item.type == 'expense',
    );
    final monthKey =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}';

    await finance.saveBudget(
      BudgetRecord(
        id: null,
        monthKey: monthKey,
        categoryId: category.id,
        limitMinor: 25000,
      ),
    );
    await finance.addTransaction(
      TransactionRecord(
        id: null,
        amountMinor: 20000,
        categoryId: category.id,
        categoryName: category.name,
        type: 'expense',
        transactionDate: now,
        note: 'Jajan',
      ),
    );

    expect(finance.expensesByCategory[category.name], 20000);
    expect(finance.budgets.single.limitMinor, 25000);

    final transaction = finance.transactions.single;
    await finance.updateTransaction(
      TransactionRecord(
        id: transaction.id,
        amountMinor: 30000,
        categoryId: category.id,
        categoryName: category.name,
        type: 'expense',
        transactionDate: now,
        note: 'Jajan',
      ),
    );

    expect(finance.expensesByCategory[category.name], 30000);
    expect(
      finance.expensesByCategory[category.name]! >
          finance.budgets.single.limitMinor,
      isTrue,
    );

    await database.close();
  });
}
