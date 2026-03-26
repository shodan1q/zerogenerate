import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../theme/app_theme.dart';
import '../models/transaction.dart';
import '../models/category.dart';
import '../providers/providers.dart';
import '../widgets/glass_card.dart';
import '../widgets/numeric_keypad.dart';
import '../widgets/gold_sparkle.dart';
import 'package:flutter/material.dart';
import 'package:vault_ledger/models/category.dart';
import 'package:vault_ledger/models/transaction.dart';
import 'package:vault_ledger/theme/app_theme.dart';
import 'package:vault_ledger/widgets/glass_card.dart';
import 'package:vault_ledger/widgets/gold_sparkle.dart';
import 'package:vault_ledger/widgets/numeric_keypad.dart';

class AddTransactionSheet extends ConsumerStatefulWidget {
  const AddTransactionSheet({Key? key}) : super(key: key);

  @override
  ConsumerState<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends ConsumerState<AddTransactionSheet>
    with SingleTickerProviderStateMixin {
  TransactionType _type = TransactionType.expense;
  String _selectedCategoryId = 'food';
  String _amountString = '0';
  String _note = '';
  DateTime _selectedDate = DateTime.now();
  late AnimationController _sheetController;
  late Animation<double> _sheetAnimation;

  @override
  void initState() {
    super.initState();
    _sheetController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _sheetAnimation = CurvedAnimation(
      parent: _sheetController,
      curve: Curves.easeOutBack,
    );
    _sheetController.forward();
  }

  @override
  void dispose() {
    _sheetController.dispose();
    super.dispose();
  }

  void _onDigitPressed(String digit) {
    setState(() {
      if (_amountString == '0' && digit != '.') {
        _amountString = digit;
      } else {
        if (digit == '.' && _amountString.contains('.')) return;
        if (_amountString.contains('.')) {
          final decimals = _amountString.split('.')[1];
          if (decimals.length >= 2) return;
        }
        _amountString += digit;
      }
    });
  }

  void _onDeletePressed() {
    setState(() {
      if (_amountString.length <= 1) {
        _amountString = '0';
      } else {
        _amountString = _amountString.substring(0, _amountString.length - 1);
      }
    });
  }

  void _onConfirmPressed() {
    final amount = double.tryParse(_amountString) ?? 0;
    if (amount <= 0) return;

    final tx = Transaction(
      id: const Uuid().v4(),
      amount: amount,
      type: _type,
      categoryId: _selectedCategoryId,
      note: _note,
      date: _selectedDate,
      createdAt: DateTime.now(),
    );

    ref.read(transactionsProvider.notifier).addTransaction(tx);

    final renderBox = context.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final center = renderBox.localToGlobal(
        Offset(renderBox.size.width / 2, renderBox.size.height / 2),
      );
      GoldSparkleOverlay.show(context, center);
    }

    Navigator.of(context).pop();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            useMaterial3: false,
            colorScheme: const ColorScheme.dark(
              primary: AppColors.accent,
              onPrimary: Colors.white,
              surface: AppColors.surfaceDark,
              onSurface: Colors.white,
            ),
            dialogBackgroundColor: AppColors.primary,
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final screenHeight = MediaQuery.of(context).size.height;

    return AnimatedBuilder(
      animation: _sheetAnimation,
      builder: (context, child) {
        return Container(
          height: screenHeight * 0.85 * _sheetAnimation.value,
          decoration: BoxDecoration(
            color: AppColors.primary.withOpacity(0.95),
            gradient: AppGradients.glassGradient,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: const Border(
              top: BorderSide(color: AppColors.glassBorder, width: 1),
              left: BorderSide(color: AppColors.glassBorder, width: 1),
              right: BorderSide(color: AppColors.glassBorder, width: 1),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withOpacity(0.15),
                blurRadius: 30,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Handle bar
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.textSecondary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Income / Expense toggle
                  _buildTypeToggle(),
                  const SizedBox(height: 20),

                  // Amount display with animated glow
                  _buildAmountDisplay(settings.currencySymbol),
                  const SizedBox(height: 20),

                  // Category grid
                  _buildCategoryGrid(settings.locale),
                  const SizedBox(height: 16),

                  // Note field
                  TextField(
                    onChanged: (v) => _note = v,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Note (optional)',
                      hintStyle: TextStyle(color: AppColors.textSecondary),
                      filled: true,
                      fillColor: const Color(0x0DFFFFFF),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.glassBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: AppColors.gold),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Date picker
                  GestureDetector(
                    onTap: _pickDate,
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Row(
                        children: [
                          const Icon(Icons.calendar_today, color: AppColors.gold, size: 20),
                          const SizedBox(width: 8),
                          Text(
                            '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                            style: AppTextStyles.bodyText,
                          ),
                          const Spacer(),
                          const Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 20),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Numeric keypad
                  NumericKeypad(
                    onDigitPressed: _onDigitPressed,
                    onDeletePressed: _onDeletePressed,
                    onConfirmPressed: _onConfirmPressed,
                  ),

                  SizedBox(height: MediaQuery.of(context).viewInsets.bottom),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAmountDisplay(String currencySymbol) {
    final amount = double.tryParse(_amountString) ?? 0;
    final isNonZero = amount > 0;
    final displayColor = _type == TransactionType.income
        ? AppColors.incomeGreen
        : AppColors.accent;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isNonZero ? displayColor.withOpacity(0.4) : AppColors.glassBorder,
          width: 1,
        ),
        color: isNonZero ? displayColor.withOpacity(0.05) : Colors.transparent,
      ),
      child: AnimatedDefaultTextStyle(
        duration: const Duration(milliseconds: 200),
        style: AppTextStyles.sheetAmount.copyWith(
          color: isNonZero ? displayColor : AppColors.gold,
        ),
        child: Text(
          '$currencySymbol$_amountString',
        ),
      ),
    );
  }

  Widget _buildTypeToggle() {
    return GlassCard(
      padding: const EdgeInsets.all(4),
      borderRadius: 12,
      child: Row(
        children: [
          Expanded(
            child: _TypeToggleButton(
              label: 'Income',
              isSelected: _type == TransactionType.income,
              selectedColor: AppColors.incomeGreen,
              onTap: () => setState(() => _type = TransactionType.income),
            ),
          ),
          Expanded(
            child: _TypeToggleButton(
              label: 'Expense',
              isSelected: _type == TransactionType.expense,
              selectedColor: AppColors.expenseRed,
              onTap: () => setState(() => _type = TransactionType.expense),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategoryGrid(String locale) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: DefaultCategories.all.length,
      itemBuilder: (context, index) {
        final cat = DefaultCategories.all[index];
        final isSelected = cat.id == _selectedCategoryId;
        return _CategoryGridItem(
          category: cat,
          isSelected: isSelected,
          locale: locale,
          onTap: () => setState(() => _selectedCategoryId = cat.id),
        );
      },
    );
  }
}

class _TypeToggleButton extends StatefulWidget {
  final String label;
  final bool isSelected;
  final Color selectedColor;
  final VoidCallback onTap;

  const _TypeToggleButton({
    Key? key,
    required this.label,
    required this.isSelected,
    required this.selectedColor,
    required this.onTap,
  }) : super(key: key);

  @override
  State<_TypeToggleButton> createState() => _TypeToggleButtonState();
}

class _TypeToggleButtonState extends State<_TypeToggleButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 100),
      vsync: this,
    );
    _scaleAnim = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        widget.onTap();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnim,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? widget.selectedColor.withOpacity(0.3)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: widget.isSelected
                ? [
                    BoxShadow(
                      color: widget.selectedColor.withOpacity(0.2),
                      blurRadius: 8,
                      spreadRadius: 0,
                    ),
                  ]
                : [],
          ),
          alignment: Alignment.center,
          child: Text(
            widget.label,
            style: TextStyle(
              color: widget.isSelected
                  ? widget.selectedColor
                  : AppColors.textSecondary,
              fontWeight: FontWeight.w600,
              fontSize: 15,
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryGridItem extends StatefulWidget {
  final Category category;
  final bool isSelected;
  final String locale;
  final VoidCallback onTap;

  const _CategoryGridItem({
    Key? key,
    required this.category,
    required this.isSelected,
    required this.locale,
    required this.onTap,
  }) : super(key: key);

  @override
  State<_CategoryGridItem> createState() => _CategoryGridItemState();
}

class _CategoryGridItemState extends State<_CategoryGridItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 150),
      vsync: this,
    );
    _bounceAnimation = Tween<double>(begin: 1.0, end: 0.85).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );
  }

  @override
  void didUpdateWidget(_CategoryGridItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isSelected && widget.isSelected) {
      _bounceController.forward().then((_) {
        if (mounted) _bounceController.reverse();
      });
    }
  }

  @override
  void dispose() {
    _bounceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: ScaleTransition(
        scale: _bounceAnimation,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.isSelected
                      ? AppColors.gold
                      : AppColors.glassBorder,
                  width: widget.isSelected ? 2 : 1,
                ),
                color: widget.isSelected
                    ? widget.category.color.withOpacity(0.2)
                    : Colors.transparent,
                boxShadow: widget.isSelected
                    ? [
                        BoxShadow(
                          color: widget.category.color.withOpacity(0.3),
                          blurRadius: 10,
                          spreadRadius: 0,
                        ),
                      ]
                    : [],
              ),
              child: Icon(
                widget.category.icon,
                color: widget.category.color,
                size: 24,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.locale == 'zh'
                  ? widget.category.nameZh
                  : widget.category.nameEn,
              style: AppTextStyles.chipLabel.copyWith(
                fontSize: 10,
                color: widget.isSelected
                    ? AppColors.gold
                    : AppColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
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