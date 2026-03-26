import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:aether_cast/models/weather_models.dart';
import 'package:aether_cast/providers/weather_provider.dart';
import 'package:aether_cast/widgets/glass_container.dart';
import 'package:aether_cast/widgets/forecast_card.dart';
import 'package:aether_cast/theme/app_theme.dart';
import 'dart:math';

class SevenDayForecastScreen extends StatefulWidget {
  final WeatherProvider weatherProvider;

  const SevenDayForecastScreen({
    Key? key,
    required this.weatherProvider,
  }) : super(key: key);

  @override
  State<SevenDayForecastScreen> createState() => _SevenDayForecastScreenState();
}

class _SevenDayForecastScreenState extends State<SevenDayForecastScreen>
    with TickerProviderStateMixin {
  final Set<int> _expandedIndices = <int>{};

  late AnimationController _entranceController;
  late Animation<double> _headerOpacity;
  late Animation<double> _headerSlide;
  late Animation<double> _summaryOpacity;
  late Animation<double> _summarySlide;

  late AnimationController _ambientController;
  late Animation<double> _ambientAnimation;

  final Map<int, AnimationController> _itemControllers =
      <int, AnimationController>{};
  final Map<int, Animation<double>> _itemSlideAnimations =
      <int, Animation<double>>{};
  final Map<int, Animation<double>> _itemOpacityAnimations =
      <int, Animation<double>>{};

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _headerOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );

    _headerSlide = Tween<double>(begin: -30.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOutCubic),
      ),
    );

    _summaryOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.15, 0.5, curve: Curves.easeOut),
      ),
    );

    _summarySlide = Tween<double>(begin: 25.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.15, 0.55, curve: Curves.easeOutCubic),
      ),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 8000),
    );
    _ambientAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ambientController, curve: Curves.easeInOut),
    );
    _ambientController.repeat(reverse: true);

    _entranceController.forward();

    _initItemAnimations();
  }

  void _initItemAnimations() {
    final int count = widget.weatherProvider.forecasts.length;
    for (int i = 0; i < count; i++) {
      final AnimationController controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 700),
      );
      _itemControllers[i] = controller;

      _itemSlideAnimations[i] = Tween<double>(begin: 60.0, end: 0.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: Curves.easeOutCubic,
        ),
      );

      _itemOpacityAnimations[i] = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
        ),
      );

      final int delayMs = 200 + i * 80;
      Future<void>.delayed(Duration(milliseconds: delayMs), () {
        if (mounted) {
          controller.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    for (final AnimationController controller in _itemControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _toggleExpansion(int index) {
    HapticFeedback.lightImpact();
    setState(() {
      if (_expandedIndices.contains(index)) {
        _expandedIndices.remove(index);
      } else {
        _expandedIndices.add(index);
      }
    });
  }

  IconData _getWeatherIcon(WeatherCondition condition) {
    switch (condition) {
      case WeatherCondition.sunny:
        return Icons.wb_sunny;
      case WeatherCondition.cloudy:
      case WeatherCondition.partlyCloudy:
        return Icons.cloud;
      case WeatherCondition.rainy:
      case WeatherCondition.heavyRain:
        return Icons.water_drop;
      case WeatherCondition.snow:
      case WeatherCondition.heavySnow:
        return Icons.ac_unit;
      case WeatherCondition.thunderstorm:
        return Icons.flash_on;
      case WeatherCondition.fog:
      case WeatherCondition.haze:
        return Icons.foggy;
      default:
        return Icons.wb_cloudy;
    }
  }

  Color _getConditionColor(WeatherCondition condition) {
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

  String _getConditionLabel(WeatherCondition condition) {
    switch (condition) {
      case WeatherCondition.sunny:
        return 'Clear';
      case WeatherCondition.cloudy:
        return 'Cloudy';
      case WeatherCondition.partlyCloudy:
        return 'Partly Cloudy';
      case WeatherCondition.rainy:
        return 'Rain';
      case WeatherCondition.heavyRain:
        return 'Heavy Rain';
      case WeatherCondition.snow:
        return 'Snow';
      case WeatherCondition.heavySnow:
        return 'Heavy Snow';
      case WeatherCondition.thunderstorm:
        return 'Storm';
      case WeatherCondition.fog:
        return 'Fog';
      case WeatherCondition.haze:
        return 'Haze';
      case WeatherCondition.windy:
        return 'Windy';
      case WeatherCondition.unknown:
        return '--';
    }
  }

  String _getDayName(DateTime date) {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime forecastDay = DateTime(date.year, date.month, date.day);
    final int diff = forecastDay.difference(today).inDays;

    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';

    final List<String> days = <String>[
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday'
    ];
    return days[date.weekday - 1];
  }

  String _getShortDate(DateTime date) {
    final List<String> months = <String>[
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return '${months[date.month - 1]} ${date.day}';
  }

  double _findTempRange(List<DailyForecast> forecasts) {
    if (forecasts.isEmpty) return 1.0;
    double minT = double.infinity;
    double maxT = double.negativeInfinity;
    for (final DailyForecast f in forecasts) {
      if (f.lowTemp < minT) minT = f.lowTemp;
      if (f.highTemp > maxT) maxT = f.highTemp;
    }
    final double range = maxT - minT;
    return range > 0 ? range : 1.0;
  }

  double _findGlobalMin(List<DailyForecast> forecasts) {
    if (forecasts.isEmpty) return 0.0;
    double minT = double.infinity;
    for (final DailyForecast f in forecasts) {
      if (f.lowTemp < minT) minT = f.lowTemp;
    }
    return minT;
  }

  Widget _buildTemperatureBar(
    BuildContext context,
    DailyForecast forecast,
    double globalMin,
    double globalRange,
  ) {
    final double lowFraction =
        ((forecast.lowTemp - globalMin) / globalRange).clamp(0.0, 1.0);
    final double highFraction =
        ((forecast.highTemp - globalMin) / globalRange).clamp(0.0, 1.0);

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double maxWidth = constraints.maxWidth;
        final double barLeft = maxWidth * lowFraction;
        final double barRight = maxWidth * highFraction;
        final double barWidth = (barRight - barLeft).clamp(8.0, maxWidth);

        return SizedBox(
          height: 6,
          child: Stack(
            children: <Widget>[
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Positioned(
                left: barLeft,
                width: barWidth,
                top: 0,
                bottom: 0,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    gradient: LinearGradient(
                      colors: <Color>[
                        AppColors.accent.withOpacity(0.5),
                        AppColors.accent.withOpacity(0.9),
                        const Color(0xFFFF8F00).withOpacity(0.7),
                      ],
                      stops: const <double>[0.0, 0.5, 1.0],
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: AppColors.accent.withOpacity(0.2),
                        blurRadius: 6,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHourlyBarChart(DailyForecast forecast) {
    if (forecast.hourlyData.isEmpty) {
      return SizedBox(
        height: 80,
        child: Center(
          child: Text(
            'No hourly data available',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.white24,
              fontSize: 12,
            ),
          ),
        ),
      );
    }

    double minTemp = double.infinity;
    double maxTemp = double.negativeInfinity;
    for (final HourlyData h in forecast.hourlyData) {
      if (h.temperature < minTemp) minTemp = h.temperature;
      if (h.temperature > maxTemp) maxTemp = h.temperature;
    }
    final double tempRange = maxTemp - minTemp;
    final double effectiveRange = tempRange > 0 ? tempRange : 1.0;

    return SizedBox(
      height: 120,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        itemCount: forecast.hourlyData.length,
        itemBuilder: (BuildContext context, int index) {
          final HourlyData hour = forecast.hourlyData[index];
          final double normalizedTemp =
              ((hour.temperature - minTemp) / effectiveRange).clamp(0.0, 1.0);
          final double barHeight = 8.0 + normalizedTemp * 44.0;

          final Color barColor = Color.lerp(
            AppColors.accent.withOpacity(0.4),
            AppColors.accent,
            normalizedTemp,
          )!;

          final String hourLabel = '${hour.time.hour.toString().padLeft(2, '0')}:00';

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              children: <Widget>[
                Text(
                  '${hour.temperature.round()}\u00B0',
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 11,
                    color: Colors.white.withOpacity(0.8),
                  ),
                ),
                const SizedBox(height: 4),
                if (hour.precipitation > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 2),
                    child: Text(
                      '${(hour.precipitation * 100).round()}%',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        fontSize: 8,
                        color: AppColors.accent.withOpacity(0.6),
                      ),
                    ),
                  ),
                Container(
                  width: 18,
                  height: barHeight,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(9),
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: <Color>[
                        barColor.withOpacity(0.3),
                        barColor,
                      ],
                    ),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: barColor.withOpacity(0.15),
                        blurRadius: 4,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                Icon(
                  _getWeatherIcon(hour.condition),
                  size: 12,
                  color: _getConditionColor(hour.condition).withOpacity(0.6),
                ),
                const SizedBox(height: 4),
                Text(
                  hourLabel,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    fontSize: 9,
                    color: Colors.white38,
                    letterSpacing: 0.2,
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildWindInfo(DailyForecast forecast) {
    return Row(
      children: <Widget>[
        Icon(
          Icons.air,
          size: 13,
          color: Colors.white.withOpacity(0.35),
        ),
        const SizedBox(width: 4),
        Text(
          '${forecast.windSpeed.round()} km/h ${forecast.windDirection}',
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            fontSize: 10,
            color: Colors.white30,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildWeeklySummary(BuildContext context, List<DailyForecast> forecasts) {
    if (forecasts.isEmpty) return const SizedBox.shrink();

    double avgHigh = 0;
    double avgLow = 0;
    double maxPrecip = 0;
    for (final DailyForecast f in forecasts) {
      avgHigh += f.highTemp;
      avgLow += f.lowTemp;
      if (f.precipitationChance > maxPrecip) {
        maxPrecip = f.precipitationChance;
      }
    }
    avgHigh /= forecasts.length;
    avgLow /= forecasts.length;

    return Transform.translate(
      offset: Offset(0, _summarySlide.value),
      child: Opacity(
        opacity: _summaryOpacity.value,
        child: GlassContainer(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          borderRadius: 20,
          fillColor: Colors.white.withOpacity(0.04),
          borderColor: Colors.white.withOpacity(0.08),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: <Widget>[
              _buildSummaryItem(
                context,
                label: 'Avg High',
                value: '${avgHigh.round()}\u00B0',
                icon: Icons.arrow_upward,
                color: const Color(0xFFFF8F00),
              ),
              Container(
                width: 1,
                height: 32,
                color: Colors.white.withOpacity(0.08),
              ),
              _buildSummaryItem(
                context,
                label: 'Avg Low',
                value: '${avgLow.round()}\u00B0',
                icon: Icons.arrow_downward,
                color: AppColors.accent,
              ),
              Container(
                width: 1,
                height: 32,
                color: Colors.white.withOpacity(0.08),
              ),
              _buildSummaryItem(
                context,
                label: 'Max Precip',
                value: '${(maxPrecip * 100).round()}%',
                icon: Icons.water_drop_outlined,
                color: const Color(0xFF81D4FA),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryItem(
    BuildContext context, {
    required String label,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 14, color: color.withOpacity(0.7)),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: Colors.white.withOpacity(0.9),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            fontSize: 9,
            color: Colors.white30,
            letterSpacing: 0.3,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<DailyForecast> forecasts = widget.weatherProvider.forecasts;
    final String cityName = widget.weatherProvider.selectedCity?.name ?? '--';
    final String country = widget.weatherProvider.selectedCity?.country ?? '';
    final double globalMin = _findGlobalMin(forecasts);
    final double globalRange = _findTempRange(forecasts);

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _entranceController,
          _ambientController,
        ]),
        builder: (BuildContext context, Widget? child) {
          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: CustomPaint(
                  painter: _ForecastBackgroundPainter(
                    ambientValue: _ambientAnimation.value,
                  ),
                ),
              ),
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: <Widget>[
                  SliverToBoxAdapter(
                    child: Transform.translate(
                      offset: Offset(0, _headerSlide.value),
                      child: Opacity(
                        opacity: _headerOpacity.value,
                        child: SafeArea(
                          bottom: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                            child: GlassContainer(
                              borderRadius: 22,
                              fillColor: Colors.white.withOpacity(0.05),
                              borderColor: Colors.white.withOpacity(0.1),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 12),
                              child: Row(
                                children: <Widget>[
                                  GestureDetector(
                                    onTap: () {
                                      HapticFeedback.lightImpact();
                                      Navigator.of(context).pop();
                                    },
                                    child: Container(
                                      width: 40,
                                      height: 40,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: Colors.white.withOpacity(0.06),
                                        border: Border.all(
                                          color: Colors.white.withOpacity(0.1),
                                          width: 1.0,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.arrow_back_ios_new,
                                        color: Colors.white70,
                                        size: 16,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          cityName,
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge
                                              ?.copyWith(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w500,
                                              ),
                                        ),
                                        const SizedBox(height: 2),
                                        Row(
                                          children: <Widget>[
                                            Text(
                                              '7-Day Forecast',
                                              style: Theme.of(context)
                                                  .textTheme
                                                  .bodyMedium
                                                  ?.copyWith(
                                                    color: Colors.white38,
                                                    fontSize: 12,
                                                  ),
                                            ),
                                            if (country.isNotEmpty) ...<Widget>[
                                              Text(
                                                '  \u2022  ',
                                                style: TextStyle(
                                                  color: Colors.white
                                                      .withOpacity(0.15),
                                                  fontSize: 10,
                                                ),
                                              ),
                                              Text(
                                                country,
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .bodyMedium
                                                    ?.copyWith(
                                                      color: Colors.white24,
                                                      fontSize: 12,
                                                    ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8, bottom: 8),
                      child: _buildWeeklySummary(context, forecasts),
                    ),
                  ),
                  if (forecasts.isEmpty)
                    SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 48,
                              color: Colors.white.withOpacity(0.15),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'No forecast data available',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(
                                    color: Colors.white30,
                                  ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (BuildContext context, int index) {
                          final DailyForecast forecast = forecasts[index];
                          final bool isExpanded =
                              _expandedIndices.contains(index);
                          final bool isToday = index == 0 &&
                              _getDayName(forecast.date) == 'Today';

                          final AnimationController? itemCtrl =
                              _itemControllers[index];
                          final Animation<double>? itemSlide =
                              _itemSlideAnimations[index];
                          final Animation<double>? itemOpacity =
                              _itemOpacityAnimations[index];

                          Widget card = _buildForecastItem(
                            context,
                            forecast: forecast,
                            index: index,
                            isExpanded: isExpanded,
                            isToday: isToday,
                            globalMin: globalMin,
                            globalRange: globalRange,
                          );

                          if (itemCtrl != null &&
                              itemSlide != null &&
                              itemOpacity != null) {
                            card = AnimatedBuilder(
                              animation: itemCtrl,
                              builder:
                                  (BuildContext context, Widget? child) {
                                return Transform.translate(
                                  offset: Offset(0, itemSlide.value),
                                  child: Opacity(
                                    opacity: itemOpacity.value,
                                    child: child,
                                  ),
                                );
                              },
                              child: card,
                            );
                          }

                          return card;
                        },
                        childCount: forecasts.length,
                      ),
                    ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 40),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildForecastItem(
    BuildContext context, {
    required DailyForecast forecast,
    required int index,
    required bool isExpanded,
    required bool isToday,
    required double globalMin,
    required double globalRange,
  }) {
    final Color conditionColor = _getConditionColor(forecast.condition);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
      child: GestureDetector(
        onTap: () => _toggleExpansion(index),
        child: GlassContainer(
          borderRadius: 18,
          fillColor: isToday
              ? Colors.white.withOpacity(0.07)
              : Colors.white.withOpacity(0.04),
          borderColor: isExpanded
              ? AppColors.accent.withOpacity(0.2)
              : isToday
                  ? Colors.white.withOpacity(0.12)
                  : Colors.white.withOpacity(0.07),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Row(
                          children: <Widget>[
                            Text(
                              _getDayName(forecast.date),
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyLarge
                                  ?.copyWith(
                                    fontSize: 15,
                                    fontWeight: isToday
                                        ? FontWeight.w500
                                        : FontWeight.w400,
                                    color: isToday
                                        ? Colors.white
                                        : Colors.white.withOpacity(0.85),
                                  ),
                            ),
                            if (isToday) ...<Widget>[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  color: AppColors.accent.withOpacity(0.15),
                                  border: Border.all(
                                    color: AppColors.accent.withOpacity(0.3),
                                    width: 0.5,
                                  ),
                                ),
                                child: Text(
                                  'NOW',
                                  style: Theme.of(context)
                                      .textTheme
                                      .labelMedium
                                      ?.copyWith(
                                        fontSize: 8,
                                        letterSpacing: 1.0,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.accent,
                                      ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _getShortDate(forecast.date),
                          style: Theme.of(context)
                              .textTheme
                              .labelMedium
                              ?.copyWith(
                                fontSize: 10,
                                color: Colors.white30,
                                letterSpacing: 0.3,
                              ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: conditionColor.withOpacity(0.08),
                      border: Border.all(
                        color: conditionColor.withOpacity(0.15),
                        width: 1.0,
                      ),
                    ),
                    child: Icon(
                      _getWeatherIcon(forecast.condition),
                      color: conditionColor.withOpacity(0.8),
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 14),
                  SizedBox(
                    width: 36,
                    child: Text(
                      '${forecast.lowTemp.round()}\u00B0',
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.45),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 2,
                    child: _buildTemperatureBar(
                        context, forecast, globalMin, globalRange),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    width: 36,
                    child: Text(
                      '${forecast.highTemp.round()}\u00B0',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    child: Icon(
                      Icons.keyboard_arrow_down,
                      color: isExpanded
                          ? AppColors.accent.withOpacity(0.6)
                          : Colors.white24,
                      size: 20,
                    ),
                  ),
                ],
              ),
              AnimatedCrossFade(
                firstChild: const SizedBox(width: double.infinity, height: 0),
                secondChild: _buildExpandedContent(context, forecast),
                crossFadeState: isExpanded
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                duration: const Duration(milliseconds: 300),
                sizeCurve: Curves.easeInOut,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedContent(
      BuildContext context, DailyForecast forecast) {
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            height: 1,
            color: Colors.white.withOpacity(0.06),
          ),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: _buildDetailChip(
                  context,
                  icon: Icons.water_drop_outlined,
                  label: 'Precip',
                  value: '${(forecast.precipitationChance * 100).round()}%',
                  color: AppColors.accent,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildDetailChip(
                  context,
                  icon: Icons.air,
                  label: 'Wind',
                  value:
                      '${forecast.windSpeed.round()} km/h ${forecast.windDirection}',
                  color: const Color(0xFF81D4FA),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildDetailChip(
                  context,
                  icon: _getWeatherIcon(forecast.condition),
                  label: 'Condition',
                  value: _getConditionLabel(forecast.condition),
                  color: _getConditionColor(forecast.condition),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            'Hourly Breakdown',
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: 10,
              color: Colors.white30,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          _buildHourlyBarChart(forecast),
        ],
      ),
    );
  }

  Widget _buildDetailChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        color: color.withOpacity(0.06),
        border: Border.all(
          color: color.withOpacity(0.1),
          width: 0.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 14, color: color.withOpacity(0.7)),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.white.withOpacity(0.8),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontSize: 9,
              color: Colors.white24,
              letterSpacing: 0.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _ForecastBackgroundPainter extends CustomPainter {
  final double ambientValue;

  _ForecastBackgroundPainter({required this.ambientValue});

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: const <Color>[
          Color(0xFF0A1628),
          Color(0xFF0D1B33),
          Color(0xFF101E3A),
          Color(0xFF0A1628),
        ],
        stops: const <double>[0.0, 0.3, 0.7, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final double glow1X = size.width * (0.2 + sin(ambientValue * pi) * 0.3);
    final double glow1Y = size.height * (0.15 + cos(ambientValue * pi * 0.7) * 0.1);
    final Paint glow1 = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          AppColors.accent.withOpacity(0.015 + sin(ambientValue * pi) * 0.008),
          AppColors.accent.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset(glow1X, glow1Y),
        width: size.width * 0.8,
        height: size.width * 0.8,
      ));
    canvas.drawCircle(Offset(glow1X, glow1Y), size.width * 0.4, glow1);

    final double glow2X = size.width * (0.8 - cos(ambientValue * pi * 0.5) * 0.2);
    final double glow2Y = size.height * (0.6 + sin(ambientValue * pi * 0.8) * 0.15);
    final Paint glow2 = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          AppColors.secondary.withOpacity(0.02 + cos(ambientValue * pi) * 0.01),
          AppColors.secondary.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset(glow2X, glow2Y),
        width: size.width * 0.7,
        height: size.width * 0.7,
      ));
    canvas.drawCircle(Offset(glow2X, glow2Y), size.width * 0.35, glow2);
  }

  @override
  bool shouldRepaint(covariant _ForecastBackgroundPainter oldDelegate) {
    return oldDelegate.ambientValue != ambientValue;
  }
}