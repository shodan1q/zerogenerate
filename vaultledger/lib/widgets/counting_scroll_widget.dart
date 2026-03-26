import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'package:vault_ledger/theme/app_theme.dart';

class CountingScrollWidget extends StatefulWidget {
  final double targetValue;
  final String currencySymbol;
  final TextStyle? textStyle;

  const CountingScrollWidget({
    Key? key,
    required this.targetValue,
    this.currencySymbol = '\$',
    this.textStyle,
  }) : super(key: key);

  @override
  State<CountingScrollWidget> createState() => _CountingScrollWidgetState();
}

class _CountingScrollWidgetState extends State<CountingScrollWidget>
    with TickerProviderStateMixin {
  late List<AnimationController> _controllers;
  late List<Animation<double>> _animations;
  String _targetString = '';

  @override
  void initState() {
    super.initState();
    _controllers = [];
    _animations = [];
    _buildAnimations();
  }

  @override
  void didUpdateWidget(CountingScrollWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetValue != widget.targetValue) {
      _disposeControllers();
      _buildAnimations();
    }
  }

  void _buildAnimations() {
    _targetString = widget.targetValue.toStringAsFixed(2);
    _controllers = [];
    _animations = [];

    for (int i = 0; i < _targetString.length; i++) {
      final controller = AnimationController(
        duration: const Duration(milliseconds: 1200),
        vsync: this,
      );
      final animation = CurvedAnimation(
        parent: controller,
        curve: Curves.easeOutCubic,
      );
      _controllers.add(controller);
      _animations.add(animation);

      Future.delayed(Duration(milliseconds: 60 * i), () {
        if (mounted) controller.forward();
      });
    }
  }

  void _disposeControllers() {
    for (final c in _controllers) {
      c.dispose();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final style = widget.textStyle ?? AppTextStyles.heroAmount;
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(widget.currencySymbol, style: style),
        for (int i = 0; i < _targetString.length; i++)
          _buildDigitLane(i, style),
      ],
    );
  }

  Widget _buildDigitLane(int index, TextStyle style) {
    final char = _targetString[index];
    if (char == '.' || char == ',') {
      return Text(char, style: style);
    }

    final digit = int.tryParse(char) ?? 0;

    if (index >= _animations.length) {
      return Text(char, style: style);
    }

    return AnimatedBuilder(
      animation: _animations[index],
      builder: (context, child) {
        final value = (_animations[index].value * digit).round();
        return SizedBox(
          width: style.fontSize != null ? style.fontSize! * 0.65 : 30,
          child: Text(
            '$value',
            style: style,
            textAlign: TextAlign.center,
          ),
        );
      },
    );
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