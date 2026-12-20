import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:kasku/main.dart';
import 'package:kasku/models/transaction.dart';
import 'package:kasku/models/exchange_rates.dart';
import 'package:kasku/services/exchange_rate_service.dart';
import 'package:kasku/state/currency_provider.dart';
import 'package:kasku/state/finance_provider.dart';
import 'package:kasku/state/settings_provider.dart';
import 'package:kasku/storage/local_database.dart';

class _PreviewCurrencyProvider extends CurrencyProvider {
  _PreviewCurrencyProvider(super.service);

  @override
  ExchangeRates get rates => ExchangeRates(
    baseCode: 'USD',
    rates: const {'USD': 1, 'IDR': 16000, 'EUR': 0.9, 'SGD': 1.3, 'JPY': 150},
    lastUpdated: DateTime(2026, 12, 20),
    nextUpdate: DateTime(2026, 12, 21),
  );

  @override
  Future<void> loadRates({bool forceRefresh = false}) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('id_ID');
    final font = File(r'C:\Windows\Fonts\segoeui.ttf');
    if (font.existsSync()) {
      await (FontLoader('PreviewSegoe')..addFont(
            Future.value(ByteData.sublistView(await font.readAsBytes())),
          ))
          .load();
    }
  });

  testWidgets('Menu utama dan formulir dapat digunakan pada layar ponsel', (
    tester,
  ) async {
    late LocalDatabase db;
    late FinanceProvider finance;
    late SharedPreferences prefs;
    await tester.runAsync(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      db = await LocalDatabase.open(databasePath: inMemoryDatabasePath);
      finance = FinanceProvider(db);
      await finance.loadMonth(DateTime.now());
      final category = finance.categories.firstWhere(
        (c) => c.type == 'expense',
      );
      await finance.addTransaction(
        TransactionRecord(
          id: null,
          amountMinor: 25000,
          categoryId: category.id,
          categoryName: category.name,
          type: 'expense',
          transactionDate: DateTime.now(),
          note: 'Makan siang',
        ),
      );
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    final settings = SettingsProvider(prefs);
    final currency = _PreviewCurrencyProvider(
      ExchangeRateService(preferences: prefs),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: finance),
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider<CurrencyProvider>.value(value: currency),
        ],
        child: RepaintBoundary(
          key: boundary,
          child: ListenableBuilder(
            listenable: settings,
            builder: (context, _) => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: kasKuTheme(Brightness.light, fontFamily: 'PreviewSegoe'),
              darkTheme: kasKuTheme(
                Brightness.dark,
                fontFamily: 'PreviewSegoe',
              ),
              themeMode: settings.darkMode ? ThemeMode.dark : ThemeMode.light,
              home: const MainNavigation(),
            ),
          ),
        ),
      ),
    );
    Future<void> preview(String name) async {
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final image =
            await (boundary.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final file = File('output/$name-preview.png');
        await file.parent.create(recursive: true);
        await file.writeAsBytes(bytes!.buffer.asUint8List());
        image.dispose();
      });
    }

    Future<void> navigate(String label) async {
      await tester.tap(find.byTooltip('Buka menu'));
      await tester.pumpAndSettle();
      final destination = find.text(label).last;
      await tester.ensureVisible(destination);
      await tester.tap(destination);
      await tester.pumpAndSettle();
    }

    await preview('home');
    await tester.tap(find.byTooltip('Buka menu'));
    await preview('menu');
    await tester.ensureVisible(find.text('Tema gelap'));
    await tester.tap(find.text('Tema gelap'));
    await tester.pumpAndSettle();
    expect(settings.darkMode, isTrue);
    await tester.tapAt(const Offset(380, 400));
    await preview('dark-home');
    await tester.tap(find.byTooltip('Buka menu'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Tema gelap'));
    await tester.tap(find.text('Tema gelap'));
    await tester.pumpAndSettle();
    expect(settings.darkMode, isFalse);
    await tester.tapAt(const Offset(380, 400));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lihat laporan'));
    await preview('reports');
    expect(find.text('Total pengeluaran'), findsOneWidget);
    await navigate('Transaksi');
    await preview('transactions');
    expect(find.text('Makan siang'), findsOneWidget);
    await navigate('Anggaran');
    await preview('budgets');
    await tester.tap(find.text('Tambah anggaran'));
    await tester.pumpAndSettle();
    expect(find.text('Atur anggaran'), findsOneWidget);
    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();
    await navigate('Beranda');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Catat transaksi'));
    await preview('transaction-form');
    expect(find.text('Catat transaksi'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await navigate('Pengaturan');
    await preview('settings');
    expect(find.text('Tema gelap'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await navigate('Kurs mata uang');
    await preview('exchange-rates');
    expect(find.text('Kurs terhadap USD'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
    finance.dispose();
    settings.dispose();
    currency.dispose();
    await tester.runAsync(db.close);
  });
}
