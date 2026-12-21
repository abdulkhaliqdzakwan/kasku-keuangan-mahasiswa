import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kasku/main.dart';
import 'package:kasku/state/finance_provider.dart';
import 'package:kasku/state/settings_provider.dart';
import 'package:kasku/storage/local_database.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('id_ID');
  });

  for (final destination in ['Beranda', 'Transaksi', 'Anggaran', 'Laporan']) {
    testWidgets('navigation opens $destination', (tester) async {
      late LocalDatabase database;
      late FinanceProvider finance;
      late SettingsProvider settings;
      await tester.runAsync(() async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        database = await LocalDatabase.open(databasePath: inMemoryDatabasePath);
        finance = FinanceProvider(database);
        await finance.loadMonth(DateTime.now());
        settings = SettingsProvider(prefs);
      });
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: finance),
            ChangeNotifierProvider.value(value: settings),
          ],
          child: MaterialApp(
            theme: kasKuTheme(Brightness.light),
            home: const MainNavigation(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(NavigationDestination, destination));
      await tester.pumpAndSettle();
      final navigation = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      expect(
        navigation.selectedIndex,
        ['Beranda', 'Transaksi', 'Anggaran', 'Laporan'].indexOf(destination),
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        finance.dispose();
        settings.dispose();
        await database.close();
      });
    });
  }
}
