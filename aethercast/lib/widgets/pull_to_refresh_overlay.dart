import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:math';

class PullToRefreshOverlay extends StatefulWidget {
  final Widget child;
  final Future<void> Function() onRefresh;

  const PullToRefreshOverlay({
    Key? key,
    required this.child,
    required this.onRefresh,
  }) : super(key: key);

  @override
  State<PullToRefreshOverlay> createState() => _PullToRefreshOverlayState();
}

class _PullToRefreshOverlayState extends State<PullToRefreshOverlay>
    with TickerProviderStateMixin {
  double _pullDistance = 0.0;
  bool _isRefreshing = false;
  bool _isDragging = false;

  late AnimationController _rippleController;
  late Animation<double> _rippleAnimation;

  late AnimationController _resetController;
  late Animation<double> _resetAnimation;

  late AnimationController _spinController;

  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  static const double _triggerThreshold = 100.0;
  static const double _maxPullDistance = 160.0;

  double _lastPullDistance = 0.0;
  bool _hasTriggeredHaptic = false;

  @override
  void initState() {
    super.initState();

    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _rippleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _rippleController, curve: Curves.easeOut),
    );

    _resetController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _resetAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _resetController, curve: Curves.easeInCubic),
    );
    _resetController.addStatusListener((AnimationStatus status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _pullDistance = 0.0;
          _lastPullDistance = 0.0;
        });
      }
    });

    _spinController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _rippleController.dispose();
    _resetController.dispose();
    _spinController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  double _applyResistance(double rawDistance) {
    if (rawDistance <= 0) return 0.0;
    final double normalized = rawDistance / _maxPullDistance;
    final double dampened = 1.0 - pow(1.0 - normalized.clamp(0.0, 1.0), 2).toDouble();
    return dampened * _maxPullDistance;
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (_isRefreshing) return false;

    if (notification is ScrollStartNotification) {
      _isDragging = true;
      _hasTriggeredHaptic = false;
      if (_resetController.isAnimating) {
        _resetController.stop();
      }
    }

    if (notification is ScrollUpdateNotification) {
      if (notification.metrics.pixels < 0) {
        final double rawPull = -notification.metrics.pixels;
        final double dampenedPull = _applyResistance(rawPull);

        if (!_hasTriggeredHaptic && dampenedPull >= _triggerThreshold && _pullDistance < _triggerThreshold) {
          HapticFeedback.lightImpact();
          _hasTriggeredHaptic = true;
        }

        setState(() {
          _pullDistance = dampenedPull;
        });
      } else if (_pullDistance > 0 && notification.metrics.pixels >= 0) {
        setState(() {
          _pullDistance = 0.0;
        });
      }
    }

    if (notification is ScrollEndNotification) {
      _isDragging = false;
      if (_pullDistance >= _triggerThreshold) {
        _triggerRefresh();
      } else if (_pullDistance > 0) {
        _animateReset();
      }
    }

    if (notification is OverscrollNotification) {
      if (notification.overscroll < 0 && _isDragging) {
        final double rawPull = _pullDistance + (-notification.overscroll);
        final double dampenedPull = _applyResistance(rawPull);

        if (!_hasTriggeredHaptic && dampenedPull >= _triggerThreshold && _pullDistance < _triggerThreshold) {
          HapticFeedback.lightImpact();
          _hasTriggeredHaptic = true;
        }

        setState(() {
          _pullDistance = dampenedPull;
        });
      }
    }

    return false;
  }

  void _animateReset() {
    _lastPullDistance = _pullDistance;
    _resetAnimation = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(parent: _resetController, curve: Curves.easeInCubic),
    );
    _resetController.forward(from: 0.0);
  }

  Future<void> _triggerRefresh() async {
    setState(() {
      _isRefreshing = true;
    });
    HapticFeedback.mediumImpact();
    _rippleController.repeat();
    _spinController.repeat();
    _pulseController.repeat(reverse: true);

    await widget.onRefresh();

    if (mounted) {
      _rippleController.stop();
      _spinController.stop();
      _pulseController.stop();

      setState(() {
        _isRefreshing = false;
      });
      _animateReset();
    }
  }

  double get _effectivePullDistance {
    if (_resetController.isAnimating) {
      return _lastPullDistance * _resetAnimation.value;
    }
    return _pullDistance;
  }

  double get _pullProgress {
    return (_effectivePullDistance / _triggerThreshold).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _rippleController,
          _resetController,
          _spinController,
          _pulseController,
        ]),
        builder: (BuildContext context, Widget? child) {
          final double effectivePull = _effectivePullDistance;
          final double progress = _pullProgress;
          final bool showOverlay = effectivePull > 0 || _isRefreshing;

          return Stack(
            children: <Widget>[
              widget.child,
              if (showOverlay) ...<Widget>[
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _RipplePainter(
                        progress: _isRefreshing
                            ? _rippleAnimation.value
                            : progress,
                        isTriggered: _isRefreshing,
                        pullDistance: effectivePull,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: 0,
                  child: _buildPullIndicator(context, effectivePull, progress),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildPullIndicator(BuildContext context, double pullDistance, double progress) {
    final double indicatorY = (pullDistance * 0.5).clamp(0.0, 80.0);
    final double indicatorOpacity = (progress * 2.0).clamp(0.0, 1.0);
    final double indicatorScale = (0.4 + progress * 0.6).clamp(0.4, 1.0);

    final bool isReady = progress >= 1.0;
    final double iconRotation = _isRefreshing
        ? _spinController.value * pi * 2
        : progress * pi * 2;

    final double pulseScale = _isRefreshing
        ? 1.0 + _pulseAnimation.value * 0.15
        : 1.0;

    return SafeArea(
      bottom: false,
      child: Transform.translate(
        offset: Offset(0, indicatorY - 20),
        child: Opacity(
          opacity: indicatorOpacity,
          child: Transform.scale(
            scale: indicatorScale * pulseScale,
            child: Center(
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF0A1628).withOpacity(0.85),
                  border: Border.all(
                    color: isReady || _isRefreshing
                        ? const Color(0xFF4FC3F7).withOpacity(0.6 + (_isRefreshing ? _pulseAnimation.value * 0.4 : 0.0))
                        : Colors.white.withOpacity(0.15 + progress * 0.2),
                    width: 1.5,
                  ),
                  boxShadow: <BoxShadow>[
                    if (isReady || _isRefreshing)
                      BoxShadow(
                        color: const Color(0xFF4FC3F7).withOpacity(
                          _isRefreshing ? 0.2 + _pulseAnimation.value * 0.15 : 0.15,
                        ),
                        blurRadius: 16,
                        spreadRadius: 2,
                      ),
                  ],
                ),
                child: Transform.rotate(
                  angle: iconRotation,
                  child: Icon(
                    _isRefreshing
                        ? Icons.autorenew
                        : isReady
                            ? Icons.arrow_upward
                            : Icons.arrow_downward,
                    color: isReady || _isRefreshing
                        ? const Color(0xFF4FC3F7)
                        : Colors.white.withOpacity(0.5 + progress * 0.5),
                    size: 20,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RipplePainter extends CustomPainter {
  final double progress;
  final bool isTriggered;
  final double pullDistance;

  _RipplePainter({
    required this.progress,
    required this.isTriggered,
    required this.pullDistance,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = Offset(size.width / 2, 0);

    if (isTriggered) {
      _paintRefreshingRipples(canvas, size, center);
    } else {
      _paintPullRipples(canvas, size, center);
    }

    _paintTopGlow(canvas, size, center);
  }

  void _paintPullRipples(Canvas canvas, Size size, Offset center) {
    final double maxRadius = size.height * 0.35;

    for (int i = 0; i < 3; i++) {
      final double phaseOffset = i * 0.2;
      final double rippleProgress = (progress - phaseOffset).clamp(0.0, 1.0);

      if (rippleProgress <= 0.0) continue;

      final double radius = maxRadius * rippleProgress * 0.6;
      final double opacity = (1.0 - rippleProgress) * 0.12 * progress;

      final Paint paint = Paint()
        ..color = const Color(0xFF4FC3F7).withOpacity(opacity.clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 + (1.0 - rippleProgress) * 1.5;

      canvas.drawCircle(center, radius, paint);
    }
  }

  void _paintRefreshingRipples(Canvas canvas, Size size, Offset center) {
    final double maxRadius = size.height * 0.5;
    final int rippleCount = 4;

    for (int i = 0; i < rippleCount; i++) {
      final double phaseOffset = i / rippleCount;
      final double rippleProgress = (progress + phaseOffset) % 1.0;
      final double radius = maxRadius * rippleProgress;
      final double opacity = (1.0 - rippleProgress) * 0.1;

      if (opacity <= 0.001) continue;

      final Paint paint = Paint()
        ..color = const Color(0xFF4FC3F7).withOpacity(opacity.clamp(0.0, 1.0))
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 * (1.0 - rippleProgress);

      canvas.drawCircle(center, radius, paint);
    }

    final double innerRadius = 30 + sin(progress * pi * 2) * 10;
    final Paint innerGlow = Paint()
      ..color = const Color(0xFF4FC3F7).withOpacity(0.05 + sin(progress * pi * 2).abs() * 0.03)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 20);
    canvas.drawCircle(center, innerRadius, innerGlow);
  }

  void _paintTopGlow(Canvas canvas, Size size, Offset center) {
    final double glowOpacity = isTriggered
        ? 0.08 + sin(progress * pi * 2).abs() * 0.05
        : progress * 0.06;

    if (glowOpacity <= 0.001) return;

    final double glowRadius = isTriggered ? 120.0 : 40.0 + progress * 80.0;

    final Paint glowPaint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          const Color(0xFF4FC3F7).withOpacity(glowOpacity),
          const Color(0xFF4FC3F7).withOpacity(glowOpacity * 0.4),
          const Color(0xFF4FC3F7).withOpacity(0.0),
        ],
        stops: const <double>[0.0, 0.4, 1.0],
      ).createShader(Rect.fromCenter(
        center: center,
        width: glowRadius * 2,
        height: glowRadius * 2,
      ));

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, glowRadius),
      glowPaint,
    );

    final double lineOpacity = isTriggered
        ? 0.15 + sin(progress * pi * 2).abs() * 0.1
        : progress * 0.12;

    if (lineOpacity > 0.001) {
      final Paint linePaint = Paint()
        ..shader = LinearGradient(
          colors: <Color>[
            const Color(0xFF4FC3F7).withOpacity(0.0),
            const Color(0xFF4FC3F7).withOpacity(lineOpacity),
            const Color(0xFF4FC3F7).withOpacity(0.0),
          ],
          stops: const <double>[0.0, 0.5, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, size.width, 2))
        ..strokeWidth = 1.5
        ..style = PaintingStyle.stroke;

      canvas.drawLine(
        Offset(size.width * 0.1, 0),
        Offset(size.width * 0.9, 0),
        linePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RipplePainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.isTriggered != isTriggered ||
        oldDelegate.pullDistance != pullDistance;
  }
}