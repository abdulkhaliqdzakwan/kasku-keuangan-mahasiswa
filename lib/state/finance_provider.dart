import 'package:flutter/foundation.dart';

import '../models/category.dart';
import '../models/budget.dart';
import '../models/transaction.dart';
import '../repositories/finance_repository.dart';
import '../storage/local_database.dart';

class FinanceProvider extends ChangeNotifier {
  FinanceProvider(LocalDatabase database)
    : _repository = FinanceRepository(database) {
    loadMonth(DateTime.now());
  }

  bool _closed = false;
  @override
  void dispose() {
    _closed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_closed) super.notifyListeners();
  }

  final FinanceRepository _repository;
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  List<TransactionRecord> _transactions = [];
  List<CategoryRecord> _categories = [];
  List<BudgetRecord> _budgets = [];
  bool _isLoading = true;
  String? _error;

  DateTime get month => _month;
  List<TransactionRecord> get transactions => List.unmodifiable(_transactions);
  List<CategoryRecord> get categories => List.unmodifiable(_categories);
  List<BudgetRecord> get budgets => List.unmodifiable(_budgets);
  bool get isLoading => _isLoading;
  String? get error => _error;

  int get incomeTotal => _transactions
      .where((item) => item.isIncome)
      .fold(0, (sum, item) => sum + (item.baseAmountMinor ?? item.amountMinor));

  int get expenseTotal => _transactions
      .where((item) => !item.isIncome)
      .fold(0, (sum, item) => sum + (item.baseAmountMinor ?? item.amountMinor));

  int get balance => incomeTotal - expenseTotal;

  Future<int> previousMonthExpenses() async {
    final month = _month;
    final rows = await _repository.getTransactions(
      from: DateTime(month.year, month.month - 1),
      until: month,
    );
    return rows
        .where((item) => !item.isIncome)
        .fold<int>(
          0,
          (sum, item) => sum + (item.baseAmountMinor ?? item.amountMinor),
        );
  }

  Future<void> addCategory(String name, String type) async {
    await _repository.addCategory(name, type);
    await loadMonth(_month);
  }

  Future<Map<String, Object?>> exportData() => _repository.exportData();

  Future<void> restoreData(Map<String, dynamic> data) async {
    await _repository.restoreData(data);
    await loadMonth(_month);
  }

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
      _categories = await _repository.getCategories();
      _transactions = await _repository.getTransactions(
        from: _month,
        until: DateTime(_month.year, _month.month + 1),
      );
      _budgets = await _repository.getBudgets(_monthKey(_month));
    } catch (error) {
      _error = 'Data lokal gagal dibaca: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addTransaction(TransactionRecord transaction) async {
    await _repository.addTransaction(transaction);
    await loadMonth(_month);
  }

  Future<void> updateTransaction(TransactionRecord transaction) async {
    await _repository.updateTransaction(transaction);
    await loadMonth(_month);
  }

  Future<void> deleteTransaction(int id) async {
    await _repository.deleteTransaction(id);
    await loadMonth(_month);
  }

  Future<void> saveBudget(BudgetRecord budget) async {
    await _repository.saveBudget(budget);
    await loadMonth(_month);
  }

  Future<void> deleteBudget(int id) async {
    await _repository.deleteBudget(id);
    await loadMonth(_month);
  }
}

String _monthKey(DateTime month) =>
    '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}';
