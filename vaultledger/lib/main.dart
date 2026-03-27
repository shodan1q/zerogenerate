import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'theme/app_theme.dart';
import 'router/app_router.dart';
import 'providers/providers.dart';
import 'services/preferences_service.dart';
import 'services/admob_service.dart';
import 'services/database_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await AdMobService.initialize();
  } catch (_) {
    // AdMob may fail on simulator or without valid config; continue gracefully.
  }
  final preferencesService = await PreferencesService.init();

  // Ensure database is initialized
  try {
    await DatabaseService().database;
  } catch (_) {
    // Database init may fail; screens handle errors via AsyncValue.
  }

  runApp(
    ProviderScope(
      overrides: [
        preferencesServiceProvider.overrideWithValue(preferencesService),
      ],
      child: const VaultLedgerApp(),
    ),
  );
}

class VaultLedgerApp extends ConsumerWidget {
  const VaultLedgerApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final locale = Locale(settings.locale);

    return MaterialApp.router(
      title: 'VaultLedger',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      locale: locale,
      supportedLocales: const [
        Locale('en'),
        Locale('zh'),
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: appRouter,
      builder: (context, child) {
        return Container(
          decoration: const BoxDecoration(
            gradient: AppGradients.backgroundGradient,
          ),
          child: child,
        );
      },
    );
  }
}