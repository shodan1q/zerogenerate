import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:aether_cast/models/weather_models.dart';
import 'dart:math';

class Particle {
  double x;
  double y;
  double vx;
  double vy;
  double size;
  double opacity;
  double life;
  double initialLife;
  double rotation;
  double rotationSpeed;

  Particle({
    required this.x,
    required this.y,
    this.vx = 0.0,
    this.vy = 0.0,
    this.size = 2.0,
    this.opacity = 1.0,
    this.life = 1.0,
    this.rotation = 0.0,
    this.rotationSpeed = 0.0,
  }) : initialLife = life;
}

class ParticleWeatherCanvas extends StatefulWidget {
  final WeatherCondition condition;
  final SunCycle sunCycle;

  const ParticleWeatherCanvas({
    Key? key,
    required this.condition,
    required this.sunCycle,
  }) : super(key: key);

  @override
  State<ParticleWeatherCanvas> createState() => _ParticleWeatherCanvasState();
}

class _ParticleWeatherCanvasState extends State<ParticleWeatherCanvas>
    with SingleTickerProviderStateMixin {
  late Ticker _ticker;
  final List<Particle> _particles = <Particle>[];
  final List<Particle> _ambientParticles = <Particle>[];
  final Random _random = Random();
  Duration _lastElapsed = Duration.zero;
  Size _canvasSize = Size.zero;
  double _lightningFlash = 0.0;
  double _lightningTimer = 0.0;
  double _windSway = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final double dt = (_lastElapsed == Duration.zero)
        ? 0.016
        : (elapsed - _lastElapsed).inMicroseconds / 1000000.0;
    _lastElapsed = elapsed;
    _updateParticles(dt);
    _updateAmbientParticles(dt);
    _updateLightning(dt);
    _windSway += dt * 0.5;
    setState(() {});
  }

  void _updateLightning(double dt) {
    if (widget.condition != WeatherCondition.thunderstorm) {
      _lightningFlash = 0.0;
      return;
    }
    _lightningTimer -= dt;
    if (_lightningTimer <= 0) {
      if (_random.nextDouble() < 0.02) {
        _lightningFlash = 0.8 + _random.nextDouble() * 0.2;
        _lightningTimer = 0.05 + _random.nextDouble() * 0.1;
      } else {
        _lightningFlash *= 0.85;
        _lightningTimer = 0.0;
      }
    }
  }

  void _updateParticles(double dt) {
    _spawnParticles();
    final double swayOffset = sin(_windSway) * 8.0;
    for (final Particle p in _particles) {
      p.x += (p.vx + swayOffset * 0.1) * dt;
      p.y += p.vy * dt;
      p.life -= dt * 0.3;
      p.rotation += p.rotationSpeed * dt;
      p.opacity = (p.life / p.initialLife).clamp(0.0, 1.0);
    }
    _particles.removeWhere((Particle p) =>
        p.life <= 0 ||
        p.y > _canvasSize.height + 50 ||
        p.x < -100 ||
        p.x > _canvasSize.width + 100);
  }

  void _updateAmbientParticles(double dt) {
    _spawnAmbientParticles();
    for (final Particle p in _ambientParticles) {
      p.x += p.vx * dt;
      p.y += p.vy * dt;
      p.life -= dt * 0.05;
      final double lifeRatio = p.life / p.initialLife;
      if (lifeRatio > 0.8) {
        p.opacity = (1.0 - lifeRatio) / 0.2 * 0.3;
      } else if (lifeRatio < 0.2) {
        p.opacity = lifeRatio / 0.2 * 0.3;
      } else {
        p.opacity = 0.3;
      }
    }
    _ambientParticles.removeWhere((Particle p) => p.life <= 0);
  }

  void _spawnAmbientParticles() {
    if (_canvasSize == Size.zero) return;
    if (_ambientParticles.length < 25) {
      _ambientParticles.add(Particle(
        x: _random.nextDouble() * _canvasSize.width,
        y: _random.nextDouble() * _canvasSize.height,
        vx: -2 + _random.nextDouble() * 4,
        vy: -1 + _random.nextDouble() * 2,
        size: 1 + _random.nextDouble() * 2,
        opacity: 0.0,
        life: 15.0 + _random.nextDouble() * 10.0,
      ));
    }
  }

  void _spawnParticles() {
    if (_canvasSize == Size.zero) return;
    switch (widget.condition) {
      case WeatherCondition.rainy:
        _spawnRain(120, 350, 150);
        break;
      case WeatherCondition.heavyRain:
        _spawnRain(250, 500, 250);
        break;
      case WeatherCondition.snow:
        _spawnSnow(100);
        break;
      case WeatherCondition.heavySnow:
        _spawnSnow(180);
        break;
      case WeatherCondition.sunny:
        _spawnSunMotes();
        break;
      case WeatherCondition.fog:
      case WeatherCondition.haze:
        _spawnFog();
        break;
      case WeatherCondition.thunderstorm:
        _spawnRain(280, 550, 280);
        break;
      case WeatherCondition.cloudy:
        _spawnCloudParticles();
        break;
      case WeatherCondition.partlyCloudy:
        _spawnSunMotes();
        _spawnCloudParticles();
        break;
      case WeatherCondition.windy:
        _spawnWindStreaks();
        break;
      default:
        _spawnSunMotes();
        break;
    }
  }

  void _spawnRain(int maxCount, double baseSpeed, double speedVariance) {
    final int spawnCount = maxCount > _particles.length
        ? min(3, maxCount - _particles.length)
        : 0;
    for (int i = 0; i < spawnCount; i++) {
      final double windAngle = -15 + _random.nextDouble() * 8;
      _particles.add(Particle(
        x: _random.nextDouble() * (_canvasSize.width + 100) - 50,
        y: -10 - _random.nextDouble() * 40,
        vx: windAngle + sin(_windSway) * 5,
        vy: baseSpeed + _random.nextDouble() * speedVariance,
        size: 1.0 + _random.nextDouble() * 1.5,
        opacity: 0.4 + _random.nextDouble() * 0.6,
        life: 3.0 + _random.nextDouble() * 2.0,
      ));
    }
  }

  void _spawnSnow(int maxCount) {
    if (_particles.length < maxCount) {
      final double flakeSize = 2 + _random.nextDouble() * 5;
      _particles.add(Particle(
        x: _random.nextDouble() * _canvasSize.width,
        y: -10 - _random.nextDouble() * 20,
        vx: -15 + _random.nextDouble() * 30,
        vy: 20 + _random.nextDouble() * 40 + (6 - flakeSize) * 5,
        size: flakeSize,
        opacity: 0.5 + _random.nextDouble() * 0.5,
        life: 10.0 + _random.nextDouble() * 5.0,
        rotation: _random.nextDouble() * pi * 2,
        rotationSpeed: -1.0 + _random.nextDouble() * 2.0,
      ));
    }
  }

  void _spawnSunMotes() {
    if (_particles.length < 50) {
      _particles.add(Particle(
        x: _random.nextDouble() * _canvasSize.width,
        y: _random.nextDouble() * _canvasSize.height * 0.7,
        vx: -3 + _random.nextDouble() * 6,
        vy: -2 + _random.nextDouble() * 4,
        size: 1 + _random.nextDouble() * 3,
        opacity: 0.1 + _random.nextDouble() * 0.4,
        life: 6.0 + _random.nextDouble() * 4.0,
      ));
    }
  }

  void _spawnFog() {
    if (_particles.length < 35) {
      _particles.add(Particle(
        x: -80 + _random.nextDouble() * (_canvasSize.width + 160),
        y: _canvasSize.height * 0.2 +
            _random.nextDouble() * _canvasSize.height * 0.6,
        vx: 3 + _random.nextDouble() * 12,
        vy: -1 + _random.nextDouble() * 2,
        size: 50 + _random.nextDouble() * 100,
        opacity: 0.03 + _random.nextDouble() * 0.08,
        life: 12.0 + _random.nextDouble() * 8.0,
      ));
    }
  }

  void _spawnCloudParticles() {
    if (_particles.length < 30) {
      _particles.add(Particle(
        x: -60 + _random.nextDouble() * (_canvasSize.width + 120),
        y: _random.nextDouble() * _canvasSize.height * 0.5,
        vx: 2 + _random.nextDouble() * 8,
        vy: -0.5 + _random.nextDouble() * 1.0,
        size: 30 + _random.nextDouble() * 60,
        opacity: 0.02 + _random.nextDouble() * 0.06,
        life: 15.0 + _random.nextDouble() * 10.0,
      ));
    }
  }

  void _spawnWindStreaks() {
    if (_particles.length < 80) {
      _particles.add(Particle(
        x: -20,
        y: _random.nextDouble() * _canvasSize.height,
        vx: 150 + _random.nextDouble() * 200,
        vy: -5 + _random.nextDouble() * 10,
        size: 1.0 + _random.nextDouble() * 0.5,
        opacity: 0.1 + _random.nextDouble() * 0.2,
        life: 2.0 + _random.nextDouble() * 2.0,
      ));
    }
  }

  Color _getBackgroundGradientTop() {
    switch (widget.sunCycle) {
      case SunCycle.night:
        return const Color(0xFF020810);
      case SunCycle.twilight:
        return const Color(0xFF050D1A);
      case SunCycle.dawn:
        return const Color(0xFF1A1040);
      case SunCycle.dusk:
        return const Color(0xFF2A1545);
      case SunCycle.goldenHour:
        return const Color(0xFF2C1810);
      case SunCycle.daylight:
        return const Color(0xFF0A1628);
    }
  }

  Color _getBackgroundGradientBottom() {
    switch (widget.sunCycle) {
      case SunCycle.night:
        return const Color(0xFF0A1628);
      case SunCycle.twilight:
        return const Color(0xFF0F1E3A);
      case SunCycle.dawn:
        return const Color(0xFF3D1F5C);
      case SunCycle.dusk:
        return const Color(0xFF4A2060);
      case SunCycle.goldenHour:
        return const Color(0xFF5C3A1E);
      case SunCycle.daylight:
        return const Color(0xFF1A237E);
    }
  }

  Color _getBackgroundGradientMid() {
    switch (widget.sunCycle) {
      case SunCycle.night:
      case SunCycle.twilight:
        return const Color(0xFF071020);
      case SunCycle.dawn:
        return const Color(0xFF4A2060);
      case SunCycle.dusk:
        return const Color(0xFF6B3070);
      case SunCycle.goldenHour:
        return const Color(0xFF8B5E34);
      case SunCycle.daylight:
        return const Color(0xFF102050);
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          _canvasSize = Size(constraints.maxWidth, constraints.maxHeight);
          return CustomPaint(
            size: _canvasSize,
            painter: _WeatherPainter(
              particles: _particles,
              ambientParticles: _ambientParticles,
              condition: widget.condition,
              sunCycle: widget.sunCycle,
              gradientTop: _getBackgroundGradientTop(),
              gradientMid: _getBackgroundGradientMid(),
              gradientBottom: _getBackgroundGradientBottom(),
              lightningFlash: _lightningFlash,
              windSway: _windSway,
            ),
          );
        },
      ),
    );
  }
}

