import 'package:flutter/material.dart';
import 'package:aether_cast/theme/app_theme.dart';
import 'dart:math';

class SunriseSunsetArc extends StatefulWidget {
  final DateTime sunriseTime;
  final DateTime sunsetTime;
  final DateTime currentTime;

  const SunriseSunsetArc({
    Key? key,
    required this.sunriseTime,
    required this.sunsetTime,
    required this.currentTime,
  }) : super(key: key);

  @override
  State<SunriseSunsetArc> createState() => _SunriseSunsetArcState();
}

class _SunriseSunsetArcState extends State<SunriseSunsetArc>
    with TickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _sunPositionAnimation;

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
      duration: const Duration(milliseconds: 1800),
    );
    _sunPositionAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    );
    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    );
    _entranceOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.5, curve: Curves.easeOut),
      ),
    );
    _entranceScale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.1, 0.8, curve: Curves.easeOutBack),
      ),
    );

    _entranceController.forward();
    Future<void>.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        _controller.forward();
        _pulseController.repeat(reverse: true);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _pulseController.dispose();
    _entranceController.dispose();
    super.dispose();
  }

  double _computeSunProgress() {
    final int totalMinutes =
        widget.sunsetTime.difference(widget.sunriseTime).inMinutes;
    if (totalMinutes <= 0) return 0.0;
    final int elapsed =
        widget.currentTime.difference(widget.sunriseTime).inMinutes;
    return (elapsed / totalMinutes).clamp(0.0, 1.0);
  }

  bool _isDaytime() {
    return widget.currentTime.isAfter(widget.sunriseTime) &&
        widget.currentTime.isBefore(widget.sunsetTime);
  }

  bool _isGoldenHour() {
    final int totalMinutes =
        widget.sunsetTime.difference(widget.sunriseTime).inMinutes;
    if (totalMinutes <= 0) return false;
    final double progress = _computeSunProgress();
    return progress < 0.15 || progress > 0.85;
  }

  String _formatTime(DateTime time) {
    final String h = time.hour.toString().padLeft(2, '0');
    final String m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  String _computeDaylightRemaining() {
    if (!_isDaytime()) {
      final Duration untilSunrise =
          widget.sunriseTime.difference(widget.currentTime);
      if (untilSunrise.isNegative) {
        return '';
      }
      final int hours = untilSunrise.inHours;
      final int minutes = untilSunrise.inMinutes % 60;
      if (hours > 0) {
        return '${hours}h ${minutes}m until sunrise';
      }
      return '${minutes}m until sunrise';
    }
    final Duration remaining =
        widget.sunsetTime.difference(widget.currentTime);
    final int hours = remaining.inHours;
    final int minutes = remaining.inMinutes % 60;
    if (hours > 0) {
      return '${hours}h ${minutes}m of daylight left';
    }
    return '${minutes}m of daylight left';
  }

  String _computeTotalDaylight() {
    final Duration total =
        widget.sunsetTime.difference(widget.sunriseTime);
    final int hours = total.inHours;
    final int minutes = total.inMinutes % 60;
    return '${hours}h ${minutes}m';
  }

  @override
  Widget build(BuildContext context) {
    final double sunProgress = _computeSunProgress();
    final bool daytime = _isDaytime();
    final bool goldenHour = _isGoldenHour();
    final String remaining = _computeDaylightRemaining();
    final String totalDaylight = _computeTotalDaylight();

    return AnimatedBuilder(
      animation: Listenable.merge(<Listenable>[
        _sunPositionAnimation,
        _pulseAnimation,
        _entranceController,
      ]),
      builder: (BuildContext context, Widget? child) {
        final double animatedProgress =
            sunProgress * _sunPositionAnimation.value;
        final double pulseVal = _pulseAnimation.value;

        return Opacity(
          opacity: _entranceOpacity.value,
          child: Transform.scale(
            scale: _entranceScale.value,
            child: Column(
              children: <Widget>[
                SizedBox(
                  width: double.infinity,
                  height: 140,
                  child: CustomPaint(
                    painter: _SunArcPainter(
                      progress: animatedProgress,
                      pulseValue: pulseVal,
                      isDaytime: daytime,
                      isGoldenHour: goldenHour,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      _buildTimeLabel(
                        context,
                        icon: Icons.wb_sunny_outlined,
                        label: 'Sunrise',
                        time: _formatTime(widget.sunriseTime),
                        color: const Color(0xFFFF8F00),
                        animationDelay: 0.3,
                      ),
                      _buildCenterInfo(context, totalDaylight, remaining),
                      _buildTimeLabel(
                        context,
                        icon: Icons.nights_stay_outlined,
                        label: 'Sunset',
                        time: _formatTime(widget.sunsetTime),
                        color: const Color(0xFFE65100),
                        animationDelay: 0.5,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTimeLabel(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String time,
    required Color color,
    required double animationDelay,
  }) {
    final double animProgress =
        ((_entranceController.value - animationDelay) / (1.0 - animationDelay))
            .clamp(0.0, 1.0);

    return Opacity(
      opacity: animProgress,
      child: Transform.translate(
        offset: Offset(0, 10 * (1.0 - animProgress)),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 16, color: color.withOpacity(0.8)),
            const SizedBox(height: 4),
            Text(
              time,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Colors.white38,
                fontSize: 10,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterInfo(
      BuildContext context, String totalDaylight, String remaining) {
    final double animProgress =
        ((_entranceController.value - 0.4) / 0.6).clamp(0.0, 1.0);

    return Opacity(
      opacity: animProgress,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(
            totalDaylight,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.accent,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (remaining.isNotEmpty) ...<Widget>[
            const SizedBox(height: 2),
            Text(
              remaining,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: Colors.white30,
                fontSize: 9,
                letterSpacing: 0.3,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SunArcPainter extends CustomPainter {
  final double progress;
  final double pulseValue;
  final bool isDaytime;
  final bool isGoldenHour;

  _SunArcPainter({
    required this.progress,
    required this.pulseValue,
    required this.isDaytime,
    required this.isGoldenHour,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double centerX = size.width / 2;
    final double baseY = size.height * 0.82;
    final double radius = size.width * 0.40;

    final Rect arcRect = Rect.fromCenter(
      center: Offset(centerX, baseY),
      width: radius * 2,
      height: radius * 2,
    );

    _paintHorizonLine(canvas, size, centerX, baseY);
    _paintSkyGradient(canvas, size, centerX, baseY, radius);
    _paintDashedArc(canvas, centerX, baseY, radius);
    _paintFilledArc(canvas, arcRect, centerX, baseY, radius);
    _paintGoldenHourMarkers(canvas, centerX, baseY, radius);
    _paintSun(canvas, centerX, baseY, radius);
    _paintHorizonEndpoints(canvas, centerX, baseY, radius);
  }

  void _paintHorizonLine(
      Canvas canvas, Size size, double centerX, double baseY) {
    final double lineExtent = size.width * 0.46;
    final Paint linePaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(0.12),
          Colors.white.withOpacity(0.12),
          Colors.white.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 0.2, 0.8, 1.0],
      ).createShader(Rect.fromLTRB(
        centerX - lineExtent,
        baseY,
        centerX + lineExtent,
        baseY + 1,
      ))
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(centerX - lineExtent, baseY),
      Offset(centerX + lineExtent, baseY),
      linePaint,
    );
  }

  void _paintSkyGradient(Canvas canvas, Size size, double centerX,
      double baseY, double radius) {
    if (progress <= 0.001) return;

    final double angle = pi + pi * progress;
    final double sunX = centerX + radius * cos(angle);
    final double sunY = baseY + radius * sin(angle);

    Color skyColor;
    double skyOpacity;

    if (progress < 0.15 || progress > 0.85) {
      skyColor = const Color(0xFFFF6B35);
      skyOpacity = 0.06 + pulseValue * 0.02;
    } else {
      skyColor = const Color(0xFF4FC3F7);
      skyOpacity = 0.04 + pulseValue * 0.01;
    }

    final Paint skyPaint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          skyColor.withOpacity(skyOpacity),
          skyColor.withOpacity(skyOpacity * 0.4),
          skyColor.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 0.4, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset(sunX, sunY),
        width: radius * 2.0,
        height: radius * 2.0,
      ));

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, size.width, baseY));
    canvas.drawCircle(Offset(sunX, sunY), radius, skyPaint);
    canvas.restore();
  }

  void _paintDashedArc(
      Canvas canvas, double centerX, double baseY, double radius) {
    final int segmentCount = 60;
    final double totalSweep = pi;
    final double segmentAngle = totalSweep / segmentCount;
    final double gapRatio = 0.35;

    final Paint dashPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < segmentCount; i++) {
      final double fraction = i / segmentCount;
      final double startAngle = pi + segmentAngle * i;
      final double drawAngle = segmentAngle * (1.0 - gapRatio);

      double opacity;
      if (fraction <= progress) {
        opacity = 0.06;
      } else {
        opacity = 0.1;
      }

      dashPaint.color = Colors.white.withOpacity(opacity);

      final Rect arcRect = Rect.fromCenter(
        center: Offset(centerX, baseY),
        width: radius * 2,
        height: radius * 2,
      );

      canvas.drawArc(arcRect, startAngle, drawAngle, false, dashPaint);
    }
  }

  void _paintFilledArc(Canvas canvas, Rect arcRect, double centerX,
      double baseY, double radius) {
    if (progress <= 0.001) return;

    final double sweepAngle = pi * progress;

    final Paint trailGlowPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0
      ..strokeCap = StrokeCap.round
      ..maskFilter =
          MaskFilter.blur(BlurStyle.normal, 6 + pulseValue * 3);

    Color trailStartColor;
    Color trailEndColor;

    if (progress < 0.15) {
      trailStartColor = const Color(0xFFFF6B35);
      trailEndColor = const Color(0xFFFFAB40);
    } else if (progress > 0.85) {
      trailStartColor = const Color(0xFFFFAB40);
      trailEndColor = const Color(0xFFE65100);
    } else {
      trailStartColor = const Color(0xFFFF8F00);
      trailEndColor = AppColors.accent;
    }

    trailGlowPaint.shader = LinearGradient(
      colors: <Color>[
        trailStartColor.withOpacity(0.1),
        trailEndColor.withOpacity(0.15 + pulseValue * 0.05),
      ],
    ).createShader(arcRect);
    canvas.drawArc(arcRect, pi, sweepAngle, false, trailGlowPaint);

    final Paint filledArcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..shader = LinearGradient(
        colors: <Color>[
          trailStartColor.withOpacity(0.6),
          trailEndColor.withOpacity(0.9),
        ],
      ).createShader(arcRect);
    canvas.drawArc(arcRect, pi, sweepAngle, false, filledArcPaint);
  }

  void _paintGoldenHourMarkers(
      Canvas canvas, double centerX, double baseY, double radius) {
    for (final double markerPos in <double>[0.15, 0.85]) {
      final double mAngle = pi + pi * markerPos;
      final double mx = centerX + radius * cos(mAngle);
      final double my = baseY + radius * sin(mAngle);

      final bool isPast = progress >= markerPos;
      final double markerOpacity = isPast ? 0.7 : 0.3;

      final Paint markerGlow = Paint()
        ..color = const Color(0xFFFF8F00).withOpacity(markerOpacity * 0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(mx, my), 5, markerGlow);

      final Paint markerPaint = Paint()
        ..color = const Color(0xFFFF8F00).withOpacity(markerOpacity);
      canvas.drawCircle(Offset(mx, my), 2.5, markerPaint);

      if (isPast) {
        final Paint innerDot = Paint()
          ..color = Colors.white.withOpacity(0.6);
        canvas.drawCircle(Offset(mx, my), 1.0, innerDot);
      }
    }
  }

  void _paintSun(
      Canvas canvas, double centerX, double baseY, double radius) {
    if (progress <= 0.001) {
      _paintMoonIndicator(canvas, centerX, baseY, radius);
      return;
    }

    final double angle = pi + pi * progress;
    final double sunX = centerX + radius * cos(angle);
    final double sunY = baseY + radius * sin(angle);

    Color sunColor;
    Color rayColor;

    if (progress < 0.15) {
      sunColor = const Color(0xFFFF8F00);
      rayColor = const Color(0xFFFF6B35);
    } else if (progress > 0.85) {
      sunColor = const Color(0xFFFF6B35);
      rayColor = const Color(0xFFE65100);
    } else {
      sunColor = const Color(0xFFFFD54F);
      rayColor = const Color(0xFFFFB74D);
    }

    _paintSunRays(canvas, sunX, sunY, sunColor, rayColor);

    final double outerGlowRadius = 16 + pulseValue * 6;
    final Paint outerGlow = Paint()
      ..color = sunColor.withOpacity(0.08 + pulseValue * 0.04)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, outerGlowRadius);
    canvas.drawCircle(Offset(sunX, sunY), 20, outerGlow);

    final double midGlowRadius = 10 + pulseValue * 4;
    final Paint midGlow = Paint()
      ..color = sunColor.withOpacity(0.2 + pulseValue * 0.1)
      ..maskFilter = MaskFilter.blur(BlurStyle.normal, midGlowRadius);
    canvas.drawCircle(Offset(sunX, sunY), 12, midGlow);

    final Paint innerGlow = Paint()
      ..color = sunColor.withOpacity(0.4 + pulseValue * 0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawCircle(Offset(sunX, sunY), 8, innerGlow);

    final Paint sunBody = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          Colors.white.withOpacity(0.95),
          sunColor.withOpacity(0.9),
          sunColor.withOpacity(0.7),
        ],
        stops: const <double>[0.0, 0.5, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset(sunX, sunY),
        width: 12,
        height: 12,
      ));
    canvas.drawCircle(Offset(sunX, sunY), 6, sunBody);

    final Paint highlight = Paint()
      ..color = Colors.white.withOpacity(0.8);
    canvas.drawCircle(Offset(sunX - 1.5, sunY - 1.5), 2, highlight);
  }

  void _paintSunRays(Canvas canvas, double sunX, double sunY,
      Color sunColor, Color rayColor) {
    final int rayCount = 12;
    final double baseRayLength = 14 + pulseValue * 4;

    final Paint rayPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    for (int i = 0; i < rayCount; i++) {
      final double rayAngle = (i / rayCount) * pi * 2 + pulseValue * 0.3;
      final bool isLong = i % 3 == 0;
      final double rayLength = isLong ? baseRayLength : baseRayLength * 0.6;
      final double startDist = 8.0;

      final double startX = sunX + cos(rayAngle) * startDist;
      final double startY = sunY + sin(rayAngle) * startDist;
      final double endX = sunX + cos(rayAngle) * (startDist + rayLength);
      final double endY = sunY + sin(rayAngle) * (startDist + rayLength);

      final double rayOpacity = isLong
          ? 0.12 + pulseValue * 0.08
          : 0.06 + pulseValue * 0.04;

      rayPaint.color = rayColor.withOpacity(rayOpacity);
      rayPaint.strokeWidth = isLong ? 1.5 : 1.0;
      rayPaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 2);

      canvas.drawLine(Offset(startX, startY), Offset(endX, endY), rayPaint);
    }

    rayPaint.maskFilter = null;
  }

  void _paintMoonIndicator(
      Canvas canvas, double centerX, double baseY, double radius) {
    final double moonX = centerX;
    final double moonY = baseY + 4;

    final Paint moonGlow = Paint()
      ..color = const Color(0xFF90CAF9).withOpacity(0.08 + pulseValue * 0.04)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawCircle(Offset(moonX, moonY), 10, moonGlow);

    final Paint moonPaint = Paint()
      ..color = const Color(0xFFBBDEFB).withOpacity(0.3 + pulseValue * 0.1);
    canvas.drawCircle(Offset(moonX, moonY), 4, moonPaint);

    final Paint moonHighlight = Paint()
      ..color = Colors.white.withOpacity(0.2);
    canvas.drawCircle(Offset(moonX - 1, moonY - 1), 1.5, moonHighlight);
  }

  void _paintHorizonEndpoints(
      Canvas canvas, double centerX, double baseY, double radius) {
    final double leftX = centerX - radius;
    final double rightX = centerX + radius;

    final bool sunriseActive = progress > 0;
    final bool sunsetReached = progress >= 0.98;

    final Paint leftDot = Paint()
      ..color = const Color(0xFFFF8F00).withOpacity(sunriseActive ? 0.6 : 0.2);
    canvas.drawCircle(Offset(leftX, baseY), 3, leftDot);

    if (sunriseActive) {
      final Paint leftGlow = Paint()
        ..color = const Color(0xFFFF8F00).withOpacity(0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(leftX, baseY), 5, leftGlow);
    }

    final Paint rightDot = Paint()
      ..color = const Color(0xFFE65100)
          .withOpacity(sunsetReached ? 0.6 : 0.2);
    canvas.drawCircle(Offset(rightX, baseY), 3, rightDot);

    if (sunsetReached) {
      final Paint rightGlow = Paint()
        ..color = const Color(0xFFE65100).withOpacity(0.15)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(rightX, baseY), 5, rightGlow);
    }
  }

  @override
  bool shouldRepaint(covariant _SunArcPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.isDaytime != isDaytime;
  }
}