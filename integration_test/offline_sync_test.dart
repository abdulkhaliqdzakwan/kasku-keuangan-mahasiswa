import 'dart:math';

import 'package:integration_test/integration_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:kasku/main.dart' as app;
import 'package:kasku/state/finance_provider.dart';
import 'package:kasku/models/transaction.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets(
    'SQLite draft reaches the signed-in account after Firestore reconnects',
    (tester) async {
      await app.main();
      await tester.pumpAndSettle();
      final auth = FirebaseAuth.instance;
      expect(
        auth.currentUser,
        isNull,
        reason: 'Gunakan emulator tanpa sesi aktif',
      );
      final random = Random.secure();
      String nonce() => List.generate(
        16,
        (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
      ).join();
      final user = (await auth.createUserWithEmailAndPassword(
        email: 'kas${nonce()}@example.com',
        password: nonce(),
      )).user!;
      final store = FirebaseFirestore.instance;
      final root = store.collection('users').doc(user.uid);
      try {
        for (
          var i = 0;
          i < 60 && find.byType(app.HomePage).evaluate().isEmpty;
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 250));
        }
        final f = tester
            .element(find.byType(app.HomePage))
            .read<FinanceProvider>();
        await f.loadMonth(DateTime.now());
        await store.disableNetwork();
        final category = f.categories.firstWhere((c) => c.type == 'expense');
        await f.addTransaction(
          TransactionRecord(
            id: null,
            amountMinor: 12500,
            categoryId: category.id,
            categoryName: category.name,
            type: 'expense',
            transactionDate: DateTime.now(),
            note: 'Uji offline',
          ),
        );
        await f.loadMonth(DateTime.now());
        expect(f.transactions.single.syncStatus, 'pending');
        expect(f.expenseTotal, 12500);
        debugPrint('SQLite offline: pending, Rp 12500');
        final doc = root
            .collection('records')
            .doc('transactions_${f.transactions.single.id}');
        await store.enableNetwork();
        for (
          var i = 0;
          i < 120 && f.transactions.single.syncStatus != 'synced';
          i++
        ) {
          await tester.pump(const Duration(milliseconds: 300));
        }
        expect(f.transactions.single.syncStatus, 'synced');
        expect(
          (await doc.get(const GetOptions(source: Source.server)))
              .get('amount_minor'),
          12500,
        );
        debugPrint('Firestore online: synced, Rp 12500');
      } finally {
        await store.enableNetwork();
        await tester.pumpWidget(const SizedBox.shrink());
        for (final table in ['records', 'devices']) {
          for (final doc
              in (await root
                      .collection(table)
                      .get(const GetOptions(source: Source.server)))
                  .docs) {
            await doc.reference.delete();
          }
        }
        await user.delete();
      }
    },
  );
}