class _WeatherPainter extends CustomPainter {
  final List<Particle> particles;
  final List<Particle> ambientParticles;
  final WeatherCondition condition;
  final SunCycle sunCycle;
  final Color gradientTop;
  final Color gradientMid;
  final Color gradientBottom;
  final double lightningFlash;
  final double windSway;

  _WeatherPainter({
    required this.particles,
    required this.ambientParticles,
    required this.condition,
    required this.sunCycle,
    required this.gradientTop,
    required this.gradientMid,
    required this.gradientBottom,
    required this.lightningFlash,
    required this.windSway,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;

    _paintBackground(canvas, size, rect);
    _paintVolumetricLight(canvas, size);
    _paintAmbientParticles(canvas, size);
    _paintParticles(canvas, size);

    if (lightningFlash > 0.01) {
      _paintLightningFlash(canvas, size);
    }
  }

  void _paintBackground(Canvas canvas, Size size, Rect rect) {
    final Paint bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[gradientTop, gradientMid, gradientBottom],
        stops: const <double>[0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);
  }

  void _paintVolumetricLight(Canvas canvas, Size size) {
    if (sunCycle == SunCycle.night || sunCycle == SunCycle.twilight) return;

    double lightX;
    double lightY;
    Color lightColor;
    double lightOpacity;

    switch (sunCycle) {
      case SunCycle.dawn:
        lightX = size.width * 0.2;
        lightY = size.height * 0.1;
        lightColor = const Color(0xFFFF6B35);
        lightOpacity = 0.08;
        break;
      case SunCycle.goldenHour:
        lightX = size.width * 0.7;
        lightY = size.height * 0.05;
        lightColor = const Color(0xFFFFB74D);
        lightOpacity = 0.12;
        break;
      case SunCycle.dusk:
        lightX = size.width * 0.8;
        lightY = size.height * 0.15;
        lightColor = const Color(0xFFE65100);
        lightOpacity = 0.10;
        break;
      case SunCycle.daylight:
        lightX = size.width * 0.5;
        lightY = -size.height * 0.1;
        lightColor = const Color(0xFFE3F2FD);
        lightOpacity = 0.06;
        break;
      default:
        return;
    }

    final double swayX = sin(windSway * 0.3) * 15;
    lightX += swayX;

    final Paint lightPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.topCenter,
        radius: 1.2,
        colors: <Color>[
          lightColor.withOpacity(lightOpacity),
          lightColor.withOpacity(lightOpacity * 0.5),
          lightColor.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 0.4, 1.0],
      ).createShader(Rect.fromCenter(
        center: Offset(lightX, lightY),
        width: size.width * 1.5,
        height: size.height * 1.2,
      ));
    canvas.drawRect(Offset.zero & size, lightPaint);
  }

