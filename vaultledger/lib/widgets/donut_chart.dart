import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'dart:math';
import 'package:vault_ledger/theme/app_theme.dart';

class DonutChart extends StatefulWidget {
  final double incomeTotal;
  final double expenseTotal;
  final VoidCallback? onIncomeTap;
  final VoidCallback? onExpenseTap;

  const DonutChart({
    Key? key,
    required this.incomeTotal,
    required this.expenseTotal,
    this.onIncomeTap,
    this.onExpenseTap,
  }) : super(key: key);

  @override
  State<DonutChart> createState() => _DonutChartState();
}

class _DonutChartState extends State<DonutChart>
    with TickerProviderStateMixin {
  late AnimationController _incomeController;
  late AnimationController _expenseController;
  late Animation<double> _incomeSweep;
  late Animation<double> _expenseSweep;
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  bool _incomeHovered = false;
  bool _expenseHovered = false;

  @override
  void initState() {
    super.initState();
    _incomeController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _expenseController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _incomeSweep = CurvedAnimation(
      parent: _incomeController,
      curve: Curves.easeOutCubic,
    );
    _expenseSweep = CurvedAnimation(
      parent: _expenseController,
      curve: Curves.easeOutCubic,
    );

    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _pulseController.repeat(reverse: true);

    _incomeController.forward();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _expenseController.forward();
    });
  }

  @override
  void didUpdateWidget(DonutChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.incomeTotal != widget.incomeTotal ||
        oldWidget.expenseTotal != widget.expenseTotal) {
      _incomeController.reset();
      _expenseController.reset();
      _incomeController.forward();
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) _expenseController.forward();
      });
    }
  }

  @override
  void dispose() {
    _incomeController.dispose();
    _expenseController.dispose();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.incomeTotal + widget.expenseTotal;
    final hasData = total > 0;

    return SizedBox(
      width: 220,
      height: 220,
      child: GestureDetector(
        onTapUp: (details) {
          _handleTap(details.localPosition, context);
        },
        child: AnimatedBuilder(
          animation: _incomeSweep,
          builder: (context, child) {
            return AnimatedBuilder(
              animation: _expenseSweep,
              builder: (context, child) {
                return AnimatedBuilder(
                  animation: _pulseAnimation,
                  builder: (context, child) {
                    return CustomPaint(
                      size: const Size(220, 220),
                      painter: _DonutPainter(
                        incomeTotal: widget.incomeTotal,
                        expenseTotal: widget.expenseTotal,
                        incomeProgress: _incomeSweep.value,
                        expenseProgress: _expenseSweep.value,
                        pulseValue: _pulseAnimation.value,
                        incomeHovered: _incomeHovered,
                        expenseHovered: _expenseHovered,
                        hasData: hasData,
                      ),
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  void _handleTap(Offset position, BuildContext context) {
    final center = const Offset(110, 110);
    final delta = position - center;
    final distance = delta.distance;

    if (distance > 65 && distance < 100) {
      setState(() {
        _incomeHovered = true;
        _expenseHovered = false;
      });
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          setState(() => _incomeHovered = false);
        }
      });
      widget.onIncomeTap?.call();
    } else if (distance > 30 && distance < 65) {
      setState(() {
        _expenseHovered = true;
        _incomeHovered = false;
      });
      Future.delayed(const Duration(milliseconds: 300), () {
        if (mounted) {
          setState(() => _expenseHovered = false);
        }
      });
      widget.onExpenseTap?.call();
    }
  }
}

class _DonutPainter extends CustomPainter {
  final double incomeTotal;
  final double expenseTotal;
  final double incomeProgress;
  final double expenseProgress;
  final double pulseValue;
  final bool incomeHovered;
  final bool expenseHovered;
  final bool hasData;

  _DonutPainter({
    required this.incomeTotal,
    required this.expenseTotal,
    required this.incomeProgress,
    required this.expenseProgress,
    required this.pulseValue,
    required this.incomeHovered,
    required this.expenseHovered,
    required this.hasData,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    // Draw background rings
    final bgPaint = Paint()
      ..color = const Color(0x11FFFFFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 10.0;

    final outerRadius = 90.0;
    final innerRadius = 58.0;

    canvas.drawCircle(center, outerRadius, bgPaint);
    canvas.drawCircle(center, innerRadius, bgPaint);

    if (!hasData) {
      // Draw subtle pulsing empty state
      final emptyPaint = Paint()
        ..color = Color.lerp(
          const Color(0x22FFFFFF),
          const Color(0x44FFFFFF),
          pulseValue,
        )!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;

      canvas.drawCircle(center, outerRadius, emptyPaint);
      canvas.drawCircle(center, innerRadius, emptyPaint);

      // Draw center text hint
      final textPainter = TextPainter(
        text: const TextSpan(
          text: 'No Data',
          style: TextStyle(
            color: Color(0x66FFFFFF),
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(
        canvas,
        Offset(
          center.dx - textPainter.width / 2,
          center.dy - textPainter.height / 2,
        ),
      );
      return;
    }

    final total = incomeTotal + expenseTotal;

    // Income arc (outer ring) with gradient and glow
    final incomeStrokeWidth = incomeHovered ? 14.0 : 10.0;
    final incomePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = incomeStrokeWidth
      ..strokeCap = StrokeCap.round;

    final incomeGradient = SweepGradient(
      startAngle: -pi / 2,
      endAngle: 3 * pi / 2,
      colors: const [
        Color(0xFF00E676),
        Color(0xFF69F0AE),
        Color(0xFF00E676),
      ],
      stops: const [0.0, 0.5, 1.0],
    );
    final outerRect = Rect.fromCircle(center: center, radius: outerRadius);
    incomePaint.shader = incomeGradient.createShader(outerRect);

    final incomeFraction = incomeTotal / total;
    final incomeSweepAngle = incomeFraction * 2 * pi * incomeProgress;

    if (incomeSweepAngle > 0.01) {
      canvas.drawArc(outerRect, -pi / 2, incomeSweepAngle, false, incomePaint);
    }

    // Income glow
    if (incomeProgress > 0.5) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = incomeStrokeWidth + 6.0
        ..strokeCap = StrokeCap.round
        ..color = AppColors.incomeGreen.withOpacity(0.15 + pulseValue * 0.1)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      if (incomeSweepAngle > 0.01) {
        canvas.drawArc(outerRect, -pi / 2, incomeSweepAngle, false, glowPaint);
      }
    }

    // Expense arc (inner ring) with gradient and glow
    final expenseStrokeWidth = expenseHovered ? 14.0 : 10.0;
    final expensePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = expenseStrokeWidth
      ..strokeCap = StrokeCap.round;

    final expenseGradient = SweepGradient(
      startAngle: -pi / 2,
      endAngle: 3 * pi / 2,
      colors: const [
        Color(0xFFFF5252),
        Color(0xFFFF8A80),
        Color(0xFFFF5252),
      ],
      stops: const [0.0, 0.5, 1.0],
    );
    final innerRect = Rect.fromCircle(center: center, radius: innerRadius);
    expensePaint.shader = expenseGradient.createShader(innerRect);

    final expenseFraction = expenseTotal / total;
    final expenseSweepAngle = expenseFraction * 2 * pi * expenseProgress;

    if (expenseSweepAngle > 0.01) {
      canvas.drawArc(innerRect, -pi / 2, expenseSweepAngle, false, expensePaint);
    }

    // Expense glow
    if (expenseProgress > 0.5) {
      final glowPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = expenseStrokeWidth + 6.0
        ..strokeCap = StrokeCap.round
        ..color = AppColors.expenseRed.withOpacity(0.15 + pulseValue * 0.1)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);

      if (expenseSweepAngle > 0.01) {
        canvas.drawArc(innerRect, -pi / 2, expenseSweepAngle, false, glowPaint);
      }
    }

    // Endpoint dots for income arc
    if (incomeProgress > 0.1 && incomeSweepAngle > 0.01) {
      final endAngle = -pi / 2 + incomeSweepAngle;
      final dotX = center.dx + outerRadius * cos(endAngle);
      final dotY = center.dy + outerRadius * sin(endAngle);
      final dotPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(dotX, dotY), 4.0, dotPaint);

      final dotGlow = Paint()
        ..color = AppColors.incomeGreen.withOpacity(0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(dotX, dotY), 6.0, dotGlow);
    }

    // Endpoint dots for expense arc
    if (expenseProgress > 0.1 && expenseSweepAngle > 0.01) {
      final endAngle = -pi / 2 + expenseSweepAngle;
      final dotX = center.dx + innerRadius * cos(endAngle);
      final dotY = center.dy + innerRadius * sin(endAngle);
      final dotPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(dotX, dotY), 4.0, dotPaint);

      final dotGlow = Paint()
        ..color = AppColors.expenseRed.withOpacity(0.4)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
      canvas.drawCircle(Offset(dotX, dotY), 6.0, dotGlow);
    }

    // Center balance indicator
    final balance = incomeTotal - expenseTotal;
    final isPositive = balance >= 0;
    final centerGlow = Paint()
      ..color = (isPositive ? AppColors.incomeGreen : AppColors.expenseRed)
          .withOpacity(0.08 + pulseValue * 0.06)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 16);
    canvas.drawCircle(center, 28, centerGlow);

    final centerDot = Paint()
      ..color = (isPositive ? AppColors.incomeGreen : AppColors.expenseRed)
          .withOpacity(0.3 + pulseValue * 0.2)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(center, 4, centerDot);
  }

  @override
  bool shouldRepaint(_DonutPainter oldDelegate) {
    return oldDelegate.incomeProgress != incomeProgress ||
        oldDelegate.expenseProgress != expenseProgress ||
        oldDelegate.incomeTotal != incomeTotal ||
        oldDelegate.expenseTotal != expenseTotal ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.incomeHovered != incomeHovered ||
        oldDelegate.expenseHovered != expenseHovered ||
        oldDelegate.hasData != hasData;
  }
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