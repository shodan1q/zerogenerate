import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:aether_cast/models/weather_models.dart';
import 'package:aether_cast/providers/weather_provider.dart';
import 'package:aether_cast/services/locale_service.dart';
import 'package:aether_cast/theme/app_theme.dart';
import 'package:aether_cast/widgets/particle_weather_canvas.dart';
import 'package:aether_cast/widgets/temperature_display.dart';
import 'package:aether_cast/widgets/forecast_card.dart';
import 'package:aether_cast/widgets/glass_container.dart';
import 'package:aether_cast/widgets/arc_gauge.dart';
import 'package:aether_cast/widgets/sunrise_sunset_arc.dart';
import 'package:aether_cast/widgets/admob_banner.dart';
import 'package:aether_cast/widgets/pull_to_refresh_overlay.dart';
import 'dart:math';

class WeatherHomeScreen extends StatefulWidget {
  final WeatherProvider weatherProvider;

  const WeatherHomeScreen({
    Key? key,
    required this.weatherProvider,
  }) : super(key: key);

  @override
  State<WeatherHomeScreen> createState() => _WeatherHomeScreenState();
}

class _WeatherHomeScreenState extends State<WeatherHomeScreen>
    with TickerProviderStateMixin {
  WeatherProvider get _provider => widget.weatherProvider;
  LocaleService get _locale => LocaleService.instance;
  int _currentTabIndex = 0;

  late AnimationController _entranceController;
  late Animation<double> _headerOpacity;
  late Animation<double> _headerSlide;
  late Animation<double> _temperatureOpacity;
  late Animation<double> _temperatureScale;
  late Animation<double> _conditionOpacity;
  late Animation<double> _conditionSlide;
  late Animation<double> _forecastOpacity;
  late Animation<double> _forecastSlide;
  late Animation<double> _metricsOpacity;
  late Animation<double> _metricsSlide;

  late AnimationController _ambientController;
  late Animation<double> _ambientAnimation;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _headerOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
      ),
    );

    _headerSlide = Tween<double>(begin: -20.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.3, curve: Curves.easeOutCubic),
      ),
    );

    _temperatureOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.1, 0.4, curve: Curves.easeOut),
      ),
    );

    _temperatureScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.1, 0.45, curve: Curves.easeOutBack),
      ),
    );

    _conditionOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.2, 0.5, curve: Curves.easeOut),
      ),
    );

    _conditionSlide = Tween<double>(begin: 20.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.2, 0.5, curve: Curves.easeOutCubic),
      ),
    );

    _forecastOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.35, 0.65, curve: Curves.easeOut),
      ),
    );

    _forecastSlide = Tween<double>(begin: 40.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.35, 0.7, curve: Curves.easeOutCubic),
      ),
    );

    _metricsOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.5, 0.8, curve: Curves.easeOut),
      ),
    );

    _metricsSlide = Tween<double>(begin: 40.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.5, 0.85, curve: Curves.easeOutCubic),
      ),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 6000),
    );
    _ambientAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ambientController, curve: Curves.easeInOut),
    );
    _ambientController.repeat(reverse: true);

    _entranceController.forward();
    _provider.addListener(_onProviderChanged);
  }

  void _onProviderChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _provider.removeListener(_onProviderChanged);
    _entranceController.dispose();
    _ambientController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    HapticFeedback.mediumImpact();
    await _provider.refreshWeather();
  }

  void _onBottomNavTap(int index) {
    if (index == _currentTabIndex) return;
    HapticFeedback.lightImpact();
    setState(() {
      _currentTabIndex = index;
    });
    switch (index) {
      case 0:
        // Already on home
        break;
      case 1:
        context.push('/forecast');
        // Reset to home tab after navigation
        Future<void>.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            setState(() {
              _currentTabIndex = 0;
            });
          }
        });
        break;
      case 2:
        context.push('/metrics');
        Future<void>.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            setState(() {
              _currentTabIndex = 0;
            });
          }
        });
        break;
      case 3:
        context.push('/settings');
        Future<void>.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            setState(() {
              _currentTabIndex = 0;
            });
          }
        });
        break;
    }
  }

  String _getConditionZh(WeatherCondition condition) {
    switch (condition) {
      case WeatherCondition.sunny:
        return '\u6674\u5929';
      case WeatherCondition.cloudy:
        return '\u591A\u4E91';
      case WeatherCondition.partlyCloudy:
        return '\u5C40\u90E8\u591A\u4E91';
      case WeatherCondition.rainy:
        return '\u5C0F\u96E8';
      case WeatherCondition.heavyRain:
        return '\u5927\u96E8';
      case WeatherCondition.thunderstorm:
        return '\u96F7\u66B4';
      case WeatherCondition.snow:
        return '\u5C0F\u96EA';
      case WeatherCondition.heavySnow:
        return '\u5927\u96EA';
      case WeatherCondition.fog:
        return '\u96FE';
      case WeatherCondition.haze:
        return '\u971C\u973E';
      case WeatherCondition.windy:
        return '\u5927\u98CE';
      case WeatherCondition.unknown:
        return '--';
    }
  }

  String _getConditionEn(WeatherCondition condition) {
    switch (condition) {
      case WeatherCondition.sunny:
        return 'Clear Sky';
      case WeatherCondition.cloudy:
        return 'Cloudy';
      case WeatherCondition.partlyCloudy:
        return 'Partly Cloudy';
      case WeatherCondition.rainy:
        return 'Light Rain';
      case WeatherCondition.heavyRain:
        return 'Heavy Rain';
      case WeatherCondition.thunderstorm:
        return 'Thunderstorm';
      case WeatherCondition.snow:
        return 'Light Snow';
      case WeatherCondition.heavySnow:
        return 'Heavy Snow';
      case WeatherCondition.fog:
        return 'Foggy';
      case WeatherCondition.haze:
        return 'Haze';
      case WeatherCondition.windy:
        return 'Windy';
      case WeatherCondition.unknown:
        return '--';
    }
  }

  String _getConditionDescription(WeatherCondition condition) {
    return _locale.tr(
      _getConditionZh(condition),
      _getConditionEn(condition),
    );
  }

  IconData _getConditionIcon(WeatherCondition condition) {
    switch (condition) {
      case WeatherCondition.sunny:
        return Icons.wb_sunny;
      case WeatherCondition.cloudy:
        return Icons.cloud;
      case WeatherCondition.partlyCloudy:
        return Icons.cloud_queue;
      case WeatherCondition.rainy:
      case WeatherCondition.heavyRain:
        return Icons.water_drop;
      case WeatherCondition.thunderstorm:
        return Icons.flash_on;
      case WeatherCondition.snow:
      case WeatherCondition.heavySnow:
        return Icons.ac_unit;
      case WeatherCondition.fog:
      case WeatherCondition.haze:
        return Icons.foggy;
      case WeatherCondition.windy:
        return Icons.air;
      case WeatherCondition.unknown:
        return Icons.wb_cloudy;
    }
  }

  String _formatTime(DateTime time) {
    final String h = time.hour.toString().padLeft(2, '0');
    final String m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _getCityDisplayName() {
    final String name = _provider.selectedCity?.name ?? '';
    if (name.isEmpty) return '--';
    if (_locale.isChinese && name == 'Shanghai') {
      return '\u4E0A\u6D77';
    }
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final CurrentWeather? weather = _provider.currentWeather;
    final WeatherCondition condition = weather?.condition ?? WeatherCondition.sunny;
    final SunCycle sunCycle = weather?.sunCycle ?? SunCycle.daylight;
    final bool isLoading = _provider.isLoading;
    final String? errorMessage = _provider.errorMessage;

    return Scaffold(
      body: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _entranceController,
          _ambientController,
        ]),
        builder: (BuildContext context, Widget? child) {
          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: ParticleWeatherCanvas(
                  condition: condition,
                  sunCycle: sunCycle,
                ),
              ),
              Positioned.fill(
                child: _buildAmbientOverlay(),
              ),
              PullToRefreshOverlay(
                onRefresh: _onRefresh,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: <Widget>[
                    _buildTopBar(context),
                    if (isLoading && weather == null)
                      _buildLoadingIndicator(context)
                    else if (errorMessage != null && weather == null)
                      _buildErrorState(context, errorMessage)
                    else ...<Widget>[
                      _buildCityName(context),
                      _buildTemperatureSection(context, weather),
                      _buildConditionSection(context, weather, condition),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 20),
                      ),
                      _buildMetricCardsGrid(context, weather),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 24),
                      ),
                      _buildHourlyForecastSection(context),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 24),
                      ),
                      _buildSunriseSunsetSection(context, weather),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 24),
                      ),
                      _buildAqiSection(context, weather),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 24),
                      ),
                      _buildForecastSection(context),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 120),
                      ),
                    ],
                  ],
                ),
              ),
              const Positioned(
                left: 0,
                right: 0,
                bottom: 50,
                child: AdmobBannerWidget(),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: _buildBottomNavBar(context),
    );
  }

  Widget _buildBottomNavBar(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.primary.withOpacity(0.95),
        border: Border(
          top: BorderSide(
            color: Colors.white.withOpacity(0.08),
            width: 1.0,
          ),
        ),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 50,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: <Widget>[
              _buildNavItem(
                icon: Icons.home_rounded,
                label: _locale.tr('\u9996\u9875', 'Home'),
                index: 0,
              ),
              _buildNavItem(
                icon: Icons.calendar_view_week_rounded,
                label: _locale.tr('7\u5929', '7-Day'),
                index: 1,
              ),
              _buildNavItem(
                icon: Icons.analytics_outlined,
                label: _locale.tr('\u8BE6\u60C5', 'Details'),
                index: 2,
              ),
              _buildNavItem(
                icon: Icons.settings_rounded,
                label: _locale.tr('\u8BBE\u7F6E', 'Settings'),
                index: 3,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required int index,
  }) {
    final bool isActive = index == _currentTabIndex;
    return GestureDetector(
      onTap: () => _onBottomNavTap(index),
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 70,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 22,
              color: isActive
                  ? AppColors.accent
                  : Colors.white.withOpacity(0.4),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                color: isActive
                    ? AppColors.accent
                    : Colors.white.withOpacity(0.4),
                fontWeight: isActive ? FontWeight.w600 : FontWeight.w400,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAmbientOverlay() {
    final double ambientVal = _ambientAnimation.value;
    final double glowX = 0.3 + sin(ambientVal * pi) * 0.4;
    final double glowY = 0.15 + cos(ambientVal * pi * 0.7) * 0.1;
    final double glowOpacity = 0.02 + sin(ambientVal * pi) * 0.015;

    return IgnorePointer(
      child: CustomPaint(
        painter: _AmbientGlowPainter(
          glowX: glowX,
          glowY: glowY,
          glowOpacity: glowOpacity,
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return SliverToBoxAdapter(
      child: Transform.translate(
        offset: Offset(0, _headerSlide.value),
        child: Opacity(
          opacity: _headerOpacity.value,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.push('/cities');
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.08),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.12),
                          width: 1.0,
                        ),
                      ),
                      child: Icon(
                        Icons.location_city_rounded,
                        color: Colors.white.withOpacity(0.7),
                        size: 20,
                      ),
                    ),
                  ),
                  if (_provider.selectedCity != null)
                    _buildCityChip(context),
                  GestureDetector(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      context.push('/settings');
                    },
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white.withOpacity(0.08),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.12),
                          width: 1.0,
                        ),
                      ),
                      child: Icon(
                        Icons.tune_rounded,
                        color: Colors.white.withOpacity(0.7),
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCityChip(BuildContext context) {
    final String cityName = _getCityDisplayName();
    final String country = _provider.selectedCity?.country ?? '';

    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        context.push('/cities');
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          color: Colors.white.withOpacity(0.06),
          border: Border.all(
            color: Colors.white.withOpacity(0.1),
            width: 1.0,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.location_on_outlined,
              size: 14,
              color: AppColors.accent.withOpacity(0.8),
            ),
            const SizedBox(width: 6),
            Text(
              cityName,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: 13,
                color: Colors.white.withOpacity(0.9),
              ),
            ),
            if (country.isNotEmpty) ...<Widget>[
              Text(
                ', ',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 11,
                  color: Colors.white38,
                ),
              ),
              Text(
                country,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 11,
                  color: Colors.white38,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCityName(BuildContext context) {
    return SliverToBoxAdapter(
      child: Transform.translate(
        offset: Offset(0, _headerSlide.value),
        child: Opacity(
          opacity: _headerOpacity.value,
          child: Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Center(
              child: Text(
                _getCityDisplayName(),
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  color: Colors.white.withOpacity(0.9),
                  fontWeight: FontWeight.w300,
                  letterSpacing: 1.0,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLoadingIndicator(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 40,
              height: 40,
              child: CircularProgressIndicator(
                strokeWidth: 2.0,
                valueColor: AlwaysStoppedAnimation<Color>(
                  AppColors.accent.withOpacity(0.6),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _locale.tr('\u52A0\u8F7D\u4E2D...', 'Loading...'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white38,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, String errorMessage) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                Icons.cloud_off_rounded,
                size: 48,
                color: Colors.white.withOpacity(0.3),
              ),
              const SizedBox(height: 16),
              Text(
                _locale.tr('\u52A0\u8F7D\u5929\u6C14\u5931\u8D25', 'Failed to load weather'),
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: Colors.white54,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                errorMessage,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Colors.white30,
                  fontSize: 12,
                ),
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 24),
              GestureDetector(
                onTap: () {
                  HapticFeedback.lightImpact();
                  _provider.refreshWeather();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: AppColors.accent.withOpacity(0.4),
                      width: 1.0,
                    ),
                    color: AppColors.accent.withOpacity(0.1),
                  ),
                  child: Text(
                    _locale.tr('\u91CD\u8BD5', 'Retry'),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: AppColors.accent,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTemperatureSection(BuildContext context, CurrentWeather? weather) {
    return SliverToBoxAdapter(
      child: Opacity(
        opacity: _temperatureOpacity.value,
        child: Transform.scale(
          scale: _temperatureScale.value,
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child: Center(
              child: TemperatureDisplay(
                temperature: weather?.temperature ?? 0.0,
                useMetric: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConditionSection(
      BuildContext context, CurrentWeather? weather, WeatherCondition condition) {
    final String conditionLabel = _getConditionDescription(condition);

    return SliverToBoxAdapter(
      child: Transform.translate(
        offset: Offset(0, _conditionSlide.value),
        child: Opacity(
          opacity: _conditionOpacity.value,
          child: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Center(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Icon(
                    _getConditionIcon(condition),
                    size: 18,
                    color: AppColors.accent.withOpacity(0.7),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    conditionLabel,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white.withOpacity(0.8),
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCardsGrid(BuildContext context, CurrentWeather? weather) {
    if (weather == null) return const SliverToBoxAdapter(child: SizedBox.shrink());

    final AtmosphericMetrics metrics = weather.metrics;

    return SliverToBoxAdapter(
      child: Transform.translate(
        offset: Offset(0, _conditionSlide.value * 0.8),
        child: Opacity(
          opacity: _conditionOpacity.value,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _buildMetricCard(
                        context,
                        icon: Icons.thermostat_outlined,
                        label: _locale.tr('\u4F53\u611F\u6E29\u5EA6', 'Feels Like'),
                        value: '${weather.feelsLike.round()}\u00B0',
                        color: const Color(0xFFFFAB40),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        context,
                        icon: Icons.water_drop_outlined,
                        label: _locale.tr('\u6E7F\u5EA6', 'Humidity'),
                        value: '${metrics.humidity}%',
                        color: AppColors.accent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _buildMetricCard(
                        context,
                        icon: Icons.air,
                        label: _locale.tr('\u98CE\u901F', 'Wind'),
                        value: '${metrics.windSpeed.round()} km/h',
                        color: const Color(0xFF81D4FA),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMetricCard(
                        context,
                        icon: Icons.compress,
                        label: _locale.tr('\u6C14\u538B', 'Pressure'),
                        value: '${metrics.pressureHpa.round()} hPa',
                        color: const Color(0xFFCE93D8),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetricCard(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return GlassContainer(
      borderRadius: 16,
      fillColor: Colors.white.withOpacity(0.05),
      borderColor: Colors.white.withOpacity(0.08),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: color.withOpacity(0.12),
              border: Border.all(
                color: color.withOpacity(0.25),
                width: 1.0,
              ),
            ),
            child: Icon(
              icon,
              size: 16,
              color: color.withOpacity(0.9),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  value,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 11,
                    color: Colors.white38,
                    letterSpacing: 0.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHourlyForecastSection(BuildContext context) {
    final List<HourlyData> hourly = _provider.hourlyForecast;

    return SliverToBoxAdapter(
      child: Transform.translate(
        offset: Offset(0, _forecastSlide.value),
        child: Opacity(
          opacity: _forecastOpacity.value,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  _locale.tr('24\u5C0F\u65F6\u9884\u62A5', '24-Hour Forecast'),
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                    letterSpacing: 1.0,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 110,
                child: hourly.isEmpty
                    ? Center(
                        child: Text(
                          _locale.tr('\u65E0\u6570\u636E', 'No data'),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white24,
                          ),
                        ),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: hourly.length,
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(width: 4),
                        itemBuilder: (BuildContext context, int index) {
                          final HourlyData h = hourly[index];
                          final bool isNow = index == 0;
                          return _buildHourlyItem(context, h, isNow);
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHourlyItem(BuildContext context, HourlyData data, bool isNow) {
    final String timeLabel = isNow
        ? _locale.tr('\u73B0\u5728', 'Now')
        : '${data.time.hour.toString().padLeft(2, '0')}:00';

    return Container(
      width: 58,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: isNow
            ? AppColors.accent.withOpacity(0.12)
            : Colors.white.withOpacity(0.04),
        border: Border.all(
          color: isNow
              ? AppColors.accent.withOpacity(0.3)
              : Colors.white.withOpacity(0.06),
          width: 1.0,
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Text(
            timeLabel,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: 10,
              color: isNow ? Colors.white : Colors.white54,
              fontWeight: isNow ? FontWeight.w600 : FontWeight.w400,
            ),
          ),
          const SizedBox(height: 6),
          Icon(
            _getConditionIcon(data.condition),
            size: 18,
            color: _conditionIconColor(data.condition),
          ),
          const SizedBox(height: 6),
          Text(
            '${data.temperature.round()}\u00B0',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.9),
            ),
          ),
          if (data.precipitation > 0.05) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              '${(data.precipitation * 100).round()}%',
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontSize: 9,
                color: AppColors.accent.withOpacity(0.7),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Color _conditionIconColor(WeatherCondition condition) {
    switch (condition) {
      case WeatherCondition.sunny:
        return const Color(0xFFFFD54F);
      case WeatherCondition.cloudy:
      case WeatherCondition.partlyCloudy:
        return const Color(0xFF90A4AE);
      case WeatherCondition.rainy:
      case WeatherCondition.heavyRain:
        return AppColors.accent;
      case WeatherCondition.snow:
      case WeatherCondition.heavySnow:
        return const Color(0xFFE0E0E0);
      case WeatherCondition.thunderstorm:
        return const Color(0xFFFFAB40);
      case WeatherCondition.fog:
      case WeatherCondition.haze:
        return const Color(0xFFBDBDBD);
      case WeatherCondition.windy:
        return const Color(0xFF81D4FA);
      case WeatherCondition.unknown:
        return Colors.white54;
    }
  }

  Widget _buildSunriseSunsetSection(BuildContext context, CurrentWeather? weather) {
    if (weather == null) return const SliverToBoxAdapter(child: SizedBox.shrink());

    final AtmosphericMetrics metrics = weather.metrics;

    return SliverToBoxAdapter(
      child: Transform.translate(
        offset: Offset(0, _metricsSlide.value),
        child: Opacity(
          opacity: _metricsOpacity.value,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    _locale.tr('\u65E5\u51FA\u65E5\u843D', 'Sunrise & Sunset'),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                      letterSpacing: 1.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                GlassContainer(
                  borderRadius: 20,
                  fillColor: Colors.white.withOpacity(0.04),
                  borderColor: Colors.white.withOpacity(0.08),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                  child: SunriseSunsetArc(
                    sunriseTime: metrics.sunriseTime,
                    sunsetTime: metrics.sunsetTime,
                    currentTime: DateTime.now(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAqiSection(BuildContext context, CurrentWeather? weather) {
    if (weather == null) return const SliverToBoxAdapter(child: SizedBox.shrink());

    final AtmosphericMetrics metrics = weather.metrics;
    final int aqi = metrics.airQualityIndex;
    final double uvIndex = metrics.uvIndex;

    return SliverToBoxAdapter(
      child: Transform.translate(
        offset: Offset(0, _metricsSlide.value * 0.8),
        child: Opacity(
          opacity: _metricsOpacity.value,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 8),
                  child: Text(
                    _locale.tr('\u7A7A\u6C14\u8D28\u91CF & \u7D2B\u5916\u7EBF', 'Air Quality & UV'),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 12,
                      letterSpacing: 1.0,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                GlassContainer(
                  borderRadius: 20,
                  fillColor: Colors.white.withOpacity(0.04),
                  borderColor: Colors.white.withOpacity(0.08),
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: <Widget>[
                      Expanded(
                        child: ArcGauge(
                          label: _locale.tr('\u7A7A\u6C14\u8D28\u91CF', 'AQI'),
                          valueText: '$aqi',
                          value: aqi.toDouble(),
                          minValue: 0,
                          maxValue: 300,
                          color: _aqiColor(aqi),
                        ),
                      ),
                      Expanded(
                        child: ArcGauge(
                          label: _locale.tr('\u7D2B\u5916\u7EBF\u6307\u6570', 'UV Index'),
                          valueText: uvIndex.toStringAsFixed(1),
                          value: uvIndex,
                          minValue: 0,
                          maxValue: 11,
                          color: _uvColor(uvIndex),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildForecastSection(BuildContext context) {
    final List<DailyForecast> forecasts = _provider.forecasts;

    return SliverToBoxAdapter(
      child: Transform.translate(
        offset: Offset(0, _forecastSlide.value),
        child: Opacity(
          opacity: _forecastOpacity.value,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: GestureDetector(
                  onTap: forecasts.isNotEmpty
                      ? () {
                          HapticFeedback.lightImpact();
                          context.push('/forecast');
                        }
                      : null,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        _locale.tr('7\u5929\u9884\u62A5', '7-Day Forecast'),
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                          letterSpacing: 1.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (forecasts.isNotEmpty)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              _locale.tr('\u8BE6\u60C5', 'Details'),
                              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                color: AppColors.accent.withOpacity(0.6),
                                fontSize: 11,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 10,
                              color: AppColors.accent.withOpacity(0.4),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: forecasts.isEmpty ? 110 : 160,
                child: forecasts.isEmpty
                    ? Center(
                        child: Text(
                          _locale.tr('\u65E0\u9884\u62A5\u6570\u636E', 'No forecast data'),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white24,
                          ),
                        ),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: forecasts.length,
                        separatorBuilder: (BuildContext context, int index) =>
                            const SizedBox(width: 10),
                        itemBuilder: (BuildContext context, int index) {
                          return ForecastCard(
                            forecast: forecasts[index],
                            index: index,
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _aqiColor(int aqi) {
    if (aqi <= 50) return Colors.green;
    if (aqi <= 100) return Colors.yellow;
    if (aqi <= 150) return Colors.orange;
    if (aqi <= 200) return Colors.red;
    if (aqi <= 300) return Colors.purple;
    return const Color(0xFF7E0023);
  }

  Color _uvColor(double uv) {
    if (uv <= 2) return Colors.green;
    if (uv <= 5) return Colors.yellow;
    if (uv <= 7) return Colors.orange;
    if (uv <= 10) return Colors.red;
    return Colors.purple;
  }
}

class _AmbientGlowPainter extends CustomPainter {
  final double glowX;
  final double glowY;
  final double glowOpacity;

  _AmbientGlowPainter({
    required this.glowX,
    required this.glowY,
    required this.glowOpacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (glowOpacity <= 0.001) return;

    final Offset center = Offset(size.width * glowX, size.height * glowY);
    final double radius = size.width * 0.6;

    final Paint glowPaint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          AppColors.accent.withOpacity(glowOpacity),
          AppColors.accent.withOpacity(glowOpacity * 0.3),
          AppColors.accent.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 0.4, 1.0],
      ).createShader(Rect.fromCenter(
        center: center,
        width: radius * 2,
        height: radius * 2,
      ));

    canvas.drawCircle(center, radius, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _AmbientGlowPainter oldDelegate) {
    return oldDelegate.glowX != glowX ||
        oldDelegate.glowY != glowY ||
        oldDelegate.glowOpacity != glowOpacity;
  }
}
