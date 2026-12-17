import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kasku/services/exchange_rate_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'fetches and validates public rates, then uses stale cache offline',
    () async {
      final now = DateTime.now().toUtc();
      var requestCount = 0;
      final client = MockClient((request) async {
        requestCount++;
        expect(request.url.host, 'open.er-api.com');
        if (requestCount == 1) {
          return http.Response(
            jsonEncode({
              'result': 'success',
              'base_code': 'USD',
              'time_last_update_unix':
                  now
                      .subtract(const Duration(hours: 1))
                      .millisecondsSinceEpoch ~/
                  1000,
              'time_next_update_unix':
                  now.add(const Duration(hours: 23)).millisecondsSinceEpoch ~/
                  1000,
              'rates': {'USD': 1, 'IDR': 16000, 'EUR': .9},
            }),
            200,
          );
        }
        throw http.ClientException('offline');
      });
      final preferences = await SharedPreferences.getInstance();
      final service = ExchangeRateService(
        preferences: preferences,
        client: client,
      );

      final live = await service.getRates();
      expect(live.rate('EUR', 'IDR'), closeTo(16000 / .9, .01));
      expect(requestCount, 1);

      final stale = await service.getRates(forceRefresh: true);
      expect(stale.isStale, isTrue);
      expect(stale.rates['IDR'], 16000);
      expect(requestCount, 2);
      service.close();
    },
  );
}
