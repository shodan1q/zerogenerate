import 'package:flutter/material.dart';
import 'package:aether_cast/models/weather_models.dart';
import 'package:aether_cast/widgets/glass_container.dart';
import 'package:aether_cast/theme/app_theme.dart';
import 'dart:math';

class ForecastCard extends StatefulWidget {
  final DailyForecast forecast;
  final int index;
  final bool useMetric;

  const ForecastCard({
    Key? key,
    required this.forecast,
    required this.index,
    this.useMetric = true,
  }) : super(key: key);

  @override
  State<ForecastCard> createState() => _ForecastCardState();
}

class _ForecastCardState extends State<ForecastCard>
    with TickerProviderStateMixin {
  late AnimationController _entryController;
  late Animation<double> _slideAnimation;
  late Animation<double> _opacityAnimation;
  late Animation<double> _scaleAnimation;

  late AnimationController _breatheController;
  late Animation<double> _breatheAnimation;

  late AnimationController _tapController;
  late Animation<double> _tapScaleAnimation;

  bool _isPressed = false;

  @override
  void initState() {
    super.initState();

    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );

    _slideAnimation = Tween<double>(begin: 60.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.0, 0.8, curve: Curves.elasticOut),
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeIn),
      ),
    );

    _scaleAnimation = Tween<double>(begin: 0.7, end: 1.0).animate(
      CurvedAnimation(
        parent: _entryController,
        curve: const Interval(0.1, 0.7, curve: Curves.easeOutBack),
      ),
    );

    _breatheController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 3000 + (widget.index * 200)),
    );

    _breatheAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _breatheController, curve: Curves.easeInOut),
    );

    _tapController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 150),
    );

    _tapScaleAnimation = Tween<double>(begin: 1.0, end: 0.92).animate(
      CurvedAnimation(parent: _tapController, curve: Curves.easeInOut),
    );

    Future<void>.delayed(Duration(milliseconds: widget.index * 120), () {
      if (mounted) {
        _entryController.forward().then((_) {
          if (mounted) {
            _breatheController.repeat(reverse: true);
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _entryController.dispose();
    _breatheController.dispose();
    _tapController.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    setState(() {
      _isPressed = true;
    });
    _tapController.forward();
  }

  void _onTapUp(TapUpDetails details) {
    setState(() {
      _isPressed = false;
    });
    _tapController.reverse();
  }

  void _onTapCancel() {
    setState(() {
      _isPressed = false;
    });
    _tapController.reverse();
  }

  String _getDayLabel() {
    final DateTime now = DateTime.now();
    final DateTime forecastDate = widget.forecast.date;
    if (forecastDate.year == now.year &&
        forecastDate.month == now.month &&
        forecastDate.day == now.day) {
      return 'Now';
    }
    final List<String> days = <String>['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[forecastDate.weekday - 1];
  }

  bool _isToday() {
    final DateTime now = DateTime.now();
    final DateTime forecastDate = widget.forecast.date;
    return forecastDate.year == now.year &&
        forecastDate.month == now.month &&
        forecastDate.day == now.day;
  }

  IconData _getWeatherIcon() {
    switch (widget.forecast.condition) {
      case WeatherCondition.sunny:
        return Icons.wb_sunny;
      case WeatherCondition.cloudy:
        return Icons.cloud;
      case WeatherCondition.partlyCloudy:
        return Icons.cloud_queue;
      case WeatherCondition.rainy:
        return Icons.water_drop;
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
      case WeatherCondition.windy:
        return Icons.air;
      default:
        return Icons.wb_cloudy;
    }
  }

  Color _getWeatherIconColor() {
    switch (widget.forecast.condition) {
      case WeatherCondition.sunny:
        return const Color(0xFFFFD54F);
      case WeatherCondition.cloudy:
      case WeatherCondition.partlyCloudy:
        return const Color(0xFFB0BEC5);
      case WeatherCondition.rainy:
      case WeatherCondition.heavyRain:
        return AppColors.accent;
      case WeatherCondition.snow:
      case WeatherCondition.heavySnow:
        return const Color(0xFFE1F5FE);
      case WeatherCondition.thunderstorm:
        return const Color(0xFFFFD54F);
      case WeatherCondition.fog:
      case WeatherCondition.haze:
        return const Color(0xFFCFD8DC);
      case WeatherCondition.windy:
        return const Color(0xFF81D4FA);
      default:
        return AppColors.accent;
    }
  }

  Color _temperatureColor(double temp) {
    if (temp >= 35) return const Color(0xFFFF6E40);
    if (temp >= 28) return const Color(0xFFFFAB40);
    if (temp >= 20) return const Color(0xFFFFD54F);
    if (temp >= 10) return AppColors.accent;
    if (temp >= 0) return const Color(0xFF80DEEA);
    return const Color(0xFFE1F5FE);
  }

  @override
  Widget build(BuildContext context) {
    final bool isToday = _isToday();
    final Color iconColor = _getWeatherIconColor();
    final double precipChance = widget.forecast.precipitationChance;

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _entryController,
        _breatheController,
        _tapController,
      ]),
      builder: (BuildContext context, Widget? child) {
        final double breatheValue = _breatheAnimation.value;
        final double glowOpacity = isToday
            ? 0.15 + breatheValue * 0.1
            : 0.0;
        final double iconScale = 1.0 + sin(breatheValue * pi) * 0.08;

        return Transform.translate(
          offset: Offset(0, _slideAnimation.value),
          child: Opacity(
            opacity: _opacityAnimation.value,
            child: Transform.scale(
              scale: _scaleAnimation.value * _tapScaleAnimation.value,
              child: GestureDetector(
                onTapDown: _onTapDown,
                onTapUp: _onTapUp,
                onTapCancel: _onTapCancel,
                child: Container(
                  width: 72,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: isToday
                        ? <BoxShadow>[
                            BoxShadow(
                              color: AppColors.accent.withOpacity(glowOpacity),
                              blurRadius: 16,
                              spreadRadius: 2,
                            ),
                          ]
                        : null,
                  ),
                  child: GlassContainer(
                    borderRadius: 20,
                    fillColor: isToday
                        ? AppColors.accent.withOpacity(0.15 + breatheValue * 0.05)
                        : const Color(0x22FFFFFF),
                    borderColor: isToday
                        ? AppColors.accent.withOpacity(0.5 + breatheValue * 0.2)
                        : const Color(0x33FFFFFF),
                    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Text(
                          _getDayLabel(),
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: isToday ? Colors.white : Colors.white70,
                            fontWeight: isToday ? FontWeight.w600 : FontWeight.w500,
                            fontSize: isToday ? 13 : 12,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Transform.scale(
                          scale: iconScale,
                          child: Icon(
                            _getWeatherIcon(),
                            size: 22,
                            color: iconColor,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${widget.forecast.highTemp.round()}\u00B0',
                          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                            color: _temperatureColor(widget.forecast.highTemp),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        _buildTemperatureBar(context),
                        const SizedBox(height: 4),
                        Text(
                          '${widget.forecast.lowTemp.round()}\u00B0',
                          style: Theme.of(context).textTheme.labelMedium?.copyWith(
                            color: Colors.white38,
                            fontSize: 11,
                          ),
                        ),
                        if (precipChance > 0.05) ...<Widget>[
                          const SizedBox(height: 6),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: <Widget>[
                              Icon(
                                Icons.water_drop,
                                size: 10,
                                color: AppColors.accent.withOpacity(0.7),
                              ),
                              const SizedBox(width: 2),
                              Text(
                                '${(precipChance * 100).round()}%',
                                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                                  color: AppColors.accent.withOpacity(0.8),
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTemperatureBar(BuildContext context) {
    final double highTemp = widget.forecast.highTemp;
    final double lowTemp = widget.forecast.lowTemp;
    final double range = (highTemp - lowTemp).abs();
    final double normalizedRange = (range / 30.0).clamp(0.2, 1.0);

    final Color highColor = _temperatureColor(highTemp);
    final Color lowColor = _temperatureColor(lowTemp);

    return Container(
      width: 28,
      height: 3,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(1.5),
        gradient: LinearGradient(
          colors: <Color>[
            lowColor.withOpacity(0.5),
            highColor.withOpacity(0.8),
          ],
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: highColor.withOpacity(0.3 * normalizedRange),
            blurRadius: 4,
          ),
        ],
      ),
    );
  }
}