import 'package:flutter_test/flutter_test.dart';
import 'package:kasku/models/budget.dart';
import 'package:kasku/models/category.dart';
import 'package:kasku/models/exchange_rates.dart';
import 'package:kasku/models/transaction.dart';
import 'package:kasku/state/settings_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TransactionRecord transaction({String type = 'expense'}) => TransactionRecord(
    id: 7,
    amountMinor: 25000,
    categoryId: 2,
    categoryName: 'Makan',
    type: type,
    transactionDate: DateTime(2026, 12, 18, 14, 30),
  );

  test('transaction serializes date without time', () {
    expect(transaction().toMap()['transaction_date'], '2026-12-18');
  });

  test('transaction maps preserve base amount', () {
    final map = transaction().toMap();
    expect(map['base_amount_minor'], 25000);
    final restored = TransactionRecord.fromMap({
      ...map,
      'category_name': 'Makan',
    });
    expect(restored.amountMinor, 25000);
    expect(restored.categoryName, 'Makan');
  });

  test('income and expense are distinguished', () {
    expect(transaction(type: 'income').isIncome, isTrue);
    expect(transaction().isIncome, isFalse);
  });

  test('budget maps preserve monthly limit', () {
    const budget = BudgetRecord(
      id: 1,
      monthKey: '2026-12',
      categoryId: 2,
      limitMinor: 500000,
    );
    final restored = BudgetRecord.fromMap(budget.toMap());
    expect(restored.monthKey, '2026-12');
    expect(restored.limitMinor, 500000);
    expect(restored.categoryId, 2);
  });

  test('category reads its display fields', () {
    final category = CategoryRecord.fromMap({
      'id': 2,
      'name': 'Makan',
      'type': 'expense',
      'icon_key': 'food',
    });
    expect(category.name, 'Makan');
    expect(category.type, 'expense');
    expect(category.iconKey, 'food');
  });

  final rateJson = <String, Object?>{
    'result': 'success',
    'base_code': 'USD',
    'rates': {'USD': 1, 'IDR': 16000, 'EUR': 0.8},
    'time_last_update_unix': 1700000000,
    'time_next_update_unix': 1700086400,
  };

  test('rates convert between two non-base currencies', () {
    final rates = ExchangeRates.fromJson(rateJson);
    expect(rates.rate('eur', 'IDR'), closeTo(20000, 0.001));
  });

  test('rate JSON round trip retains timestamps and values', () {
    final rates = ExchangeRates.fromJson(rateJson);
    final restored = ExchangeRates.fromJson(rates.toJson());
    expect(restored.lastUpdated, rates.lastUpdated);
    expect(restored.rates, rates.rates);
  });

  test('missing currency produces an explicit error', () {
    final rates = ExchangeRates.fromJson(rateJson);
    expect(() => rates.rate('XXX', 'IDR'), throwsStateError);
  });

  test('invalid rate response is rejected', () {
    expect(
      () => ExchangeRates.fromJson({'result': 'error'}),
      throwsFormatException,
    );
  });

  test('settings persist theme and currency preferences', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final settings = SettingsProvider(prefs);
    await settings.setDarkMode(true);
    await settings.setBaseCurrency('USD');
    final restored = SettingsProvider(prefs);
    expect(restored.darkMode, isTrue);
    expect(restored.baseCurrency, 'USD');
    settings.dispose();
    restored.dispose();
  });
}
