import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'dart:math';
import 'package:vault_ledger/theme/app_theme.dart';

class GoldSparkleOverlay {
  static void show(BuildContext context, Offset origin) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _SparkleAnimation(
        origin: origin,
        onComplete: () => entry.remove(),
      ),
    );
    overlay.insert(entry);
  }
}

class _SparkleAnimation extends StatefulWidget {
  final Offset origin;
  final VoidCallback onComplete;

  const _SparkleAnimation({
    Key? key,
    required this.origin,
    required this.onComplete,
  }) : super(key: key);

  @override
  State<_SparkleAnimation> createState() => _SparkleAnimationState();
}

class _SparkleAnimationState extends State<_SparkleAnimation>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late List<_Particle> _particles;
  final Random _random = Random();

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _particles = [];

    // Core burst particles - golden
    for (int i = 0; i < 16; i++) {
      _particles.add(_Particle(
        angle: _random.nextDouble() * 2 * pi,
        speed: 80 + _random.nextDouble() * 140,
        size: 3.0 + _random.nextDouble() * 4.0,
        type: _ParticleType.circle,
        color: AppColors.gold,
        rotationSpeed: (_random.nextDouble() - 0.5) * 6.0,
        gravity: 120.0 + _random.nextDouble() * 80.0,
        fadeDelay: _random.nextDouble() * 0.2,
      ));
    }

    // Secondary sparkle particles - white/bright
    for (int i = 0; i < 10; i++) {
      _particles.add(_Particle(
        angle: _random.nextDouble() * 2 * pi,
        speed: 40 + _random.nextDouble() * 100,
        size: 1.5 + _random.nextDouble() * 2.5,
        type: _ParticleType.star,
        color: Colors.white,
        rotationSpeed: (_random.nextDouble() - 0.5) * 8.0,
        gravity: 60.0 + _random.nextDouble() * 60.0,
        fadeDelay: _random.nextDouble() * 0.15,
      ));
    }

    // Accent ring particles - warm amber
    for (int i = 0; i < 8; i++) {
      final angle = (i / 8.0) * 2 * pi + _random.nextDouble() * 0.3;
      _particles.add(_Particle(
        angle: angle,
        speed: 60 + _random.nextDouble() * 50,
        size: 2.0 + _random.nextDouble() * 2.0,
        type: _ParticleType.ring,
        color: const Color(0xFFFFAB00),
        rotationSpeed: (_random.nextDouble() - 0.5) * 4.0,
        gravity: 90.0 + _random.nextDouble() * 40.0,
        fadeDelay: 0.05 + _random.nextDouble() * 0.1,
      ));
    }

    // Tiny trail dots
    for (int i = 0; i < 20; i++) {
      _particles.add(_Particle(
        angle: _random.nextDouble() * 2 * pi,
        speed: 20 + _random.nextDouble() * 60,
        size: 1.0 + _random.nextDouble() * 1.5,
        type: _ParticleType.dot,
        color: Color.lerp(AppColors.gold, Colors.white, _random.nextDouble() * 0.6)!,
        rotationSpeed: 0,
        gravity: 40.0 + _random.nextDouble() * 80.0,
        fadeDelay: _random.nextDouble() * 0.3,
      ));
    }

    _controller.forward();
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onComplete();
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          return CustomPaint(
            size: MediaQuery.of(context).size,
            painter: _SparklePainter(
              particles: _particles,
              progress: _controller.value,
              origin: widget.origin,
            ),
          );
        },
      ),
    );
  }
}

enum _ParticleType {
  circle,
  star,
  ring,
  dot,
}

class _Particle {
  final double angle;
  final double speed;
  final double size;
  final _ParticleType type;
  final Color color;
  final double rotationSpeed;
  final double gravity;
  final double fadeDelay;

  _Particle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.type,
    required this.color,
    required this.rotationSpeed,
    required this.gravity,
    required this.fadeDelay,
  });
}

