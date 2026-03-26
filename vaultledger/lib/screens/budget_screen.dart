import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import '../theme/app_theme.dart';
import '../providers/providers.dart';
import '../models/budget.dart';
import '../models/category.dart';
import '../widgets/glass_card.dart';
import 'package:flutter/material.dart';
import 'package:vault_ledger/models/category.dart';
import 'package:vault_ledger/theme/app_theme.dart';
import 'package:vault_ledger/widgets/glass_card.dart';

class BudgetScreen extends ConsumerStatefulWidget {
  const BudgetScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends ConsumerState<BudgetScreen>
    with SingleTickerProviderStateMixin {
  late String _currentMonthKey;
  late AnimationController _entranceController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _currentMonthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';

    _entranceController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOut,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutCubic,
    ));

    _entranceController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(budgetProvider.notifier).loadBudgets(_currentMonthKey);
    });
  }

  @override
  void dispose() {
    _entranceController.dispose();
    super.dispose();
  }

  void _changeMonth(int delta) {
    final parts = _currentMonthKey.split('-');
    var year = int.parse(parts[0]);
    var month = int.parse(parts[1]) + delta;
    if (month > 12) {
      month = 1;
      year++;
    } else if (month < 1) {
      month = 12;
      year--;
    }
    setState(() {
      _currentMonthKey = '$year-${month.toString().padLeft(2, '0')}';
    });
    ref.read(budgetProvider.notifier).loadBudgets(_currentMonthKey);
  }

  void _showAddBudgetSheet() {
    final budgetsAsync = ref.read(budgetProvider);
    final existingIds = budgetsAsync.when(
      data: (budgets) => budgets.map((b) => b.categoryId).toList(),
      loading: () => <String>[],
      error: (_, __) => <String>[],
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddBudgetSheet(
        monthKey: _currentMonthKey,
        existingCategoryIds: existingIds,
      ),
    );
  }

  void _showEditBudgetDialog(Budget budget) {
    final controller = TextEditingController(text: budget.limitAmount.toStringAsFixed(2));
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surfaceDark,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: AppColors.glassBorder, width: 1),
        ),
        title: const Text('Edit Budget', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600)),
        content: TextField(
          controller: controller,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          style: const TextStyle(color: Colors.white),
          cursorColor: AppColors.gold,
          decoration: InputDecoration(
            labelText: 'Limit Amount',
            labelStyle: const TextStyle(color: AppColors.textSecondary),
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
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel', style: TextStyle(color: AppColors.textSecondary)),
          ),
          TextButton(
            onPressed: () {
              final amount = double.tryParse(controller.text);
              if (amount != null && amount > 0) {
                ref.read(budgetProvider.notifier).updateBudget(
                  budget.copyWith(limitAmount: amount),
                );
              }
              Navigator.pop(dialogContext);
            },
            child: const Text('Save', style: TextStyle(color: AppColors.gold)),
          ),
          TextButton(
            onPressed: () {
              ref.read(budgetProvider.notifier).removeBudget(budget.id, _currentMonthKey);
              Navigator.pop(dialogContext);
            },
            child: const Text('Delete', style: TextStyle(color: AppColors.expenseRed)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final budgetsAsync = ref.watch(budgetProvider);
    final breakdownKey = '$_currentMonthKey|expense';
    final breakdownAsync = ref.watch(categoryBreakdownProvider(breakdownKey));
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.backgroundGradient),
        child: SafeArea(
          child: FadeTransition(
            opacity: _fadeAnimation,
            child: SlideTransition(
              position: _slideAnimation,
              child: Column(
                children: [
                  // Header with month navigation
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        IconButton(
                          onPressed: () => _changeMonth(-1),
                          icon: const Icon(Icons.chevron_left, color: Colors.white),
                        ),
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 300),
                          transitionBuilder: (child, animation) {
                            return FadeTransition(
                              opacity: animation,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.3),
                                  end: Offset.zero,
                                ).animate(animation),
                                child: child,
                              ),
                            );
                          },
                          child: Text(
                            _currentMonthKey,
                            key: ValueKey(_currentMonthKey),
                            style: AppTextStyles.sectionTitle,
                          ),
                        ),
                        IconButton(
                          onPressed: () => _changeMonth(1),
                          icon: const Icon(Icons.chevron_right, color: Colors.white),
                        ),
                      ],
                    ),
                  ),

                  // Summary card
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildSummaryCard(budgetsAsync, breakdownAsync, settings),
                  ),
                  const SizedBox(height: 16),

                  // Budget list
                  Expanded(
                    child: budgetsAsync.when(
                      data: (budgets) {
                        if (budgets.isEmpty) {
                          return _buildEmptyState();
                        }
                        return breakdownAsync.when(
                          data: (breakdown) {
                            return ListView.builder(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              itemCount: budgets.length,
                              itemBuilder: (context, index) {
                                final budget = budgets[index];
                                final cat = DefaultCategories.findById(budget.categoryId);
                                final spent = breakdown[budget.categoryId] ?? 0.0;
                                final progress = budget.limitAmount > 0
                                    ? (spent / budget.limitAmount).clamp(0.0, 1.5)
                                    : 0.0;
                                Color progressColor;
                                if (progress < 0.7) {
                                  progressColor = AppColors.incomeGreen;
                                } else if (progress < 1.0) {
                                  progressColor = AppColors.budgetAmber;
                                } else {
                                  progressColor = AppColors.expenseRed;
                                }

                                return _BudgetListItem(
                                  budget: budget,
                                  category: cat,
                                  spent: spent,
                                  progress: progress,
                                  progressColor: progressColor,
                                  currencySymbol: settings.currencySymbol,
                                  locale: settings.locale,
                                  index: index,
                                  onTap: () => _showEditBudgetDialog(budget),
                                );
                              },
                            );
                          },
                          loading: () => const Center(child: CircularProgressIndicator()),
                          error: (e, s) => Center(child: Text('Error: $e')),
                        );
                      },
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (e, s) => Center(child: Text('Error: $e')),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      floatingActionButton: _AnimatedFab(
        onPressed: _showAddBudgetSheet,
      ),
    );
  }

  Widget _buildSummaryCard(
    AsyncValue<List<Budget>> budgetsAsync,
    AsyncValue<Map<String, double>> breakdownAsync,
    dynamic settings,
  ) {
    return GlassCard(
      child: budgetsAsync.when(
        data: (budgets) {
          if (budgets.isEmpty) {
            return const SizedBox(
              height: 60,
              child: Center(
                child: Text('Set budgets to track spending', style: AppTextStyles.bodyText),
              ),
            );
          }
          return breakdownAsync.when(
            data: (breakdown) {
              double totalBudget = 0;
              double totalSpent = 0;
              for (final b in budgets) {
                totalBudget += b.limitAmount;
                totalSpent += breakdown[b.categoryId] ?? 0.0;
              }
              final overallProgress = totalBudget > 0
                  ? (totalSpent / totalBudget).clamp(0.0, 1.5)
                  : 0.0;
              Color overallColor;
              if (overallProgress < 0.7) {
                overallColor = AppColors.incomeGreen;
              } else if (overallProgress < 1.0) {
                overallColor = AppColors.budgetAmber;
              } else {
                overallColor = AppColors.expenseRed;
              }

              return Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Total Budget',
                            style: AppTextStyles.bodyText,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${settings.currencySymbol}${totalSpent.toStringAsFixed(0)} / ${settings.currencySymbol}${totalBudget.toStringAsFixed(0)}',
                            style: AppTextStyles.goldLabel,
                          ),
                        ],
                      ),
                      _CircularBudgetIndicator(
                        progress: overallProgress.clamp(0.0, 1.0).toDouble(),
                        color: overallColor,
                        percentage: '${(overallProgress * 100).toStringAsFixed(0)}%',
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: _AnimatedProgressBar(
                      value: overallProgress.clamp(0.0, 1.0).toDouble(),
                      color: overallColor,
                    ),
                  ),
                ],
              );
            },
            loading: () => const SizedBox(
              height: 60,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, s) => Text('Error: $e'),
          );
        },
        loading: () => const SizedBox(
          height: 60,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, s) => Text('Error: $e'),
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.account_balance_wallet_outlined,
            color: AppColors.textSecondary.withOpacity(0.5),
            size: 64,
          ),
          const SizedBox(height: 16),
          const Text('No budgets set', style: AppTextStyles.bodyText),
          const SizedBox(height: 8),
          Text(
            'Tap + to add a budget',
            style: AppTextStyles.bodyText.copyWith(fontSize: 12),
          ),
        ],
      ),
    );
  }
}

