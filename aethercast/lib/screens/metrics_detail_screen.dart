import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:aether_cast/models/weather_models.dart';
import 'package:aether_cast/providers/weather_provider.dart';
import 'package:aether_cast/widgets/arc_gauge.dart';
import 'package:aether_cast/widgets/sunrise_sunset_arc.dart';
import 'package:aether_cast/widgets/glass_container.dart';
import 'package:aether_cast/theme/app_theme.dart';
import 'dart:math';

class MetricsDetailScreen extends StatefulWidget {
  final WeatherProvider weatherProvider;

  const MetricsDetailScreen({
    Key? key,
    required this.weatherProvider,
  }) : super(key: key);

  @override
  State<MetricsDetailScreen> createState() => _MetricsDetailScreenState();
}

class _MetricsDetailScreenState extends State<MetricsDetailScreen>
    with TickerProviderStateMixin {
  late AnimationController _entranceController;
  late Animation<double> _headerOpacity;
  late Animation<double> _headerSlide;
  late Animation<double> _sunArcOpacity;
  late Animation<double> _sunArcSlide;

  late AnimationController _ambientController;
  late Animation<double> _ambientAnimation;

  final Map<int, AnimationController> _gaugeControllers =
      <int, AnimationController>{};
  final Map<int, Animation<double>> _gaugeOpacityAnimations =
      <int, Animation<double>>{};
  final Map<int, Animation<double>> _gaugeScaleAnimations =
      <int, Animation<double>>{};

  late AnimationController _windDirectionController;
  late Animation<double> _windDirectionAnimation;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _headerOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.3, curve: Curves.easeOut),
      ),
    );

    _headerSlide = Tween<double>(begin: -25.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOutCubic),
      ),
    );

    _sunArcOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.55, 0.85, curve: Curves.easeOut),
      ),
    );

    _sunArcSlide = Tween<double>(begin: 40.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.55, 0.9, curve: Curves.easeOutCubic),
      ),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 7000),
    );
    _ambientAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ambientController, curve: Curves.easeInOut),
    );
    _ambientController.repeat(reverse: true);

    _windDirectionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );
    _windDirectionAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _windDirectionController,
        curve: Curves.easeOutCubic,
      ),
    );

    _initGaugeAnimations();

    _entranceController.forward();

    Future<void>.delayed(const Duration(milliseconds: 600), () {
      if (mounted) {
        _windDirectionController.forward();
      }
    });
  }

  void _initGaugeAnimations() {
    for (int i = 0; i < 6; i++) {
      final AnimationController controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 800),
      );
      _gaugeControllers[i] = controller;

      _gaugeOpacityAnimations[i] = Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
        ),
      );

      _gaugeScaleAnimations[i] = Tween<double>(begin: 0.7, end: 1.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: Curves.easeOutBack,
        ),
      );

      final int delayMs = 150 + i * 100;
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
    _windDirectionController.dispose();
    for (final AnimationController controller in _gaugeControllers.values) {
      controller.dispose();
    }
    super.dispose();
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

  String _aqiLabel(int aqi) {
    if (aqi <= 50) return 'Good';
    if (aqi <= 100) return 'Moderate';
    if (aqi <= 150) return 'Unhealthy (Sensitive)';
    if (aqi <= 200) return 'Unhealthy';
    if (aqi <= 300) return 'Very Unhealthy';
    return 'Hazardous';
  }

  String _uvLabel(double uv) {
    if (uv <= 2) return 'Low';
    if (uv <= 5) return 'Moderate';
    if (uv <= 7) return 'High';
    if (uv <= 10) return 'Very High';
    return 'Extreme';
  }

  String _visibilityLabel(double km) {
    if (km >= 10) return 'Excellent';
    if (km >= 5) return 'Good';
    if (km >= 2) return 'Moderate';
    if (km >= 1) return 'Poor';
    return 'Very Poor';
  }

  String _pressureLabel(double hpa) {
    if (hpa >= 1020) return 'High';
    if (hpa >= 1000) return 'Normal';
    if (hpa >= 980) return 'Low';
    return 'Very Low';
  }

  String _humidityLabel(int h) {
    if (h >= 70) return 'High';
    if (h >= 40) return 'Comfortable';
    if (h >= 25) return 'Dry';
    return 'Very Dry';
  }

  String _windLabel(double speed) {
    if (speed >= 75) return 'Hurricane';
    if (speed >= 50) return 'Gale';
    if (speed >= 30) return 'Strong';
    if (speed >= 15) return 'Moderate';
    if (speed >= 5) return 'Light';
    return 'Calm';
  }

  @override
  Widget build(BuildContext context) {
    final AtmosphericMetrics? metrics = widget.weatherProvider.metrics;
    final String cityName = widget.weatherProvider.selectedCity?.name ?? '--';
    final String country = widget.weatherProvider.selectedCity?.country ?? '';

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
                  painter: _MetricsBackgroundPainter(
                    ambientValue: _ambientAnimation.value,
                  ),
                ),
              ),
              SafeArea(
                child: CustomScrollView(
                  physics: const BouncingScrollPhysics(),
                  slivers: <Widget>[
                    _buildHeader(context, cityName, country),
                    if (metrics == null)
                      _buildEmptyState(context)
                    else ...<Widget>[
                      _buildQuickSummary(context, metrics),
                      _buildGaugesGrid(context, metrics),
                      _buildWindCompass(context, metrics),
                      _buildSunriseSunsetSection(context, metrics),
                      const SliverToBoxAdapter(
                        child: SizedBox(height: 40),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context, String cityName, String country) {
    return SliverToBoxAdapter(
      child: Transform.translate(
        offset: Offset(0, _headerSlide.value),
        child: Opacity(
          opacity: _headerOpacity.value,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: GlassContainer(
              borderRadius: 22,
              fillColor: Colors.white.withOpacity(0.05),
              borderColor: Colors.white.withOpacity(0.1),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          'Atmospheric Metrics',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: <Widget>[
                            Text(
                              cityName,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.white38,
                                fontSize: 12,
                              ),
                            ),
                            if (country.isNotEmpty) ...<Widget>[
                              Text(
                                '  \u2022  ',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.15),
                                  fontSize: 10,
                                ),
                              ),
                              Text(
                                country,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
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
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return SliverFillRemaining(
      hasScrollBody: false,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              Icons.cloud_off_rounded,
              size: 48,
              color: Colors.white.withOpacity(0.15),
            ),
            const SizedBox(height: 16),
            Text(
              'No metrics data available',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white30,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickSummary(BuildContext context, AtmosphericMetrics metrics) {
    final double summaryDelay = 0.1;
    final double summaryProgress =
        ((_entranceController.value - summaryDelay) / (1.0 - summaryDelay))
            .clamp(0.0, 1.0);

    return SliverToBoxAdapter(
      child: Opacity(
        opacity: summaryProgress,
        child: Transform.translate(
          offset: Offset(0, 20 * (1.0 - summaryProgress)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: GlassContainer(
              borderRadius: 20,
              fillColor: Colors.white.withOpacity(0.04),
              borderColor: Colors.white.withOpacity(0.08),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: <Widget>[
                  _buildSummaryChip(
                    context,
                    icon: Icons.air,
                    label: 'Air Quality',
                    value: _aqiLabel(metrics.airQualityIndex),
                    color: _aqiColor(metrics.airQualityIndex),
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: Colors.white.withOpacity(0.08),
                  ),
                  _buildSummaryChip(
                    context,
                    icon: Icons.wb_sunny_outlined,
                    label: 'UV Level',
                    value: _uvLabel(metrics.uvIndex),
                    color: _uvColor(metrics.uvIndex),
                  ),
                  Container(
                    width: 1,
                    height: 32,
                    color: Colors.white.withOpacity(0.08),
                  ),
                  _buildSummaryChip(
                    context,
                    icon: Icons.water_drop_outlined,
                    label: 'Humidity',
                    value: _humidityLabel(metrics.humidity),
                    color: AppColors.accent,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryChip(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String value,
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
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: color.withOpacity(0.9),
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

  Widget _buildGaugesGrid(BuildContext context, AtmosphericMetrics metrics) {
    return SliverToBoxAdapter(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double cardWidth = (constraints.maxWidth - 48) / 2;

          final List<_GaugeData> gauges = <_GaugeData>[
            _GaugeData(
              label: 'AQI',
              valueText: '${metrics.airQualityIndex}',
              sublabel: _aqiLabel(metrics.airQualityIndex),
              value: metrics.airQualityIndex.toDouble(),
              minValue: 0,
              maxValue: 500,
              color: _aqiColor(metrics.airQualityIndex),
              icon: Icons.air,
            ),
            _GaugeData(
              label: 'Humidity',
              valueText: '${metrics.humidity}%',
              sublabel: _humidityLabel(metrics.humidity),
              value: metrics.humidity.toDouble(),
              minValue: 0,
              maxValue: 100,
              color: AppColors.accent,
              icon: Icons.water_drop_outlined,
            ),
            _GaugeData(
              label: 'Wind Speed',
              valueText: '${metrics.windSpeed.toStringAsFixed(1)} km/h',
              sublabel: _windLabel(metrics.windSpeed),
              value: metrics.windSpeed,
              minValue: 0,
              maxValue: 150,
              color: const Color(0xFF81D4FA),
              icon: Icons.air,
            ),
            _GaugeData(
              label: 'UV Index',
              valueText: metrics.uvIndex.toStringAsFixed(1),
              sublabel: _uvLabel(metrics.uvIndex),
              value: metrics.uvIndex,
              minValue: 0,
              maxValue: 11,
              color: _uvColor(metrics.uvIndex),
              icon: Icons.wb_sunny_outlined,
            ),
            _GaugeData(
              label: 'Visibility',
              valueText: '${metrics.visibilityKm.toStringAsFixed(1)} km',
              sublabel: _visibilityLabel(metrics.visibilityKm),
              value: metrics.visibilityKm,
              minValue: 0,
              maxValue: 50,
              color: Colors.white70,
              icon: Icons.visibility_outlined,
            ),
            _GaugeData(
              label: 'Pressure',
              valueText: '${metrics.pressureHpa.toStringAsFixed(0)} hPa',
              sublabel: _pressureLabel(metrics.pressureHpa),
              value: metrics.pressureHpa,
              minValue: 950,
              maxValue: 1050,
              color: const Color(0xFFCE93D8),
              icon: Icons.compress,
            ),
          ];

          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Wrap(
              spacing: 12,
              runSpacing: 12,
              alignment: WrapAlignment.center,
              children: List<Widget>.generate(gauges.length, (int index) {
                final _GaugeData gauge = gauges[index];
                final AnimationController? ctrl = _gaugeControllers[index];
                final Animation<double>? opacityAnim =
                    _gaugeOpacityAnimations[index];
                final Animation<double>? scaleAnim =
                    _gaugeScaleAnimations[index];

                Widget card = _buildEnhancedGaugeCard(
                  context,
                  gauge: gauge,
                  cardWidth: cardWidth,
                );

                if (ctrl != null && opacityAnim != null && scaleAnim != null) {
                  card = AnimatedBuilder(
                    animation: ctrl,
                    builder: (BuildContext context, Widget? child) {
                      return Opacity(
                        opacity: opacityAnim.value,
                        child: Transform.scale(
                          scale: scaleAnim.value,
                          child: child,
                        ),
                      );
                    },
                    child: card,
                  );
                }

                return card;
              }),
            ),
          );
        },
      ),
    );
  }

  Widget _buildEnhancedGaugeCard(
    BuildContext context, {
    required _GaugeData gauge,
    required double cardWidth,
  }) {
    return GlassContainer(
      width: cardWidth,
      borderRadius: 20,
      fillColor: Colors.white.withOpacity(0.04),
      borderColor: Colors.white.withOpacity(0.08),
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(
                gauge.icon,
                size: 12,
                color: gauge.color.withOpacity(0.6),
              ),
              const SizedBox(width: 6),
              Text(
                gauge.label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  fontSize: 11,
                  color: Colors.white.withOpacity(0.5),
                  letterSpacing: 0.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          ArcGauge(
            label: '',
            valueText: gauge.valueText,
            value: gauge.value,
            minValue: gauge.minValue,
            maxValue: gauge.maxValue,
            color: gauge.color,
            glowColor: gauge.color.withOpacity(0.4),
          ),
          const SizedBox(height: 2),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              color: gauge.color.withOpacity(0.08),
              border: Border.all(
                color: gauge.color.withOpacity(0.12),
                width: 0.5,
              ),
            ),
            child: Text(
              gauge.sublabel,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                fontSize: 9,
                color: gauge.color.withOpacity(0.8),
                letterSpacing: 0.3,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWindCompass(BuildContext context, AtmosphericMetrics metrics) {
    final double compassDelay = 0.4;
    final double compassProgress =
        ((_entranceController.value - compassDelay) / (1.0 - compassDelay))
            .clamp(0.0, 1.0);

    return SliverToBoxAdapter(
      child: Opacity(
        opacity: compassProgress,
        child: Transform.translate(
          offset: Offset(0, 30 * (1.0 - compassProgress)),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: GlassContainer(
              borderRadius: 20,
              fillColor: Colors.white.withOpacity(0.04),
              borderColor: Colors.white.withOpacity(0.08),
              padding: const EdgeInsets.all(20),
              child: Column(
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Icon(
                        Icons.explore_outlined,
                        size: 14,
                        color: AppColors.accent.withOpacity(0.6),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Wind Direction',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.5),
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  AnimatedBuilder(
                    animation: _windDirectionController,
                    builder: (BuildContext context, Widget? child) {
                      return SizedBox(
                        width: 160,
                        height: 160,
                        child: CustomPaint(
                          painter: _WindCompassPainter(
                            windDegree: metrics.windDegree,
                            windSpeed: metrics.windSpeed,
                            animationProgress: _windDirectionAnimation.value,
                            ambientValue: _ambientAnimation.value,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Text(
                        '${metrics.windSpeed.toStringAsFixed(1)} km/h',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                          color: Colors.white.withOpacity(0.85),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: const Color(0xFF81D4FA).withOpacity(0.1),
                          border: Border.all(
                            color: const Color(0xFF81D4FA).withOpacity(0.2),
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          metrics.windDirection.isNotEmpty
                              ? metrics.windDirection
                              : _degreeToDirection(metrics.windDegree),
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            fontSize: 11,
                            color: const Color(0xFF81D4FA).withOpacity(0.8),
                            fontWeight: FontWeight.w500,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _degreeToDirection(double degree) {
    final List<String> directions = <String>[
      'N', 'NNE', 'NE', 'ENE', 'E', 'ESE', 'SE', 'SSE',
      'S', 'SSW', 'SW', 'WSW', 'W', 'WNW', 'NW', 'NNW'
    ];
    final int index = ((degree + 11.25) / 22.5).floor() % 16;
    return directions[index];
  }

  Widget _buildSunriseSunsetSection(
      BuildContext context, AtmosphericMetrics metrics) {
    return SliverToBoxAdapter(
      child: Transform.translate(
        offset: Offset(0, _sunArcSlide.value),
        child: Opacity(
          opacity: _sunArcOpacity.value,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 12),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.wb_twilight,
                        size: 14,
                        color: const Color(0xFFFF8F00).withOpacity(0.6),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Daylight Cycle',
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(
                          fontSize: 12,
                          color: Colors.white.withOpacity(0.5),
                          letterSpacing: 0.8,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                GlassContainer(
                  borderRadius: 20,
                  fillColor: Colors.white.withOpacity(0.04),
                  borderColor: Colors.white.withOpacity(0.08),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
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
}

class _GaugeData {
  final String label;
  final String valueText;
  final String sublabel;
  final double value;
  final double minValue;
  final double maxValue;
  final Color color;
  final IconData icon;

  _GaugeData({
    required this.label,
    required this.valueText,
    required this.sublabel,
    required this.value,
    required this.minValue,
    required this.maxValue,
    required this.color,
    required this.icon,
  });
}

class _WindCompassPainter extends CustomPainter {
  final double windDegree;
  final double windSpeed;
  final double animationProgress;
  final double ambientValue;

  _WindCompassPainter({
    required this.windDegree,
    required this.windSpeed,
    required this.animationProgress,
    required this.ambientValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, size.height / 2);
    final double outerRadius = size.width / 2 - 4;
    final double innerRadius = outerRadius * 0.7;

    _paintCompassRings(canvas, center, outerRadius);
    _paintCardinalMarks(canvas, center, outerRadius, innerRadius);
    _paintDirectionArrow(canvas, center, innerRadius);
    _paintCenterDot(canvas, center);
  }

  void _paintCompassRings(Canvas canvas, Offset center, double radius) {
    final Paint outerRing = Paint()
      ..color = Colors.white.withOpacity(0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawCircle(center, radius, outerRing);

    final Paint innerRing = Paint()
      ..color = Colors.white.withOpacity(0.04)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.5;
    canvas.drawCircle(center, radius * 0.7, innerRing);
    canvas.drawCircle(center, radius * 0.4, innerRing);

    final int tickCount = 36;
    for (int i = 0; i < tickCount; i++) {
      final double angle = (i / tickCount) * pi * 2 - pi / 2;
      final bool isMajor = i % 9 == 0;
      final bool isMinor = i % 3 == 0;

      final double startDist = isMajor
          ? radius * 0.85
          : isMinor
              ? radius * 0.9
              : radius * 0.93;
      final double endDist = radius;

      final double opacity = isMajor ? 0.2 : isMinor ? 0.1 : 0.05;

      final Paint tickPaint = Paint()
        ..color = Colors.white.withOpacity(opacity)
        ..strokeWidth = isMajor ? 1.5 : 0.8
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        Offset(
          center.dx + cos(angle) * startDist,
          center.dy + sin(angle) * startDist,
        ),
        Offset(
          center.dx + cos(angle) * endDist,
          center.dy + sin(angle) * endDist,
        ),
        tickPaint,
      );
    }
  }

  void _paintCardinalMarks(
      Canvas canvas, Offset center, double outerRadius, double innerRadius) {
    final List<String> cardinals = <String>['N', 'E', 'S', 'W'];
    final List<double> angles = <double>[-pi / 2, 0, pi / 2, pi];
    final List<Color> colors = <Color>[
      const Color(0xFFFF5252),
      Colors.white54,
      Colors.white54,
      Colors.white54,
    ];

    final double labelRadius = outerRadius * 0.72;

    for (int i = 0; i < cardinals.length; i++) {
      final double angle = angles[i];
      final double lx = center.dx + cos(angle) * labelRadius;
      final double ly = center.dy + sin(angle) * labelRadius;

      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: cardinals[i],
          style: TextStyle(
            color: colors[i],
            fontSize: 12,
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(
        canvas,
        Offset(lx - tp.width / 2, ly - tp.height / 2),
      );
    }
  }

  void _paintDirectionArrow(
      Canvas canvas, Offset center, double innerRadius) {
    final double animatedDegree = windDegree * animationProgress;
    final double angle = (animatedDegree * pi / 180) - pi / 2;
    final double arrowLength = innerRadius * 0.55;

    final double tipX = center.dx + cos(angle) * arrowLength;
    final double tipY = center.dy + sin(angle) * arrowLength;

    final double tailX = center.dx - cos(angle) * arrowLength * 0.3;
    final double tailY = center.dy - sin(angle) * arrowLength * 0.3;

    final double perpAngle = angle + pi / 2;
    final double wingSpread = 6.0;

    final Path arrowPath = Path()
      ..moveTo(tipX, tipY)
      ..lineTo(
        center.dx + cos(angle) * arrowLength * 0.4 +
            cos(perpAngle) * wingSpread,
        center.dy + sin(angle) * arrowLength * 0.4 +
            sin(perpAngle) * wingSpread,
      )
      ..lineTo(tailX, tailY)
      ..lineTo(
        center.dx + cos(angle) * arrowLength * 0.4 -
            cos(perpAngle) * wingSpread,
        center.dy + sin(angle) * arrowLength * 0.4 -
            sin(perpAngle) * wingSpread,
      )
      ..close();

    final Paint glowPaint = Paint()
      ..color = const Color(0xFF81D4FA).withOpacity(0.15 + ambientValue * 0.08)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawPath(arrowPath, glowPaint);

    final Paint arrowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          const Color(0xFF81D4FA).withOpacity(0.9),
          const Color(0xFF4FC3F7).withOpacity(0.6),
        ],
      ).createShader(Rect.fromCenter(
        center: center,
        width: arrowLength * 2,
        height: arrowLength * 2,
      ))
      ..style = PaintingStyle.fill;
    canvas.drawPath(arrowPath, arrowPaint);

    final Paint tipGlow = Paint()
      ..color = const Color(0xFF81D4FA).withOpacity(0.5 + ambientValue * 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(Offset(tipX, tipY), 3, tipGlow);

    final Paint tipDot = Paint()
      ..color = Colors.white.withOpacity(0.8);
    canvas.drawCircle(Offset(tipX, tipY), 2, tipDot);
  }

  void _paintCenterDot(Canvas canvas, Offset center) {
    final Paint centerGlow = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(center, 6, centerGlow);

    final Paint centerRing = Paint()
      ..color = Colors.white.withOpacity(0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(center, 4, centerRing);

    final Paint centerDot = Paint()
      ..color = Colors.white.withOpacity(0.3);
    canvas.drawCircle(center, 2, centerDot);
  }

  @override
  bool shouldRepaint(covariant _WindCompassPainter oldDelegate) {
    return oldDelegate.windDegree != windDegree ||
        oldDelegate.animationProgress != animationProgress ||
        oldDelegate.ambientValue != ambientValue;
  }
}

class _MetricsBackgroundPainter extends CustomPainter {
  final double ambientValue;

  _MetricsBackgroundPainter({required this.ambientValue});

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

    final double glow1X = size.width * (0.7 + sin(ambientValue * pi) * 0.2);
    final double glow1Y = size.height * (0.2 + cos(ambientValue * pi * 0.6) * 0.1);
    final Paint glow1 = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          const Color(0xFFCE93D8).withOpacity(0.012 + sin(ambientValue * pi) * 0.006),
          const Color(0xFFCE93D8).withOpacity(0.0),
        ],
        stops: const <double>[0.0, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset(glow1X, glow1Y),
        width: size.width * 0.8,
        height: size.width * 0.8,
      ));
    canvas.drawCircle(Offset(glow1X, glow1Y), size.width * 0.4, glow1);

    final double glow2X = size.width * (0.3 - cos(ambientValue * pi * 0.4) * 0.15);
    final double glow2Y = size.height * (0.55 + sin(ambientValue * pi * 0.7) * 0.1);
    final Paint glow2 = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          AppColors.accent.withOpacity(0.015 + cos(ambientValue * pi) * 0.008),
          AppColors.accent.withOpacity(0.0),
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
  bool shouldRepaint(covariant _MetricsBackgroundPainter oldDelegate) {
    return oldDelegate.ambientValue != ambientValue;
  }
}