class _SparklePainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;
  final Offset origin;

  _SparklePainter({
    required this.particles,
    required this.progress,
    required this.origin,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Initial flash ring
    if (progress < 0.3) {
      final flashProgress = progress / 0.3;
      final flashRadius = 80.0 * flashProgress;
      final flashOpacity = (1.0 - flashProgress) * 0.4;
      final flashPaint = Paint()
        ..color = AppColors.gold.withOpacity(flashOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0 * (1.0 - flashProgress)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
      canvas.drawCircle(origin, flashRadius, flashPaint);

      // Inner glow
      final glowPaint = Paint()
        ..color = AppColors.gold.withOpacity(flashOpacity * 0.5)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, 20.0 * flashProgress);
      canvas.drawCircle(origin, flashRadius * 0.5, glowPaint);
    }

    for (final particle in particles) {
      final adjustedProgress = (progress - particle.fadeDelay).clamp(0.0, 1.0);
      if (adjustedProgress <= 0) continue;

      // Ease out for more natural motion
      final easedProgress = _easeOutQuart(adjustedProgress);

      final dx = origin.dx + cos(particle.angle) * particle.speed * easedProgress;
      final dy = origin.dy +
          sin(particle.angle) * particle.speed * easedProgress +
          particle.gravity * adjustedProgress * adjustedProgress;

      // Fade: quick appear, slow disappear
      double opacity;
      if (adjustedProgress < 0.1) {
        opacity = adjustedProgress / 0.1;
      } else {
        opacity = (1.0 - (adjustedProgress - 0.1) / 0.9);
      }
      opacity = opacity.clamp(0.0, 1.0);

      final currentSize = particle.size * (1.0 - adjustedProgress * 0.4);
      if (currentSize <= 0) continue;

      final center = Offset(dx, dy);

      switch (particle.type) {
        case _ParticleType.circle:
          _drawCircleParticle(canvas, center, currentSize, particle.color, opacity);
          break;
        case _ParticleType.star:
          _drawStarParticle(
            canvas,
            center,
            currentSize,
            particle.color,
            opacity,
            particle.rotationSpeed * adjustedProgress * 2 * pi,
          );
          break;
        case _ParticleType.ring:
          _drawRingParticle(canvas, center, currentSize, particle.color, opacity);
          break;
        case _ParticleType.dot:
          _drawDotParticle(canvas, center, currentSize, particle.color, opacity);
          break;
      }
    }
  }

  void _drawCircleParticle(
    Canvas canvas,
    Offset center,
    double size,
    Color color,
    double opacity,
  ) {
    // Outer glow
    final glowPaint = Paint()
      ..color = color.withOpacity(opacity * 0.3)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawCircle(center, size * 1.8, glowPaint);

    // Core
    final paint = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, size, paint);

    // Bright center
    final brightPaint = Paint()
      ..color = Colors.white.withOpacity(opacity * 0.7)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, size * 0.4, brightPaint);
  }

  void _drawStarParticle(
    Canvas canvas,
    Offset center,
    double size,
    Color color,
    double opacity,
    double rotation,
  ) {
    final paint = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.fill;

    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(rotation);

    // 4-point star using two thin diamonds
    final path = Path();
    final outerR = size * 1.5;
    final innerR = size * 0.4;

    for (int i = 0; i < 4; i++) {
      final outerAngle = (i * pi / 2);
      final innerAngle1 = outerAngle - pi / 4;
      final innerAngle2 = outerAngle + pi / 4;

      if (i == 0) {
        path.moveTo(outerR * cos(outerAngle), outerR * sin(outerAngle));
      } else {
        path.lineTo(outerR * cos(outerAngle), outerR * sin(outerAngle));
      }
      path.lineTo(innerR * cos(innerAngle2), innerR * sin(innerAngle2));
    }
    path.close();

    // Glow
    final glowPaint = Paint()
      ..color = color.withOpacity(opacity * 0.25)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
    canvas.drawPath(path, glowPaint);

    canvas.drawPath(path, paint);
    canvas.restore();
  }

  void _drawRingParticle(
    Canvas canvas,
    Offset center,
    double size,
    Color color,
    double opacity,
  ) {
    final paint = Paint()
      ..color = color.withOpacity(opacity * 0.8)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawCircle(center, size, paint);

    // Center dot
    final dotPaint = Paint()
      ..color = color.withOpacity(opacity)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, size * 0.3, dotPaint);
  }

  void _drawDotParticle(
    Canvas canvas,
    Offset center,
    double size,
    Color color,
    double opacity,
  ) {
    final paint = Paint()
      ..color = color.withOpacity(opacity * 0.9)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, size * 0.7, paint);
  }

  double _easeOutQuart(double t) {
    return 1.0 - pow(1.0 - t, 4).toDouble();
  }

  @override
  bool shouldRepaint(_SparklePainter oldDelegate) => oldDelegate.progress != progress;
}

class AnimatedBuilder extends AnimatedWidget {
  final Widget Function(BuildContext context, Widget? child) builder;
  final Widget? child;

  const AnimatedBuilder({
    Key? key,
    required Animation<double> animation,
    required this.builder,
    this.child,
  }) : super(key: key, listenable: animation);

  @override
  Widget build(BuildContext context) {
    return builder(context, child);
  }
}