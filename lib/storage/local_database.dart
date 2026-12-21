import 'dart:math';

import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';

import '../models/budget.dart';
import '../models/category.dart';
import '../models/transaction.dart';

class LocalDatabase {
  LocalDatabase._(this._database);

  final Database _database;
  Database get connection => _database;
  String? owner;
  static Future<LocalDatabase> account(String uid) async {
    final key = uid.codeUnits
        .map((n) => n.toRadixString(16).padLeft(4, '0'))
        .join();
    final db = await open(
      databasePath: path.join(await getDatabasesPath(), 'account_$key.db'),
    );
    db.owner = uid;
    await db.prepareQueue();
    return db;
  }

  int _newId() =>
      Random.secure().nextInt(1 << 25) * (1 << 26) +
      Random.secure().nextInt(1 << 26) +
      100;
  Future<String> deviceId(String Function() create) async {
    await _database.execute(
      'CREATE TABLE IF NOT EXISTS device(key TEXT PRIMARY KEY)',
    );
    final rows = await _database.query('device');
    if (rows.isNotEmpty) return rows.first['key'] as String;
    final id = create();
    await _database.insert('device', {'key': id});
    return id;
  }

  Future<void> ack(Map<String, Object?> entry) =>
      _database.transaction((tx) async {
        final removed = await tx.delete(
          'outbox',
          where: 'seq=?',
          whereArgs: [entry['seq']],
        );
        if (removed == 1 && entry['entity'] == 'transactions') {
          await tx.insert('applying', {'flag': 1});
          await tx.update(
            'transactions',
            {'sync_status': 'synced'},
            where: 'id=?',
            whereArgs: [entry['rowid_local']],
          );
          await tx.delete('applying');
        }
      });
  Future<bool> merge(List<Map<String, dynamic>> docs) =>
      _database.transaction((tx) async {
        if ((await tx.query('outbox', limit: 1)).isNotEmpty) return false;
        await tx.insert('applying', {'flag': 1});
        const tables = ['categories', 'transactions', 'budgets'];
        final remote = {
          for (final t in tables)
            t: {
              for (final d in docs.where((d) => d['entity'] == t))
                d['id'] as int: Map<String, Object?>.from(d)..remove('entity'),
            },
        };
        final existing = {
          for (final t in tables)
            t: {for (final r in await tx.query(t)) r['id'] as int: r},
        };
        bool changed = false;
        for (final t in tables.reversed) {
          for (final e in existing[t]!.entries) {
            if (t == 'categories' && e.value['is_default'] == 1) continue;
            if (!remote[t]!.containsKey(e.key)) {
              await tx.delete(t, where: 'id=?', whereArgs: [e.key]);
              changed = true;
            }
          }
        }
        for (final t in tables) {
          for (final e in remote[t]!.entries) {
            final old = existing[t]![e.key];
            if (old == null) {
              await tx.insert(t, e.value);
              changed = true;
            } else if (e.value.entries.any(
              (field) => old[field.key] != field.value,
            )) {
              await tx.update(t, e.value, where: 'id=?', whereArgs: [e.key]);
              changed = true;
            }
          }
        }
        await tx.delete('applying');
        return changed;
      });
  Future<void> prepareQueue() async {
    await _database.transaction((tx) async {
      await tx.execute(
        'CREATE TABLE IF NOT EXISTS outbox(seq INTEGER PRIMARY KEY AUTOINCREMENT, entity TEXT, rowid_local INTEGER, UNIQUE(entity,rowid_local))',
      );
      await tx.execute('CREATE TABLE IF NOT EXISTS applying(flag INTEGER)');
      for (final table in ['categories', 'transactions', 'budgets']) {
        for (final op in ['INSERT', 'UPDATE', 'DELETE']) {
          final ref = op == 'DELETE' ? 'OLD' : 'NEW';
          await tx.execute(
            '''CREATE TRIGGER IF NOT EXISTS queue_${table}_$op AFTER $op ON $table
          WHEN NOT EXISTS(SELECT 1 FROM applying)
          BEGIN
          DELETE FROM outbox WHERE entity='$table' AND rowid_local=$ref.id;
          INSERT INTO outbox(entity,rowid_local) VALUES('$table',$ref.id);
          END''',
          );
        }
      }
    });
  }

