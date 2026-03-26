import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import '../theme/app_theme.dart';
import '../providers/providers.dart';
import '../models/category.dart';
import '../widgets/glass_card.dart';
import 'package:vault_ledger/models/category.dart';
import 'package:vault_ledger/theme/app_theme.dart';
import 'package:vault_ledger/widgets/glass_card.dart';

class StatisticsScreen extends ConsumerStatefulWidget {
  final String? initialTab;

  const StatisticsScreen({Key? key, this.initialTab}) : super(key: key);

  @override
  ConsumerState<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends ConsumerState<StatisticsScreen>
    with SingleTickerProviderStateMixin {
  late String _selectedTab;
  late String _currentMonthKey;
  int? _touchedPieIndex;

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialTab ?? 'expense';
    final now = DateTime.now();
    _currentMonthKey = '${now.year}-${now.month.toString().padLeft(2, '0')}';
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
  }

  @override
  Widget build(BuildContext context) {
    final breakdownKey = '$_currentMonthKey|$_selectedTab';
    final breakdownAsync = ref.watch(categoryBreakdownProvider(breakdownKey));
    final last6Async = ref.watch(last6MonthsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 16),

              // Month selector
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    onPressed: () => _changeMonth(-1),
                    icon: const Icon(Icons.chevron_left, color: Colors.white),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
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
              const SizedBox(height: 12),

              // Tab toggle
              _buildTabToggle(),
              const SizedBox(height: 20),

              // Bar chart (6-month)
              SizedBox(
                height: 180,
                child: last6Async.when(
                  data: (data) => _buildBarChart(data),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, s) => Center(child: Text('Error: $e')),
                ),
              ),
              const SizedBox(height: 20),

              // Pie chart
              Expanded(
                child: breakdownAsync.when(
                  data: (breakdown) => _buildPieSection(breakdown),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, s) => Center(child: Text('Error: $e')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabToggle() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 40),
      child: GlassCard(
        padding: const EdgeInsets.all(4),
        borderRadius: 12,
        child: Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedTab = 'income'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _selectedTab == 'income' ? AppColors.incomeGreen.withOpacity(0.3) : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Income',
                    style: TextStyle(
                      color: _selectedTab == 'income' ? AppColors.incomeGreen : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: () => setState(() => _selectedTab = 'expense'),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: _selectedTab == 'expense' ? AppColors.expenseRed.withOpacity(0.3) : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Expense',
                    style: TextStyle(
                      color: _selectedTab == 'expense' ? AppColors.expenseRed : AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBarChart(List<Map<String, double>> data) {
    final isIncome = _selectedTab == 'income';
    final color = isIncome ? AppColors.incomeGreen : AppColors.expenseRed;
    final now = DateTime.now();

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: data.fold<double>(0, (prev, m) {
            final val = m[_selectedTab] ?? 0;
            return val > prev ? val : prev;
          }) * 1.2,
          barGroups: List.generate(data.length, (i) {
            final val = data[i][_selectedTab] ?? 0;
            return BarChartGroupData(
              x: i,
              barRods: [
                BarChartRodData(
                  toY: val,
                  color: color,
                  width: 16,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                ),
              ],
            );
          }),
          titlesData: FlTitlesData(
            leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  final monthIndex = now.month - 5 + value.toInt();
                  final month = ((monthIndex - 1) % 12) + 1;
                  return Text(
                    '$month',
                    style: AppTextStyles.chipLabel,
                  );
                },
              ),
            ),
          ),
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  rod.toY.toStringAsFixed(0),
                  const TextStyle(color: AppColors.gold, fontSize: 12),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPieSection(Map<String, double> breakdown) {
    if (breakdown.isEmpty) {
      return const Center(
        child: Text('No data for this period', style: AppTextStyles.bodyText),
      );
    }
    final total = breakdown.values.fold<double>(0, (a, b) => a + b);
    final entries = breakdown.entries.toList();

    return Column(
      children: [
        SizedBox(
          height: 180,
          child: PieChart(
            PieChartData(
              pieTouchData: PieTouchData(
                touchCallback: (event, response) {
                  setState(() {
                    if (response == null || response.touchedSection == null) {
                      _touchedPieIndex = -1;
                    } else {
                      _touchedPieIndex = response.touchedSection!.touchedSectionIndex;
                    }
                  });
                },
              ),
              sections: List.generate(entries.length, (i) {
                final isTouched = i == _touchedPieIndex;
                final cat = DefaultCategories.findById(entries[i].key);
                return PieChartSectionData(
                  value: entries[i].value,
                  color: cat.color,
                  radius: isTouched ? 60 : 50,
                  title: '${(entries[i].value / total * 100).toStringAsFixed(0)}%',
                  titleStyle: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                );
              }),
              centerSpaceRadius: 40,
              sectionsSpace: 2,
            ),
          ),
        ),
        const SizedBox(height: 12),
        // Legend
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: entries.length,
            itemBuilder: (context, index) {
              final cat = DefaultCategories.findById(entries[index].key);
              final settings = ref.watch(settingsProvider);
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  children: [
                    Container(width: 12, height: 12, decoration: BoxDecoration(color: cat.color, shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text(settings.locale == 'zh' ? cat.nameZh : cat.nameEn, style: AppTextStyles.chipLabel),
                    const Spacer(),
                    Text('${settings.currencySymbol}${entries[index].value.toStringAsFixed(2)}', style: AppTextStyles.goldLabel),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}