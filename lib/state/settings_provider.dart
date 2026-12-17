import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsProvider extends ChangeNotifier {
  SettingsProvider(this._preferences)
    : _baseCurrency = _preferences.getString('baseCurrencyCode') ?? 'IDR',
      _darkMode = _preferences.getBool('darkMode') ?? false,
      _lastCategoryId = _preferences.getInt('lastCategoryId');

  final SharedPreferences _preferences;
  String _baseCurrency;
  bool _darkMode;
  int? _lastCategoryId;

  String get baseCurrency => _baseCurrency;
  bool get darkMode => _darkMode;
  int? get lastCategoryId => _lastCategoryId;

  Future<void> setBaseCurrency(String currency) async {
    _baseCurrency = currency;
    await _preferences.setString('baseCurrencyCode', currency);
    notifyListeners();
  }

  Future<void> setDarkMode(bool enabled) async {
    _darkMode = enabled;
    await _preferences.setBool('darkMode', enabled);
    notifyListeners();
  }

  Future<void> setLastCategoryId(int categoryId) async {
    _lastCategoryId = categoryId;
    await _preferences.setInt('lastCategoryId', categoryId);
    notifyListeners();
  }
}