  void _paintAmbientParticles(Canvas canvas, Size size) {
    final Paint ambientPaint = Paint();
    for (final Particle p in ambientParticles) {
      final double clampedOpacity = p.opacity.clamp(0.0, 1.0);
      if (clampedOpacity < 0.01) continue;
      ambientPaint.color = Colors.white.withOpacity(clampedOpacity * 0.5);
      canvas.drawCircle(Offset(p.x, p.y), p.size, ambientPaint);
    }
  }

  void _paintParticles(Canvas canvas, Size size) {
    final Paint particlePaint = Paint();

    for (final Particle p in particles) {
      final double clampedOpacity = p.opacity.clamp(0.0, 1.0);
      if (clampedOpacity < 0.01) continue;

      final Color baseColor = _getParticleColor();

      if (condition == WeatherCondition.rainy ||
          condition == WeatherCondition.heavyRain ||
          condition == WeatherCondition.thunderstorm) {
        particlePaint.color = baseColor.withOpacity(clampedOpacity * 0.7);
        particlePaint.strokeWidth = p.size;
        particlePaint.strokeCap = StrokeCap.round;
        particlePaint.style = PaintingStyle.stroke;

        final double lineLen = 0.025;
        canvas.drawLine(
          Offset(p.x, p.y),
          Offset(p.x + p.vx * lineLen, p.y + p.vy * lineLen),
          particlePaint,
        );

        if (p.y > size.height - 30 && p.life < 0.5) {
          particlePaint.color = baseColor.withOpacity(clampedOpacity * 0.3);
          particlePaint.style = PaintingStyle.fill;
          particlePaint.maskFilter = const MaskFilter.blur(BlurStyle.normal, 3);
          canvas.drawCircle(
            Offset(p.x + p.vx * lineLen, size.height - 5),
            2 + p.size,
            particlePaint,
          );
          particlePaint.maskFilter = null;
        }
      } else if (condition == WeatherCondition.snow ||
          condition == WeatherCondition.heavySnow) {
        particlePaint.style = PaintingStyle.fill;

        particlePaint.color = baseColor.withOpacity(clampedOpacity * 0.15);
        particlePaint.maskFilter = MaskFilter.blur(BlurStyle.normal, p.size * 0.8);
        canvas.drawCircle(Offset(p.x, p.y), p.size * 1.5, particlePaint);
        particlePaint.maskFilter = null;

        particlePaint.color = baseColor.withOpacity(clampedOpacity * 0.9);
        canvas.save();
        canvas.translate(p.x, p.y);
        canvas.rotate(p.rotation);

        if (p.size > 4) {
          _drawSnowflake(canvas, p.size * 0.6, particlePaint);
        } else {
          canvas.drawCircle(Offset.zero, p.size * 0.5, particlePaint);
        }
        canvas.restore();
      } else if (condition == WeatherCondition.fog ||
          condition == WeatherCondition.haze) {
        particlePaint.style = PaintingStyle.fill;
        particlePaint.color = baseColor.withOpacity(clampedOpacity);
        particlePaint.maskFilter = MaskFilter.blur(BlurStyle.normal, p.size * 0.4);
        canvas.drawCircle(Offset(p.x, p.y), p.size, particlePaint);
        particlePaint.maskFilter = null;
      } else if (condition == WeatherCondition.cloudy ||
          condition == WeatherCondition.partlyCloudy) {
        particlePaint.style = PaintingStyle.fill;
        particlePaint.color = baseColor.withOpacity(clampedOpacity);
        particlePaint.maskFilter = MaskFilter.blur(BlurStyle.normal, p.size * 0.3);
        canvas.drawCircle(Offset(p.x, p.y), p.size, particlePaint);
        particlePaint.maskFilter = null;
      } else if (condition == WeatherCondition.windy) {
        particlePaint.color = baseColor.withOpacity(clampedOpacity * 0.4);
        particlePaint.strokeWidth = p.size;
        particlePaint.strokeCap = StrokeCap.round;
        particlePaint.style = PaintingStyle.stroke;
        canvas.drawLine(
          Offset(p.x, p.y),
          Offset(p.x + p.vx * 0.08, p.y + p.vy * 0.08),
          particlePaint,
        );
      } else {
        particlePaint.style = PaintingStyle.fill;

        particlePaint.color = baseColor.withOpacity(clampedOpacity * 0.2);
        particlePaint.maskFilter = MaskFilter.blur(BlurStyle.normal, p.size * 2);
        canvas.drawCircle(Offset(p.x, p.y), p.size * 2, particlePaint);
        particlePaint.maskFilter = null;

        particlePaint.color = baseColor.withOpacity(clampedOpacity * 0.8);
        canvas.drawCircle(Offset(p.x, p.y), p.size * 0.5, particlePaint);
      }
    }
  }

