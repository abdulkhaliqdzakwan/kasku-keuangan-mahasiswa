import '../models/budget.dart';
import '../models/category.dart';
import '../models/transaction.dart';
import '../storage/local_database.dart';

/// Repository boundary between finance state and the local persistence layer.
/// A cloud-backed implementation can be added here without coupling the UI to
/// SQLite or Firebase SDK details.
class FinanceRepository {
  const FinanceRepository(this._database);

  final LocalDatabase _database;

  Future<List<CategoryRecord>> getCategories() => _database.getCategories();

  Future<List<TransactionRecord>> getTransactions({
    required DateTime from,
    required DateTime until,
  }) => _database.getTransactions(from: from, until: until);

  Future<List<BudgetRecord>> getBudgets(String monthKey) =>
      _database.getBudgets(monthKey);

  Future<int> addTransaction(TransactionRecord transaction) =>
      _database.insertTransaction(transaction);

  Future<int> updateTransaction(TransactionRecord transaction) =>
      _database.updateTransaction(transaction);

  Future<int> deleteTransaction(int id) => _database.deleteTransaction(id);

  Future<int> saveBudget(BudgetRecord budget) => _database.saveBudget(budget);

  Future<int> deleteBudget(int id) => _database.deleteBudget(id);
  Future<int> addCategory(String name, String type) =>
      _database.addCategory(name, type);
  Future<Map<String, Object?>> exportData() => _database.exportData();
  Future<void> restoreData(Map<String, dynamic> data) =>
      _database.restoreData(data);
}
