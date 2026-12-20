import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'package:kasku/main.dart';
import 'package:kasku/models/transaction.dart';
import 'package:kasku/state/finance_provider.dart';
import 'package:kasku/storage/local_database.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    await initializeDateFormatting('id_ID');
    final font = File(r'C:\Windows\Fonts\segoeui.ttf');
    if (font.existsSync()) {
      final loader = FontLoader('PreviewSegoe')
        ..addFont(Future.value(ByteData.sublistView(await font.readAsBytes())));
      await loader.load();
    }
  });

  testWidgets('Laporan menampilkan grafik dan kategori', (tester) async {
    late LocalDatabase database;
    late FinanceProvider finance;
    await tester.runAsync(() async {
      database = await LocalDatabase.open(databasePath: inMemoryDatabasePath);
      finance = FinanceProvider(database);
      await finance.loadMonth(DateTime.now());
      final categories = finance.categories
          .where((c) => c.type == 'expense')
          .toList();
      for (var i = 0; i < 3; i++) {
        await finance.addTransaction(
          TransactionRecord(
            id: null,
            amountMinor: [85000, 45000, 20000][i],
            categoryId: categories[i].id,
            categoryName: categories[i].name,
            type: 'expense',
            transactionDate: DateTime.now(),
          ),
        );
      }
    });
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final boundary = GlobalKey();
    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: finance,
        child: MaterialApp(
          theme: ThemeData(
            useMaterial3: true,
            fontFamily: 'PreviewSegoe',
            colorScheme: ColorScheme.fromSeed(
              seedColor: const Color(0xFF246B5A),
            ),
            scaffoldBackgroundColor: const Color(0xFFF8F8F5),
            cardTheme: const CardThemeData(color: Colors.white, elevation: 0),
          ),
          home: RepaintBoundary(
            key: boundary,
            child: const Scaffold(body: ReportsPage()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Laporan bulanan'), findsOneWidget);
    expect(find.text('Total pengeluaran'), findsOneWidget);
    expect(find.text('Pengeluaran per kategori'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(() async {
      final render =
          boundary.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await render.toImage();
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final file = File('output/report-preview.png');
      await file.parent.create(recursive: true);
      await file.writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
      finance.dispose();
      await database.close();
    });
  });
}
