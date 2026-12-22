import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/exchange_rates.dart';

class ExchangeRateService {
  ExchangeRateService({required this.preferences, http.Client? client})
    : _client = client ?? http.Client();

  static const _cacheKey = 'exchangeRatesUsdCache';
  static final _endpoint = Uri.parse('https://open.er-api.com/v6/latest/USD');

  final SharedPreferences preferences;
  final http.Client _client;

  Future<ExchangeRates?> _readCache() async {
    final cached = preferences.getString(_cacheKey);
    if (cached == null) return null;
    try {
      final json = jsonDecode(cached);
      if (json is! Map<String, Object?>) return null;
      return ExchangeRates.fromJson(json);
    } catch (_) {
      return null;
    }
  }

  Future<ExchangeRates> getRates({bool forceRefresh = false}) async {
    final cached = await _readCache();
    final now = DateTime.now().toUtc();
    if (!forceRefresh && cached != null && now.isBefore(cached.nextUpdate)) {
      return cached;
    }

    try {
      final response = await _client
          .get(_endpoint)
          .timeout(const Duration(seconds: 10));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw http.ClientException(
          'API kurs merespons HTTP ${response.statusCode}.',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, Object?>) {
        throw const FormatException('Format respons kurs tidak valid.');
      }
      final result = ExchangeRates.fromJson(decoded);
      await preferences.setString(_cacheKey, jsonEncode(result.toJson()));
      return result;
    } catch (error) {
      if (cached != null) return cached.copyWith(isStale: true);
      if (error is FormatException ||
          error is http.ClientException ||
          error is Exception) {
        rethrow;
      }
      throw Exception('Tidak dapat memuat kurs: $error');
    }
  }

  Future<int?> sendExample() async {
    final response = await _client
        .post(
          Uri.https('jsonplaceholder.typicode.com', '/posts'),
          headers: {'Content-Type': 'application/json; charset=UTF-8'},
          body: jsonEncode({
            'title': 'KasKu demo',
            'body': 'USD to IDR example',
            'userId': 1,
          }),
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 201) {
      throw http.ClientException('HTTP ${response.statusCode}');
    }
    if (response.body.trim().isEmpty) return null;
    final result = jsonDecode(response.body);
    if (result is! Map || result['id'] is! int) {
      throw const FormatException('ID tidak tersedia');
    }
    return result['id'] as int;
  }

  @visibleForTesting
  Future<void> clearCache() => preferences.remove(_cacheKey);

  void close() => _client.close();
}
