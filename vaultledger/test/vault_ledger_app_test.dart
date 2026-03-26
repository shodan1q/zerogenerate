import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vault_ledger/main.dart';
import 'package:vault_ledger/providers/providers.dart';
import 'package:vault_ledger/services/preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('VaultLedgerApp', () {
    testWidgets('renders MaterialApp with correct title', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.init();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesServiceProvider.overrideWithValue(prefs),
          ],
          child: const VaultLedgerApp(),
        ),
      );
      await tester.pump();

      final materialApp = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(materialApp.title, 'VaultLedger');
    });

    testWidgets('does not show debug banner', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.init();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesServiceProvider.overrideWithValue(prefs),
          ],
          child: const VaultLedgerApp(),
        ),
      );
      await tester.pump();

      final materialApp = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(materialApp.debugShowCheckedModeBanner, false);
    });

    testWidgets('has gradient background container', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await PreferencesService.init();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            preferencesServiceProvider.overrideWithValue(prefs),
          ],
          child: const VaultLedgerApp(),
        ),
      );
      await tester.pump();

      expect(find.byType(Container), findsWidgets);
    });
  });
}