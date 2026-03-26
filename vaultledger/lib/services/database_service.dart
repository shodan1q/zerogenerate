import 'dart:async';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import '../models/transaction.dart' as app;
import '../models/budget.dart';

class DatabaseService {
  static Database? _database;
  static final DatabaseService _instance = DatabaseService._internal();

  factory DatabaseService() {
    return _instance;
  }

  DatabaseService._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'vault_ledger.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE transactions (
        id TEXT PRIMARY KEY,
        amount REAL NOT NULL,
        type TEXT NOT NULL,
        categoryId TEXT NOT NULL,
        note TEXT,
        date TEXT NOT NULL,
        createdAt TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE budgets (
        id TEXT PRIMARY KEY,
        categoryId TEXT NOT NULL,
        monthKey TEXT NOT NULL,
        limitAmount REAL NOT NULL
      )
    ''');
  }

  // Transaction CRUD
  Future<int> insertTransaction(app.Transaction transaction) async {
    final db = await database;
    return db.insert('transactions', transaction.toMap());
  }

  Future<List<app.Transaction>> getTransactions({String? monthKey}) async {
    final db = await database;
    List<Map<String, dynamic>> maps;
    if (monthKey != null) {
      maps = await db.query(
        'transactions',
        where: "date LIKE ?",
        whereArgs: ['$monthKey%'],
        orderBy: 'date DESC',
      );
    } else {
      maps = await db.query('transactions', orderBy: 'date DESC');
    }
    return maps.map((m) => app.Transaction.fromMap(m)).toList();
  }

  Future<int> deleteTransaction(String id) async {
    final db = await database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> updateTransaction(app.Transaction transaction) async {
    final db = await database;
    return db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  // Budget CRUD
  Future<List<Budget>> getBudgets({String? monthKey}) async {
    final db = await database;
    List<Map<String, dynamic>> maps;
    if (monthKey != null) {
      maps = await db.query(
        'budgets',
        where: 'monthKey = ?',
        whereArgs: [monthKey],
      );
    } else {
      maps = await db.query('budgets');
    }
    return maps.map((m) => Budget.fromMap(m)).toList();
  }

  Future<int> insertBudget(Budget budget) async {
    final db = await database;
    return db.insert('budgets', budget.toMap());
  }

  Future<int> updateBudget(Budget budget) async {
    final db = await database;
    return db.update(
      'budgets',
      budget.toMap(),
      where: 'id = ?',
      whereArgs: [budget.id],
    );
  }

  Future<int> deleteBudget(String id) async {
    final db = await database;
    return db.delete('budgets', where: 'id = ?', whereArgs: [id]);
  }

  // Analytics
  Future<Map<String, double>> getMonthlySnapshot(String monthKey) async {
    final db = await database;
    final incomeResult = await db.rawQuery(
      "SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE type = 'income' AND date LIKE ?",
      ['$monthKey%'],
    );
    final expenseResult = await db.rawQuery(
      "SELECT COALESCE(SUM(amount), 0) as total FROM transactions WHERE type = 'expense' AND date LIKE ?",
      ['$monthKey%'],
    );
    final income = (incomeResult.first['total'] as num).toDouble();
    final expense = (expenseResult.first['total'] as num).toDouble();
    return {
      'income': income,
      'expense': expense,
      'balance': income - expense,
    };
  }

  Future<Map<String, double>> getCategoryBreakdown(String monthKey, String type) async {
    final db = await database;
    final results = await db.rawQuery(
      'SELECT categoryId, SUM(amount) as total FROM transactions WHERE type = ? AND date LIKE ? GROUP BY categoryId',
      [type, '$monthKey%'],
    );
    final breakdown = <String, double>{};
    for (final row in results) {
      breakdown[row['categoryId'] as String] = (row['total'] as num).toDouble();
    }
    return breakdown;
  }

  Future<List<Map<String, double>>> getLast6MonthsData() async {
    final now = DateTime.now();
    final result = <Map<String, double>>[];
    for (int i = 5; i >= 0; i--) {
      final date = DateTime(now.year, now.month - i, 1);
      final monthKey = '${date.year}-${date.month.toString().padLeft(2, '0')}';
      final snapshot = await getMonthlySnapshot(monthKey);
      result.add(snapshot);
    }
    return result;
  }
}