class _CircularBudgetIndicator extends StatefulWidget {
  final double progress;
  final Color color;
  final String percentage;

  const _CircularBudgetIndicator({
    Key? key,
    required this.progress,
    required this.color,
    required this.percentage,
  }) : super(key: key);

  @override
  State<_CircularBudgetIndicator> createState() => _CircularBudgetIndicatorState();
}

class _CircularBudgetIndicatorState extends State<_CircularBudgetIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(_CircularBudgetIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.progress != widget.progress) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return SizedBox(
          width: 52,
          height: 52,
          child: Stack(
            alignment: Alignment.center,
            children: [
              CircularProgressIndicator(
                value: widget.progress * _animation.value,
                strokeWidth: 4,
                backgroundColor: AppColors.glassBorder,
                valueColor: AlwaysStoppedAnimation<Color>(widget.color),
              ),
              Text(
                widget.percentage,
                style: TextStyle(
                  color: widget.color,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnimatedProgressBar extends StatefulWidget {
  final double value;
  final Color color;

  const _AnimatedProgressBar({
    Key? key,
    required this.value,
    required this.color,
  }) : super(key: key);

  @override
  State<_AnimatedProgressBar> createState() => _AnimatedProgressBarState();
}

class _AnimatedProgressBarState extends State<_AnimatedProgressBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _animation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
    _controller.forward();
  }

  @override
  void didUpdateWidget(_AnimatedProgressBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return LinearProgressIndicator(
          value: widget.value * _animation.value,
          backgroundColor: AppColors.glassBorder,
          valueColor: AlwaysStoppedAnimation<Color>(widget.color),
          minHeight: 6,
        );
      },
    );
  }
}

class _BudgetListItem extends StatefulWidget {
  final Budget budget;
  final Category category;
  final double spent;
  final double progress;
  final Color progressColor;
  final String currencySymbol;
  final String locale;
  final int index;
  final VoidCallback onTap;

  const _BudgetListItem({
    Key? key,
    required this.budget,
    required this.category,
    required this.spent,
    required this.progress,
    required this.progressColor,
    required this.currencySymbol,
    required this.locale,
    required this.index,
    required this.onTap,
  }) : super(key: key);

  @override
  State<_BudgetListItem> createState() => _BudgetListItemState();
}

class _BudgetListItemState extends State<_BudgetListItem>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;
  bool _isPressed = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _fadeAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0.15, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));

    Future.delayed(Duration(milliseconds: 80 * widget.index), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = widget.budget.limitAmount - widget.spent;
    final isExceeded = remaining < 0;

    return FadeTransition(
      opacity: _fadeAnim,
      child: SlideTransition(
        position: _slideAnim,
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GestureDetector(
            onTapDown: (_) => setState(() => _isPressed = true),
            onTapUp: (_) {
              setState(() => _isPressed = false);
              HapticFeedback.lightImpact();
              widget.onTap();
            },
            onTapCancel: () => setState(() => _isPressed = false),
            child: AnimatedScale(
              scale: _isPressed ? 0.97 : 1.0,
              duration: const Duration(milliseconds: 100),
              child: GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: widget.category.color.withOpacity(0.15),
                            border: Border.all(
                              color: widget.category.color.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Icon(widget.category.icon, color: widget.category.color, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.locale == 'zh' ? widget.category.nameZh : widget.category.nameEn,
                                style: AppTextStyles.chipLabel.copyWith(fontSize: 14),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${widget.currencySymbol}${widget.spent.toStringAsFixed(0)} / ${widget.currencySymbol}${widget.budget.limitAmount.toStringAsFixed(0)}',
                                style: AppTextStyles.bodyText.copyWith(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              isExceeded ? 'Exceeded' : 'Remaining',
                              style: AppTextStyles.bodyText.copyWith(fontSize: 10),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${widget.currencySymbol}${remaining.abs().toStringAsFixed(0)}',
                              style: TextStyle(
                                color: isExceeded ? AppColors.expenseRed : AppColors.incomeGreen,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: _AnimatedProgressBar(
                        value: widget.progress.clamp(0.0, 1.0).toDouble(),
                        color: widget.progressColor,
                      ),
                    ),
                    if (isExceeded) ...[
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppColors.expenseRed.withOpacity(0.15),
                          borderRadius: BorderRadius.circular(6),
                          border: Border.all(
                            color: AppColors.expenseRed.withOpacity(0.3),
                            width: 0.5,
                          ),
                        ),
                        child: Text(
                          'Over budget by ${widget.currencySymbol}${(widget.spent - widget.budget.limitAmount).toStringAsFixed(0)}',
                          style: const TextStyle(
                            color: AppColors.expenseRed,
                            fontSize: 11,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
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
  }
}

class _AnimatedFab extends StatefulWidget {
  final VoidCallback onPressed;

  const _AnimatedFab({
    Key? key,
    required this.onPressed,
  }) : super(key: key);

  @override
  State<_AnimatedFab> createState() => _AnimatedFabState();
}

class _AnimatedFabState extends State<_AnimatedFab>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _scaleAnim,
      child: FloatingActionButton(
        onPressed: () {
          HapticFeedback.lightImpact();
          widget.onPressed();
        },
        backgroundColor: AppColors.accent,
        child: const Icon(Icons.add, size: 28, color: Colors.white),
      ),
    );
  }
}

class _AddBudgetSheet extends ConsumerStatefulWidget {
  final String monthKey;
  final List<String> existingCategoryIds;

  const _AddBudgetSheet({
    Key? key,
    required this.monthKey,
    required this.existingCategoryIds,
  }) : super(key: key);

  @override
  ConsumerState<_AddBudgetSheet> createState() => _AddBudgetSheetState();
}

class _AddBudgetSheetState extends ConsumerState<_AddBudgetSheet>
    with SingleTickerProviderStateMixin {
  String? _selectedCategoryId;
  final _amountController = TextEditingController();
  late AnimationController _sheetController;
  late Animation<double> _sheetAnimation;

  @override
  void initState() {
    super.initState();
    _sheetController = AnimationController(
      duration: const Duration(milliseconds: 400),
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
    _amountController.dispose();
    _sheetController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final availableCategories = DefaultCategories.all
        .where((c) => !widget.existingCategoryIds.contains(c.id))
        .toList();

    return AnimatedBuilder(
      animation: _sheetAnimation,
      builder: (context, child) {
        return Container(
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
                color: AppColors.accent.withOpacity(0.1),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Padding(
            padding: EdgeInsets.only(
              left: 20,
              right: 20,
              top: 20,
              bottom: MediaQuery.of(context).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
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
                const Text('Add Budget', style: AppTextStyles.sectionTitle),
                const SizedBox(height: 20),

                // Category selector as grid
                _buildCategorySelector(availableCategories, settings.locale),
                const SizedBox(height: 20),

                // Amount input
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                  cursorColor: AppColors.gold,
                  decoration: InputDecoration(
                    labelText: 'Budget Limit',
                    labelStyle: const TextStyle(color: AppColors.textSecondary),
                    prefixText: settings.currencySymbol,
                    prefixStyle: const TextStyle(color: AppColors.gold, fontSize: 18),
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
                const SizedBox(height: 20),

                // Confirm button
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: _ConfirmBudgetButton(
                    onPressed: () {
                      if (_selectedCategoryId == null) return;
                      final amount = double.tryParse(_amountController.text);
                      if (amount == null || amount <= 0) return;
                      ref.read(budgetProvider.notifier).addBudget(
                        Budget(
                          id: const Uuid().v4(),
                          categoryId: _selectedCategoryId!,
                          monthKey: widget.monthKey,
                          limitAmount: amount,
                        ),
                      );
                      Navigator.pop(context);
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCategorySelector(List<Category> categories, String locale) {
    if (categories.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Text(
          'All categories have budgets',
          style: AppTextStyles.bodyText,
        ),
      );
    }

    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: categories.length,
        itemBuilder: (context, index) {
          final cat = categories[index];
          final isSelected = cat.id == _selectedCategoryId;
          return GestureDetector(
            onTap: () {
              HapticFeedback.lightImpact();
              setState(() => _selectedCategoryId = cat.id);
            },
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected ? AppColors.gold : AppColors.glassBorder,
                        width: isSelected ? 2 : 1,
                      ),
                      color: isSelected ? cat.color.withOpacity(0.2) : Colors.transparent,
                      boxShadow: isSelected
                          ? [
                              BoxShadow(
                                color: cat.color.withOpacity(0.3),
                                blurRadius: 8,
                              ),
                            ]
                          : [],
                    ),
                    child: Icon(cat.icon, color: cat.color, size: 24),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    locale == 'zh' ? cat.nameZh : cat.nameEn,
                    style: AppTextStyles.chipLabel.copyWith(
                      fontSize: 10,
                      color: isSelected ? AppColors.gold : AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ConfirmBudgetButton extends StatefulWidget {
  final VoidCallback onPressed;

  const _ConfirmBudgetButton({
    Key? key,
    required this.onPressed,
  }) : super(key: key);

  @override
  State<_ConfirmBudgetButton> createState() => _ConfirmBudgetButtonState();
}

class _ConfirmBudgetButtonState extends State<_ConfirmBudgetButton>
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
        HapticFeedback.mediumImpact();
        widget.onPressed();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnim,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                AppColors.accent,
                Color(0xFFFF6B81),
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.accent.withOpacity(0.4),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: const Text(
            'Add Budget',
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.5,
            ),
          ),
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