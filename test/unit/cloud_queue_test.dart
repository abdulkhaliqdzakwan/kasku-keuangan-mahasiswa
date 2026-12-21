import 'package:flutter_test/flutter_test.dart';
import 'package:kasku/storage/local_database.dart';
import 'package:kasku/models/transaction.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });
  test(
    'Draf tetap ada sampai versi terbaru dikonfirmasi dan hapus ikut antre',
    () async {
      final db = await LocalDatabase.open(databasePath: inMemoryDatabasePath);
      addTearDown(db.close);
      db.owner = 'test';
      await db.prepareQueue();
      TransactionRecord item(int? id, int amount) => TransactionRecord(
        id: id,
        amountMinor: amount,
        categoryId: 1,
        categoryName: 'Makan',
        type: 'expense',
        transactionDate: DateTime(2026, 1, 2),
      );
      final id = await db.insertTransaction(item(null, 100));
      final old = (await db.connection.query('outbox')).single;
      await db.updateTransaction(item(id, 200));
      await db.ack(old);
      expect(await db.merge([]), false);
      final queue = await db.connection.query('outbox');
      await db.ack(queue.single);
      final row = (await db.connection.query('transactions')).single;
      expect(row['sync_status'], 'synced');
      expect(row['amount_minor'], 200);
      expect(await db.connection.query('outbox'), isEmpty);
      await db.deleteTransaction(id);
      expect((await db.connection.query('outbox')).single['rowid_local'], id);
    },
  );
  test('Data server tidak kembali masuk antrean', () async {
    final db = await LocalDatabase.open(databasePath: inMemoryDatabasePath);
    addTearDown(db.close);
    await db.prepareQueue();
    final rows = [
      {
        'entity': 'budgets',
        'id': 123,
        'month_key': '2026-01',
        'limit_minor': 2000,
        'category_id': 1,
      },
    ];
    expect(await db.merge(rows), true);
    expect(await db.merge(rows), false);
    expect(await db.merge([]), true);
    expect(await db.connection.query('outbox'), isEmpty);
  });
}