  void _drawSnowflake(Canvas canvas, double radius, Paint paint) {
    for (int i = 0; i < 6; i++) {
      final double angle = i * pi / 3;
      final double endX = cos(angle) * radius;
      final double endY = sin(angle) * radius;
      paint.strokeWidth = 1.0;
      paint.style = PaintingStyle.stroke;
      canvas.drawLine(Offset.zero, Offset(endX, endY), paint);

      final double branchX = cos(angle) * radius * 0.5;
      final double branchY = sin(angle) * radius * 0.5;
      final double branchLen = radius * 0.3;
      final double branchAngle1 = angle + pi / 6;
      final double branchAngle2 = angle - pi / 6;
      canvas.drawLine(
        Offset(branchX, branchY),
        Offset(
          branchX + cos(branchAngle1) * branchLen,
          branchY + sin(branchAngle1) * branchLen,
        ),
        paint,
      );
      canvas.drawLine(
        Offset(branchX, branchY),
        Offset(
          branchX + cos(branchAngle2) * branchLen,
          branchY + sin(branchAngle2) * branchLen,
        ),
        paint,
      );
    }
    paint.style = PaintingStyle.fill;
  }

  void _paintLightningFlash(Canvas canvas, Size size) {
    final Paint flashPaint = Paint()
      ..color = Colors.white.withOpacity(lightningFlash * 0.3)
      ..style = PaintingStyle.fill;
    canvas.drawRect(Offset.zero & size, flashPaint);

    final Paint boltGlow = Paint()
      ..color = const Color(0xFF4FC3F7).withOpacity(lightningFlash * 0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 40);
    canvas.drawCircle(
      Offset(size.width * 0.5, size.height * 0.15),
      size.width * 0.4,
      boltGlow,
    );
  }

  Color _getParticleColor() {
    switch (condition) {
      case WeatherCondition.rainy:
      case WeatherCondition.heavyRain:
        return const Color(0xFF4FC3F7);
      case WeatherCondition.thunderstorm:
        return const Color(0xFF81D4FA);
      case WeatherCondition.snow:
      case WeatherCondition.heavySnow:
        return Colors.white;
      case WeatherCondition.fog:
      case WeatherCondition.haze:
        return Colors.white;
      case WeatherCondition.cloudy:
      case WeatherCondition.partlyCloudy:
        return const Color(0xFFB0BEC5);
      case WeatherCondition.windy:
        return const Color(0xFFB0BEC5);
      case WeatherCondition.sunny:
        return const Color(0xFFFFD54F);
      default:
        return const Color(0xFFFFD54F);
    }
  }

  @override
  bool shouldRepaint(covariant _WeatherPainter oldDelegate) => true;
}