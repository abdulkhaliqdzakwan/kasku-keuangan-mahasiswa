import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:kasku/main.dart';
import 'package:kasku/services/exchange_rate_service.dart';
import 'package:kasku/state/currency_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Kurs dapat dicoba ulang dan POST menampilkan ID', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    var reads = 0;
    final service = ExchangeRateService(
      preferences: await SharedPreferences.getInstance(),
      client: MockClient((r) async {
        if (r.method == 'GET') {
          reads++;
          return Response('', 503);
        }
        return Response('{"id":101}', 201);
      }),
    );
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => CurrencyProvider(service),
        child: const MaterialApp(home: ExchangeRatesPage()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Coba lagi'));
    await tester.pumpAndSettle();
    expect(reads, 2);
    await tester.ensureVisible(find.text('Kirim contoh'));
    await tester.tap(find.text('Kirim contoh'));
    await tester.pumpAndSettle();
    expect(find.textContaining('ID 101'), findsOneWidget);
  });
}
