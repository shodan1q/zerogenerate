import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/database_service.dart';
import '../services/preferences_service.dart';
import '../models/transaction.dart' as app;
import '../models/budget.dart';
import '../models/user_settings.dart';

// Database service provider
final databaseServiceProvider = Provider<DatabaseService>((ref) {
  return DatabaseService();
});

// Preferences provider
final preferencesServiceProvider = Provider<PreferencesService>((ref) {
  throw UnimplementedError('Must be overridden in main');
});

// Settings provider
final settingsProvider = StateNotifierProvider<SettingsNotifier, UserSettings>((ref) {
  final prefsService = ref.watch(preferencesServiceProvider);
  return SettingsNotifier(prefsService);
});

class SettingsNotifier extends StateNotifier<UserSettings> {
  final PreferencesService _prefsService;

  SettingsNotifier(this._prefsService) : super(UserSettings()) {
    state = _prefsService.loadSettings();
  }

  Future<void> updateLocale(String locale) async {
    await _prefsService.saveLocale(locale);
    state = state.copyWith(locale: locale);
  }

  Future<void> updateCurrency(String currency) async {
    await _prefsService.saveCurrency(currency);
    state = state.copyWith(currencySymbol: currency);
  }
}

// Transactions provider
final transactionsProvider = StateNotifierProvider<TransactionsNotifier, AsyncValue<List<app.Transaction>>>((ref) {
  final dbService = ref.watch(databaseServiceProvider);
  return TransactionsNotifier(dbService);
});

class TransactionsNotifier extends StateNotifier<AsyncValue<List<app.Transaction>>> {
  final DatabaseService _dbService;

  TransactionsNotifier(this._dbService) : super(const AsyncValue.loading()) {
    loadTransactions();
  }

  Future<void> loadTransactions({String? monthKey}) async {
    state = const AsyncValue.loading();
    try {
      final transactions = await _dbService.getTransactions(monthKey: monthKey);
      state = AsyncValue.data(transactions);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addTransaction(app.Transaction transaction) async {
    await _dbService.insertTransaction(transaction);
    await loadTransactions();
  }

  Future<void> removeTransaction(String id) async {
    await _dbService.deleteTransaction(id);
    await loadTransactions();
  }
}

// Budget provider
final budgetProvider = StateNotifierProvider<BudgetNotifier, AsyncValue<List<Budget>>>((ref) {
  final dbService = ref.watch(databaseServiceProvider);
  return BudgetNotifier(dbService);
});

class BudgetNotifier extends StateNotifier<AsyncValue<List<Budget>>> {
  final DatabaseService _dbService;

  BudgetNotifier(this._dbService) : super(const AsyncValue.loading());

  Future<void> loadBudgets(String monthKey) async {
    state = const AsyncValue.loading();
    try {
      final budgets = await _dbService.getBudgets(monthKey: monthKey);
      state = AsyncValue.data(budgets);
    } catch (e, st) {
      state = AsyncValue.error(e, st);
    }
  }

  Future<void> addBudget(Budget budget) async {
    await _dbService.insertBudget(budget);
    final monthKey = budget.monthKey;
    await loadBudgets(monthKey);
  }

  Future<void> updateBudget(Budget budget) async {
    await _dbService.updateBudget(budget);
    final monthKey = budget.monthKey;
    await loadBudgets(monthKey);
  }

  Future<void> removeBudget(String id, String monthKey) async {
    await _dbService.deleteBudget(id);
    await loadBudgets(monthKey);
  }
}

// Monthly snapshot provider
final monthlySnapshotProvider = FutureProvider.family<Map<String, double>, String>((ref, monthKey) async {
  final dbService = ref.watch(databaseServiceProvider);
  return dbService.getMonthlySnapshot(monthKey);
});

// Category breakdown provider
final categoryBreakdownProvider = FutureProvider.family<Map<String, double>, String>((ref, key) async {
  final dbService = ref.watch(databaseServiceProvider);
  final parts = key.split('|');
  final monthKey = parts[0];
  final type = parts.length > 1 ? parts[1] : 'expense';
  return dbService.getCategoryBreakdown(monthKey, type);
});

// Last 6 months provider
final last6MonthsProvider = FutureProvider<List<Map<String, double>>>((ref) async {
  final dbService = ref.watch(databaseServiceProvider);
  return dbService.getLast6MonthsData();
});