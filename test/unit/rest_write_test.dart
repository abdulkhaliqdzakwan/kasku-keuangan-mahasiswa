import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart';
import 'package:http/testing.dart';
import 'package:kasku/services/exchange_rate_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });
  Future<int?> send(String body, int status) async {
    final service = ExchangeRateService(
      preferences: prefs,
      client: MockClient((r) async {
        expect(r.method, 'POST');
        expect(r.url.toString(), 'https://jsonplaceholder.typicode.com/posts');
        expect(jsonDecode(r.body), {
          'title': 'KasKu demo',
          'body': 'USD to IDR example',
          'userId': 1,
        });
        return Response(body, status);
      }),
    );
    addTearDown(service.close);
    return service.sendExample();
  }

  test(
    'POST hanya mengirim contoh dan membaca ID',
    () async => expect(await send('{"id":101}', 201), 101),
  );
  test(
    'POST mengenali respons kosong',
    () async => expect(await send('', 201), isNull),
  );
  test(
    'POST menolak HTTP gagal',
    () => expectLater(send('', 500), throwsA(isA<ClientException>())),
  );
  test(
    'POST menolak respons tanpa ID',
    () => expectLater(send('{}', 201), throwsFormatException),
  );
}
