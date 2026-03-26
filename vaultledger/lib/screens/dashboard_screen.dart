import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../theme/app_theme.dart';
import '../providers/providers.dart';
import '../models/transaction.dart' as app;
import '../models/category.dart';
import '../widgets/glass_card.dart';
import '../widgets/counting_scroll_widget.dart';
import '../widgets/donut_chart.dart';
import '../services/admob_service.dart';
import 'add_transaction_sheet.dart';
import 'package:vault_ledger/models/category.dart';
import 'package:vault_ledger/models/transaction.dart';
import 'package:vault_ledger/screens/add_transaction_sheet.dart';
import 'package:vault_ledger/services/admob_service.dart';
import 'package:vault_ledger/theme/app_theme.dart';
import 'package:vault_ledger/widgets/counting_scroll_widget.dart';
import 'package:vault_ledger/widgets/donut_chart.dart';
import 'package:vault_ledger/widgets/glass_card.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  BannerAd? _bannerAd;
  bool _isBannerAdLoaded = false;
  Timer? _adRefreshTimer;

  @override
  void initState() {
    super.initState();
    _loadBannerAd();
    _adRefreshTimer = Timer.periodic(const Duration(seconds: 60), (_) {
      _loadBannerAd();
    });
  }

  void _loadBannerAd() {
    _bannerAd?.dispose();
    _bannerAd = AdMobService.createBannerAd(
      onAdLoaded: (ad) {
        if (mounted) setState(() => _isBannerAdLoaded = true);
      },
      onAdFailedToLoad: (ad, error) {
        ad.dispose();
        if (mounted) setState(() => _isBannerAdLoaded = false);
      },
    );
    _bannerAd!.load();
  }

  @override
  void dispose() {
    _adRefreshTimer?.cancel();
    _bannerAd?.dispose();
    super.dispose();
  }

  String _currentMonthKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  void _openAddTransactionSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddTransactionSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final transactionsAsync = ref.watch(transactionsProvider);
    final monthKey = _currentMonthKey();
    final snapshotAsync = ref.watch(monthlySnapshotProvider(monthKey));
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.backgroundGradient),
        child: SafeArea(
          child: Column(
            children: [
              // Hero total asset
              Padding(
                padding: const EdgeInsets.all(16),
                child: GlassCard(
                  child: snapshotAsync.when(
                    data: (snapshot) {
                      final income = snapshot['income'] ?? 0.0;
                      final expense = snapshot['expense'] ?? 0.0;
                      return CountingScrollWidget(
                        targetValue: income - expense,
                        currencySymbol: settings.currencySymbol,
                      );
                    },
                    loading: () => const Center(child: CircularProgressIndicator()),
                    error: (e, s) => Text('Error: $e'),
                  ),
                ),
              ),

              // Donut chart
              snapshotAsync.when(
                data: (snapshot) {
                  return DonutChart(
                    incomeTotal: snapshot['income'] ?? 0.0,
                    expenseTotal: snapshot['expense'] ?? 0.0,
                    onIncomeTap: () => context.go('/statistics?tab=income'),
                    onExpenseTap: () => context.go('/statistics?tab=expense'),
                  );
                },
                loading: () => const SizedBox(height: 200),
                error: (e, s) => const SizedBox(height: 200),
              ),

              const SizedBox(height: 16),

              // Category chips
              SizedBox(
                height: 60,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: DefaultCategories.all.length,
                  itemBuilder: (context, index) {
                    final cat = DefaultCategories.all[index];
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GlassCard(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        borderRadius: 12,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(cat.icon, color: cat.color, size: 20),
                            const SizedBox(width: 6),
                            Text(
                              settings.locale == 'zh' ? cat.nameZh : cat.nameEn,
                              style: AppTextStyles.chipLabel,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

              const SizedBox(height: 8),

              // Transaction list
              Expanded(
                child: transactionsAsync.when(
                  data: (transactions) {
                    if (transactions.isEmpty) {
                      return const Center(
                        child: Text(
                          'No transactions yet',
                          style: AppTextStyles.bodyText,
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: transactions.length,
                      itemBuilder: (context, index) {
                        final tx = transactions[index];
                        final cat = DefaultCategories.findById(tx.categoryId);
                        return Dismissible(
                          key: Key(tx.id),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            color: AppColors.expenseRed,
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (_) {
                            ref.read(transactionsProvider.notifier).removeTransaction(tx.id);
                          },
                          child: Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: GlassCard(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                children: [
                                  Icon(cat.icon, color: cat.color, size: 28),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          settings.locale == 'zh' ? cat.nameZh : cat.nameEn,
                                          style: AppTextStyles.chipLabel,
                                        ),
                                        if (tx.note.isNotEmpty)
                                          Text(tx.note, style: AppTextStyles.bodyText),
                                      ],
                                    ),
                                  ),
                                  Text(
                                    '${tx.type == app.TransactionType.income ? '+' : '-'}${settings.currencySymbol}${tx.amount.toStringAsFixed(2)}',
                                    style: AppTextStyles.goldLabel.copyWith(
                                      color: tx.type == app.TransactionType.income
                                          ? AppColors.incomeGreen
                                          : AppColors.expenseRed,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    );
                  },
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (e, s) => Center(child: Text('Error: $e')),
                ),
              ),

              // Ad banner
              if (_isBannerAdLoaded && _bannerAd != null)
                SizedBox(
                  width: 320,
                  height: 50,
                  child: AdWidget(ad: _bannerAd!),
                ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _openAddTransactionSheet,
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }
}