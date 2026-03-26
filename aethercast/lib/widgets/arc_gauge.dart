import 'package:flutter/material.dart';
import 'package:aether_cast/theme/app_theme.dart';
import 'dart:math';

class ArcGauge extends StatefulWidget {
  final String label;
  final String valueText;
  final double value;
  final double minValue;
  final double maxValue;
  final Color color;
  final Color? glowColor;

  const ArcGauge({
    Key? key,
    required this.label,
    required this.valueText,
    required this.value,
    this.minValue = 0.0,
    this.maxValue = 100.0,
    this.color = AppColors.accent,
    this.glowColor,
  }) : super(key: key);

  @override
  State<ArcGauge> createState() => _ArcGaugeState();
}

class _ArcGaugeState extends State<ArcGauge>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fillAnimation;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  late AnimationController _entranceController;
  late Animation<double> _entranceOpacity;
  late Animation<double> _entranceScale;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );
    _fillAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    );
    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _entranceOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );
    _entranceScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.1, 0.8, curve: Curves.easeOutBack),
      ),
    );

    _entranceController.forward();
    Future<void>.delayed(const Duration(milliseconds: 200), () {
      if (mounted) {
        _controller.forward();
        _pulseController.repeat(reverse: true);
      }
    });
  }

  @override
  void didUpdateWidget(covariant ArcGauge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _fillAnimation,
        _pulseAnimation,
        _entranceController,
      ]),
      builder: (BuildContext context, Widget? child) {
        final double normalizedValue =
            ((widget.value - widget.minValue) / (widget.maxValue - widget.minValue))
                .clamp(0.0, 1.0);

        final double animatedProgress = normalizedValue * _fillAnimation.value;
        final double pulseGlow = 0.3 + _pulseAnimation.value * 0.4;
        final Color effectiveGlowColor =
            widget.glowColor ?? widget.color.withOpacity(pulseGlow);

        return Opacity(
          opacity: _entranceOpacity.value,
          child: Transform.scale(
            scale: _entranceScale.value,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                SizedBox(
                  width: 100,
                  height: 80,
                  child: CustomPaint(
                    painter: _ArcGaugePainter(
                      progress: animatedProgress,
                      color: widget.color,
                      glowColor: effectiveGlowColor,
                      pulseValue: _pulseAnimation.value,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.valueText,
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                    color: Colors.white,
                    shadows: <Shadow>[
                      Shadow(
                        color: widget.color.withOpacity(
                          0.4 + _pulseAnimation.value * 0.3,
                        ),
                        blurRadius: 8,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.label,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Colors.white54,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ArcGaugePainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color glowColor;
  final double pulseValue;

  static const double _startAngle = 150.0 * (pi / 180.0);
  static const double _sweepAngle = 240.0 * (pi / 180.0);

  _ArcGaugePainter({
    required this.progress,
    required this.color,
    required this.glowColor,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double centerX = size.width / 2;
    final double centerY = size.height * 0.65;
    final double radius = size.width * 0.38;

    final Rect arcRect = Rect.fromCenter(
      center: Offset(centerX, centerY),
      width: radius * 2,
      height: radius * 2,
    );

    _paintTickMarks(canvas, centerX, centerY, radius);
    _paintBackgroundArc(canvas, arcRect);

    if (progress > 0.001) {
      _paintGlowArc(canvas, arcRect);
      _paintFillArc(canvas, arcRect);
      _paintEndDot(canvas, centerX, centerY, radius);
    }

    _paintCenterGlow(canvas, centerX, centerY);
  }

  void _paintTickMarks(Canvas canvas, double cx, double cy, double radius) {
    final Paint tickPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0
      ..strokeCap = StrokeCap.round;

    final int tickCount = 24;
    for (int i = 0; i <= tickCount; i++) {
      final double fraction = i / tickCount;
      final double angle = _startAngle + _sweepAngle * fraction;
      final double innerRadius = radius - (i % 4 == 0 ? 8 : 4);
      final double outerRadius = radius - 2;

      final double tickProgress = progress > 0 ? (fraction <= progress ? 1.0 : 0.0) : 0.0;

      if (tickProgress > 0) {
        tickPaint.color = color.withOpacity(0.4);
      } else {
        tickPaint.color = Colors.white.withOpacity(0.06);
      }

      final double x1 = cx + innerRadius * cos(angle);
      final double y1 = cy + innerRadius * sin(angle);
      final double x2 = cx + outerRadius * cos(angle);
      final double y2 = cy + outerRadius * sin(angle);

      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), tickPaint);
    }
  }

  void _paintBackgroundArc(Canvas canvas, Rect arcRect) {
    final Paint bgPaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arcRect, _startAngle, _sweepAngle, false, bgPaint);
  }

  void _paintGlowArc(Canvas canvas, Rect arcRect) {
    final double glowIntensity = 6 + pulseValue * 6;

    final Paint outerGlowPaint = Paint()
      ..color = glowColor.withOpacity(0.15 + pulseValue * 0.1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowIntensity);
    canvas.drawArc(arcRect, _startAngle, _sweepAngle * progress, false, outerGlowPaint);

    final Paint glowPaint = Paint()
      ..color = glowColor.withOpacity(0.3 + pulseValue * 0.15)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0
      ..strokeCap = StrokeCap.round
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, glowIntensity * 0.6);
    canvas.drawArc(arcRect, _startAngle, _sweepAngle * progress, false, glowPaint);
  }

  void _paintFillArc(Canvas canvas, Rect arcRect) {
    final Paint gradientPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: _startAngle,
        endAngle: _startAngle + _sweepAngle * progress,
        colors: <Color>[
          color.withOpacity(0.5),
          color.withOpacity(0.8),
          color,
        ],
        stops: const <double>[0.0, 0.6, 1.0],
      ).createShader(arcRect);
    canvas.drawArc(arcRect, _startAngle, _sweepAngle * progress, false, gradientPaint);
  }

  void _paintEndDot(Canvas canvas, double cx, double cy, double radius) {
    final double endAngle = _startAngle + _sweepAngle * progress;
    final double dotX = cx + radius * cos(endAngle);
    final double dotY = cy + radius * sin(endAngle);

    final double dotGlowRadius = 6 + pulseValue * 3;
    final Paint dotGlow = Paint()
      ..color = color.withOpacity(0.3 + pulseValue * 0.2)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, dotGlowRadius);
    canvas.drawCircle(Offset(dotX, dotY), 5, dotGlow);

    final Paint dotPaint = Paint()..color = color;
    canvas.drawCircle(Offset(dotX, dotY), 3.5, dotPaint);

    final Paint dotCenter = Paint()..color = Colors.white.withOpacity(0.8);
    canvas.drawCircle(Offset(dotX, dotY), 1.5, dotCenter);
  }

  void _paintCenterGlow(Canvas canvas, double cx, double cy) {
    if (progress < 0.001) return;

    final double glowOpacity = 0.03 + pulseValue * 0.03;
    final Paint centerGlow = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          color.withOpacity(glowOpacity * progress),
          color.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset(cx, cy),
        width: 80,
        height: 80,
      ));
    canvas.drawCircle(Offset(cx, cy), 40, centerGlow);
  }

  @override
  bool shouldRepaint(covariant _ArcGaugePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.color != color ||
        oldDelegate.pulseValue != pulseValue;
  }
}