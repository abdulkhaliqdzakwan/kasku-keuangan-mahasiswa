import 'package:flutter/foundation.dart';

import '../models/exchange_rates.dart';
import '../services/exchange_rate_service.dart';

class CurrencyProvider extends ChangeNotifier {
  CurrencyProvider(this._service);

  final ExchangeRateService _service;
  ExchangeRates? _rates;
  bool _isLoading = false;
  String? _error;

  ExchangeRates? get rates => _rates;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> loadRates({bool forceRefresh = false}) async {
    if (_isLoading) return;
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _rates = await _service.getRates(forceRefresh: forceRefresh);
    } catch (error) {
      _error = 'Kurs belum tersedia: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<int?> sendExample() => _service.sendExample();

  @override
  void dispose() {
    _service.close();
    super.dispose();
  }
}
