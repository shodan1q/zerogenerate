import 'package:go_router/go_router.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'services/preferences_service.dart';
import 'services/admob_service.dart';
import 'providers/weather_provider.dart';
import 'theme/app_theme.dart';
import 'screens/weather_home_screen.dart';
import 'screens/seven_day_forecast_screen.dart';
import 'screens/metrics_detail_screen.dart';
import 'screens/city_management_screen.dart';
import 'screens/settings_screen.dart';
import 'router/page_transitions.dart';
import 'package:flutter/material.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await PreferencesService.instance.init();
  await AdmobService.initialize();
  runApp(AetherCastApp());
}

class AetherCastApp extends StatefulWidget {
  AetherCastApp({Key? key}) : super(key: key);

  @override
  State<AetherCastApp> createState() => _AetherCastAppState();
}

class _AetherCastAppState extends State<AetherCastApp> {
  final WeatherProvider _weatherProvider = WeatherProvider();
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    _weatherProvider.initialize();
    _weatherProvider.addListener(_onProviderChanged);
    _router = GoRouter(
      initialLocation: '/',
      routes: <RouteBase>[
        GoRoute(
          path: '/',
          pageBuilder: (BuildContext context, GoRouterState state) {
            return CustomTransitionPage<void>(
              key: state.pageKey,
              child: WeatherHomeScreen(weatherProvider: _weatherProvider),
              transitionsBuilder: (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
                Widget child,
              ) {
                return FadeTransition(opacity: animation, child: child);
              },
            );
          },
        ),
        GoRoute(
          path: '/forecast',
          pageBuilder: (BuildContext context, GoRouterState state) {
            return CustomTransitionPage<void>(
              key: state.pageKey,
              child: SevenDayForecastScreen(weatherProvider: _weatherProvider),
              transitionsBuilder: (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
                Widget child,
              ) {
                final Animation<double> fadeAnimation = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                );
                final Animation<Offset> slideAnimation = Tween<Offset>(
                  begin: const Offset(0.0, 0.05),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                ));
                return FadeTransition(
                  opacity: fadeAnimation,
                  child: SlideTransition(
                    position: slideAnimation,
                    child: child,
                  ),
                );
              },
            );
          },
        ),
        GoRoute(
          path: '/metrics',
          pageBuilder: (BuildContext context, GoRouterState state) {
            return CustomTransitionPage<void>(
              key: state.pageKey,
              child: MetricsDetailScreen(weatherProvider: _weatherProvider),
              transitionsBuilder: (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
                Widget child,
              ) {
                final Animation<double> fadeAnimation = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                );
                final Animation<Offset> slideAnimation = Tween<Offset>(
                  begin: const Offset(0.0, 0.05),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                ));
                return FadeTransition(
                  opacity: fadeAnimation,
                  child: SlideTransition(
                    position: slideAnimation,
                    child: child,
                  ),
                );
              },
            );
          },
        ),
        GoRoute(
          path: '/cities',
          pageBuilder: (BuildContext context, GoRouterState state) {
            return CustomTransitionPage<void>(
              key: state.pageKey,
              child: CityManagementScreen(weatherProvider: _weatherProvider),
              transitionsBuilder: (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
                Widget child,
              ) {
                final Animation<double> fadeAnimation = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                );
                final Animation<Offset> slideAnimation = Tween<Offset>(
                  begin: const Offset(0.0, 0.08),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                ));
                return FadeTransition(
                  opacity: fadeAnimation,
                  child: SlideTransition(
                    position: slideAnimation,
                    child: child,
                  ),
                );
              },
            );
          },
        ),
        GoRoute(
          path: '/settings',
          pageBuilder: (BuildContext context, GoRouterState state) {
            return CustomTransitionPage<void>(
              key: state.pageKey,
              child: const SettingsScreen(),
              transitionsBuilder: (
                BuildContext context,
                Animation<double> animation,
                Animation<double> secondaryAnimation,
                Widget child,
              ) {
                final Animation<double> fadeAnimation = CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                );
                final Animation<Offset> slideAnimation = Tween<Offset>(
                  begin: const Offset(0.0, 0.08),
                  end: Offset.zero,
                ).animate(CurvedAnimation(
                  parent: animation,
                  curve: Curves.easeOut,
                ));
                return FadeTransition(
                  opacity: fadeAnimation,
                  child: SlideTransition(
                    position: slideAnimation,
                    child: child,
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }

  void _onProviderChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _weatherProvider.removeListener(_onProviderChanged);
    _weatherProvider.dispose();
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _weatherProvider,
      builder: (BuildContext context, Widget? child) {
        return MaterialApp.router(
          title: 'AetherCast',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.darkTheme,
          routerConfig: _router,
          localizationsDelegates: const <LocalizationsDelegate<dynamic>>[
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: const <Locale>[
            Locale('zh'),
            Locale('en'),
          ],
          locale: Locale(PreferencesService.instance.languageCode),
        );
      },
    );
  }
}