import 'package:flutter/foundation.dart';

import '../models/category.dart';
import '../models/transaction.dart';
import '../storage/local_database.dart';

class FinanceProvider extends ChangeNotifier {
  FinanceProvider(this._database) {
    loadMonth(DateTime.now());
  }

  final LocalDatabase _database;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<TransactionRecord> _transactions = [];
  List<CategoryRecord> _categories = [];
  bool _isLoading = true;
  String? _error;

  DateTime get month => _month;
  List<TransactionRecord> get transactions => List.unmodifiable(_transactions);
  List<CategoryRecord> get categories => List.unmodifiable(_categories);
  bool get isLoading => _isLoading;
  String? get error => _error;

  int get incomeTotal => _transactions
      .where((item) => item.isIncome)
      .fold(0, (sum, item) => sum + (item.baseAmountMinor ?? item.amountMinor));

  int get expenseTotal => _transactions
      .where((item) => !item.isIncome)
      .fold(0, (sum, item) => sum + (item.baseAmountMinor ?? item.amountMinor));

  int get balance => incomeTotal - expenseTotal;

  Map<String, int> get expensesByCategory {
    final totals = <String, int>{};
    for (final transaction in _transactions.where((item) => !item.isIncome)) {
      totals.update(
        transaction.categoryName,
        (value) =>
            value + (transaction.baseAmountMinor ?? transaction.amountMinor),
        ifAbsent: () => transaction.baseAmountMinor ?? transaction.amountMinor,
      );
    }
    return totals;
  }

  Future<void> loadMonth(DateTime month) async {
    _month = DateTime(month.year, month.month);
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _categories = await _database.getCategories();
      _transactions = await _database.getTransactions(
        from: _month,
        until: DateTime(_month.year, _month.month + 1),
      );
    } catch (error) {
      _error = 'Data lokal gagal dibaca: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addTransaction(TransactionRecord transaction) async {
    await _database.insertTransaction(transaction);
    await loadMonth(_month);
  }

  Future<void> updateTransaction(TransactionRecord transaction) async {
    await _database.updateTransaction(transaction);
    await loadMonth(_month);
  }

  Future<void> deleteTransaction(int id) async {
    await _database.deleteTransaction(id);
    await loadMonth(_month);
  }
}
