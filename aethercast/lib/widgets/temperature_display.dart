import 'package:flutter/material.dart';
import 'package:aether_cast/theme/app_theme.dart';
import 'dart:math';

class TemperatureDisplay extends StatefulWidget {
  final double temperature;
  final bool useMetric;

  const TemperatureDisplay({
    Key? key,
    required this.temperature,
    this.useMetric = true,
  }) : super(key: key);

  @override
  State<TemperatureDisplay> createState() => _TemperatureDisplayState();
}

class _TemperatureDisplayState extends State<TemperatureDisplay>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _gradientAnimation;

  late AnimationController _entranceController;
  late Animation<double> _entranceOpacity;
  late Animation<double> _entranceSlide;
  late Animation<double> _entranceScale;

  late AnimationController _countController;
  late Animation<double> _countAnimation;

  double _previousTemperature = 0.0;

  @override
  void initState() {
    super.initState();

    _previousTemperature = widget.temperature;

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 0.98, end: 1.02).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _gradientAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _entranceOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _entranceSlide = Tween<double>(begin: 40.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.8, curve: Curves.easeOutCubic),
      ),
    );

    _entranceScale = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.1, 0.9, curve: Curves.elasticOut),
      ),
    );

    _countController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _countAnimation = Tween<double>(begin: 0.0, end: widget.temperature).animate(
      CurvedAnimation(
        parent: _countController,
        curve: const Interval(0.2, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    _entranceController.forward();
    _countController.forward();
  }

  @override
  void didUpdateWidget(covariant TemperatureDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.temperature != widget.temperature) {
      _previousTemperature = oldWidget.temperature;
      _countAnimation = Tween<double>(
        begin: _previousTemperature,
        end: widget.temperature,
      ).animate(
        CurvedAnimation(
          parent: _countController,
          curve: Curves.easeOutCubic,
        ),
      );
      _countController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _entranceController.dispose();
    _countController.dispose();
    super.dispose();
  }

  String _formatTemperature() {
    final double displayTemp = _countAnimation.value;
    final int temp = displayTemp.round();
    final String unit = widget.useMetric ? 'C' : 'F';
    return '$temp\u00B0$unit';
  }

  Color _temperatureGlowColor() {
    final double t = widget.temperature;
    if (t >= 35) {
      return const Color(0xFFFF6E40);
    } else if (t >= 25) {
      return const Color(0xFFFFAB40);
    } else if (t >= 15) {
      return AppColors.accent;
    } else if (t >= 5) {
      return const Color(0xFF80DEEA);
    } else {
      return const Color(0xFFE1F5FE);
    }
  }

  List<Color> _gradientColors() {
    final Color glow = _temperatureGlowColor();
    return <Color>[
      Colors.white,
      glow,
      Colors.white,
    ];
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _controller,
        _entranceController,
        _countController,
      ]),
      builder: (BuildContext context, Widget? child) {
        return Opacity(
          opacity: _entranceOpacity.value,
          child: Transform.translate(
            offset: Offset(0, _entranceSlide.value),
            child: Transform.scale(
              scale: _entranceScale.value * _scaleAnimation.value,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ShaderMask(
                    shaderCallback: (Rect bounds) {
                      return LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: _gradientColors(),
                        stops: <double>[
                          (_gradientAnimation.value - 0.3).clamp(0.0, 1.0),
                          _gradientAnimation.value,
                          (_gradientAnimation.value + 0.3).clamp(0.0, 1.0),
                        ],
                      ).createShader(bounds);
                    },
                    child: Text(
                      _formatTemperature(),
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        shadows: <Shadow>[
                          Shadow(
                            color: _temperatureGlowColor().withOpacity(
                              0.3 + _gradientAnimation.value * 0.2,
                            ),
                            blurRadius: 30 + _gradientAnimation.value * 20,
                          ),
                          Shadow(
                            color: _temperatureGlowColor().withOpacity(0.1),
                            blurRadius: 60,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  _buildFeelsLikeIndicator(context),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFeelsLikeIndicator(BuildContext context) {
    final double progress = _entranceController.value;
    final double barOpacity = (progress - 0.5).clamp(0.0, 1.0) * 2.0;

    return Opacity(
      opacity: barOpacity,
      child: Container(
        width: 60,
        height: 2,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(1),
          gradient: LinearGradient(
            colors: <Color>[
              _temperatureGlowColor().withOpacity(0.0),
              _temperatureGlowColor().withOpacity(0.6 + sin(_gradientAnimation.value * pi) * 0.4),
              _temperatureGlowColor().withOpacity(0.0),
            ],
          ),
        ),
      ),
    );
  }
}