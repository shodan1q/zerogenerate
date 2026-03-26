import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vault_ledger/screens/dashboard_screen.dart';
import 'package:vault_ledger/providers/providers.dart';
import 'package:vault_ledger/models/transaction.dart' as app;
import 'package:vault_ledger/models/category.dart';
import 'package:vault_ledger/widgets/glass_card.dart';
import 'package:vault_ledger/widgets/donut_chart.dart';
import 'package:vault_ledger/services/admob_service.dart';
import 'package:vault_ledger/services/database_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vault_ledger/services/preferences_service.dart';

class _FakeTransactionsNotifier extends TransactionsNotifier {
  _FakeTransactionsNotifier(AsyncValue<List<app.Transaction>> initial)
      : super(DatabaseService()) {
    state = initial;
  }

  @override
  Future<void> loadTransactions({String? monthKey}) async {}
}

Widget buildTestWidget(Widget child, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      home: child,
    ),
  );
}

void main() {
  List<Override> commonOverrides(PreferencesService prefs, {
    AsyncValue<List<app.Transaction>> transactionsState = const AsyncValue.data([]),
  }) {
    return [
      preferencesServiceProvider.overrideWithValue(prefs),
      transactionsProvider.overrideWith((ref) => _FakeTransactionsNotifier(transactionsState)),
      monthlySnapshotProvider.overrideWith((ref, monthKey) async => {'income': 0.0, 'expense': 0.0}),
    ];
  }

  group('DashboardScreen', () {
    testWidgets('renders scaffold', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.init();

      await tester.pumpWidget(
        buildTestWidget(
          const DashboardScreen(),
          overrides: commonOverrides(prefs),
        ),
      );
      await tester.pump();

      expect(find.byType(Scaffold), findsOneWidget);
    });

    testWidgets('shows empty state when no transactions', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.init();

      await tester.pumpWidget(
        buildTestWidget(
          const DashboardScreen(),
          overrides: commonOverrides(prefs),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('No transactions yet'), findsOneWidget);
    });

    testWidgets('displays category chips', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.init();

      await tester.pumpWidget(
        buildTestWidget(
          const DashboardScreen(),
          overrides: commonOverrides(prefs),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(ListView), findsWidgets);
    });

    testWidgets('has transparent scaffold background', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.init();

      await tester.pumpWidget(
        buildTestWidget(
          const DashboardScreen(),
          overrides: commonOverrides(prefs),
        ),
      );
      await tester.pump();

      final scaffold = tester.widget<Scaffold>(find.byType(Scaffold));
      expect(scaffold.backgroundColor, Colors.transparent);
    });

    testWidgets('shows loading indicator while data loads', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.init();

      await tester.pumpWidget(
        buildTestWidget(
          const DashboardScreen(),
          overrides: [
            preferencesServiceProvider.overrideWithValue(prefs),
            transactionsProvider.overrideWith((ref) => _FakeTransactionsNotifier(const AsyncValue.loading())),
            monthlySnapshotProvider.overrideWith((ref, monthKey) => Future.delayed(const Duration(seconds: 10), () => {'income': 0.0, 'expense': 0.0})),
          ],
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsWidgets);
    });

    testWidgets('renders glass cards', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.init();

      await tester.pumpWidget(
        buildTestWidget(
          const DashboardScreen(),
          overrides: commonOverrides(prefs),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(GlassCard), findsWidgets);
    });

    testWidgets('has safe area', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.init();

      await tester.pumpWidget(
        buildTestWidget(
          const DashboardScreen(),
          overrides: commonOverrides(prefs),
        ),
      );
      await tester.pump();

      expect(find.byType(SafeArea), findsOneWidget);
    });
  });
}