  static Future<LocalDatabase> open({String? databasePath}) async {
    final root = databasePath == null ? await getDatabasesPath() : null;
    final database = await openDatabase(
      databasePath ?? path.join(root!, 'kasku.db'),
      version: 2,
      onConfigure: (db) async => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            icon_key TEXT NOT NULL,
            is_default INTEGER NOT NULL DEFAULT 1
          )
        ''');
        await db.execute('''
          CREATE TABLE transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            amount_minor INTEGER NOT NULL CHECK(amount_minor > 0),
            category_id INTEGER NOT NULL,
            type TEXT NOT NULL CHECK(type IN ('income', 'expense')),
            transaction_date TEXT NOT NULL,
            note TEXT NOT NULL DEFAULT '',
            currency_code TEXT NOT NULL DEFAULT 'IDR',
            base_amount_minor INTEGER,
            exchange_rate REAL NOT NULL DEFAULT 1,
            sync_status TEXT NOT NULL DEFAULT 'pending',
            FOREIGN KEY(category_id) REFERENCES categories(id)
          )
        ''');
        await db.execute('''
          CREATE TABLE budgets (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            month_key TEXT NOT NULL,
            category_id INTEGER NOT NULL,
            limit_minor INTEGER NOT NULL CHECK(limit_minor > 0),
            UNIQUE(month_key, category_id),
            FOREIGN KEY(category_id) REFERENCES categories(id)
          )
        ''');
        await db.execute(
          'CREATE INDEX idx_transactions_date ON transactions(transaction_date)',
        );
        await db.execute(
          'CREATE INDEX idx_transactions_sync ON transactions(sync_status)',
        );
        final batch = db.batch();
        for (final category in _starterCategories) {
          batch.insert('categories', category);
        }
        await batch.commit(noResult: true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE transactions ADD COLUMN base_amount_minor INTEGER',
          );
          await db.execute(
            'ALTER TABLE transactions ADD COLUMN exchange_rate REAL NOT NULL DEFAULT 1',
          );
          await db.execute(
            'UPDATE transactions SET base_amount_minor = amount_minor WHERE currency_code = \'IDR\'',
          );
        }
      },
    );
    return LocalDatabase._(database);
  }

  Future<List<CategoryRecord>> getCategories({String? type}) async {
    final rows = await _database.query(
      'categories',
      where: type == null ? null : 'type = ?',
      whereArgs: type == null ? null : [type],
      orderBy: 'name COLLATE NOCASE',
    );
    return rows.map(CategoryRecord.fromMap).toList();
  }

  Future<List<TransactionRecord>> getTransactions({
    required DateTime from,
    required DateTime until,
  }) async {
    final rows = await _database.rawQuery(
      '''SELECT t.*, c.name AS category_name
         FROM transactions t JOIN categories c ON c.id = t.category_id
         WHERE t.transaction_date >= ? AND t.transaction_date < ?
         ORDER BY t.transaction_date DESC, t.id DESC''',
      [_dateOnly(from), _dateOnly(until)],
    );
    return rows.map(TransactionRecord.fromMap).toList();
  }

  Future<int> insertTransaction(TransactionRecord transaction) =>
      _database.insert('transactions', {
        ...transaction.toMap(),
        if (owner != null) 'id': _newId(),
      });

  Future<int> updateTransaction(TransactionRecord transaction) async {
    if (transaction.id == null) throw ArgumentError('ID transaksi wajib ada.');
    return _database.update(
      'transactions',
      {...transaction.toMap(), if (owner != null) 'sync_status': 'pending'},
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<int> deleteTransaction(int id) =>
      _database.delete('transactions', where: 'id = ?', whereArgs: [id]);

  Future<List<BudgetRecord>> getBudgets(String monthKey) async {
    final rows = await _database.query(
      'budgets',
      where: 'month_key = ?',
      whereArgs: [monthKey],
    );
    return rows.map(BudgetRecord.fromMap).toList();
  }

  Future<int> saveBudget(BudgetRecord budget) async {
    final previous = await _database.query(
      'budgets',
      where: 'month_key=? AND category_id=?',
      whereArgs: [budget.monthKey, budget.categoryId],
    );
    return _database.insert('budgets', {
      ...budget.toMap(),
      if (owner != null)
        'id': previous.isEmpty ? (budget.id ?? _newId()) : previous.first['id'],
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<int> deleteBudget(int id) =>
      _database.delete('budgets', where: 'id = ?', whereArgs: [id]);

  Future<int> addCategory(String name, String type) async {
    final clean = name.trim();
    if (clean.isEmpty ||
        clean.length > 50 ||
        !['income', 'expense'].contains(type)) {
      throw ArgumentError('Nama atau jenis kategori tidak valid.');
    }
    final existing = await _database.query(
      'categories',
      where: 'LOWER(name) = LOWER(?) AND type = ?',
      whereArgs: [clean, type],
    );
    if (existing.isNotEmpty) throw ArgumentError('Kategori sudah ada.');
    return _database.insert('categories', {
      if (owner != null) 'id': _newId(),
      'name': clean,
      'type': type,
      'icon_key': 'more',
      'is_default': 0,
    });
  }

  Future<Map<String, Object?>> exportData() async => {
    'version': 1,
    'categories': await _database.query('categories'),
    'transactions': await _database.query('transactions'),
    'budgets': await _database.query('budgets'),
  };

  Future<void> restoreData(Map<String, dynamic> data) async {
    if (data['version'] != 1) {
      throw const FormatException('Versi cadangan tidak didukung.');
    }
    final tables = <String, List<Map<String, Object?>>>{};
    for (final name in ['categories', 'transactions', 'budgets']) {
      final rows = data[name];
      if (rows is! List) throw const FormatException('Cadangan tidak lengkap.');
      tables[name] = rows
          .map((row) => Map<String, Object?>.from(row as Map))
          .toList();
    }
    await _database.transaction((txn) async {
      if (owner != null) throw StateError('Pemulihan hanya untuk data lokal.');
      await txn.delete('budgets');
      await txn.delete('transactions');
      await txn.delete('categories');
      for (final name in ['categories', 'transactions', 'budgets']) {
        for (final row in tables[name]!) {
          await txn.insert(
            name,
            row,
            conflictAlgorithm: ConflictAlgorithm.abort,
          );
        }
      }
    });
  }

  Future<void> close() => _database.close();
}

const _starterCategories = [
  {'name': 'Makan & minum', 'type': 'expense', 'icon_key': 'restaurant'},
  {'name': 'Transportasi', 'type': 'expense', 'icon_key': 'transport'},
  {'name': 'Tempat tinggal', 'type': 'expense', 'icon_key': 'home'},
  {'name': 'Kuliah', 'type': 'expense', 'icon_key': 'school'},
  {'name': 'Kesehatan', 'type': 'expense', 'icon_key': 'health'},
  {'name': 'Lainnya', 'type': 'expense', 'icon_key': 'more'},
  {'name': 'Uang bulanan', 'type': 'income', 'icon_key': 'wallet'},
  {'name': 'Gaji / kerja', 'type': 'income', 'icon_key': 'work'},
  {'name': 'Beasiswa', 'type': 'income', 'icon_key': 'school'},
];

String _dateOnly(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
