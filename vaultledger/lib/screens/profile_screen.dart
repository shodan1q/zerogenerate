import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../theme/app_theme.dart';
import '../providers/providers.dart';
import '../widgets/glass_card.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Container(
        decoration: const BoxDecoration(gradient: AppGradients.backgroundGradient),
        child: SafeArea(
          child: _ProfileBody(settings: settings),
        ),
      ),
    );
  }
}

class _ProfileBody extends ConsumerStatefulWidget {
  final dynamic settings;

  const _ProfileBody({Key? key, required this.settings}) : super(key: key);

  @override
  ConsumerState<_ProfileBody> createState() => _ProfileBodyState();
}

class _ProfileBodyState extends ConsumerState<_ProfileBody>
    with TickerProviderStateMixin {
  late AnimationController _headerController;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;

  late List<AnimationController> _itemControllers;
  late List<Animation<double>> _itemFades;
  late List<Animation<Offset>> _itemSlides;

  static const int _itemCount = 4;

  @override
  void initState() {
    super.initState();

    _headerController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _headerFade = CurvedAnimation(
      parent: _headerController,
      curve: Curves.easeOut,
    );
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, -0.3),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _headerController,
      curve: Curves.easeOutCubic,
    ));

    _itemControllers = List.generate(_itemCount, (index) {
      return AnimationController(
        duration: const Duration(milliseconds: 500),
        vsync: this,
      );
    });

    _itemFades = _itemControllers.map((c) {
      return CurvedAnimation(parent: c, curve: Curves.easeOut);
    }).toList();

    _itemSlides = _itemControllers.map((c) {
      return Tween<Offset>(
        begin: const Offset(0, 0.15),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: c, curve: Curves.easeOutCubic));
    }).toList();

    _headerController.forward();
    for (int i = 0; i < _itemCount; i++) {
      Future.delayed(Duration(milliseconds: 150 + (i * 100)), () {
        if (mounted) _itemControllers[i].forward();
      });
    }
  }

  @override
  void dispose() {
    _headerController.dispose();
    for (final c in _itemControllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const SizedBox(height: 20),

        FadeTransition(
          opacity: _headerFade,
          child: SlideTransition(
            position: _headerSlide,
            child: _buildHeader(),
          ),
        ),
        const SizedBox(height: 32),

        FadeTransition(
          opacity: _itemFades[0],
          child: SlideTransition(
            position: _itemSlides[0],
            child: _buildLanguageSection(settings, ref),
          ),
        ),
        const SizedBox(height: 12),

        FadeTransition(
          opacity: _itemFades[1],
          child: SlideTransition(
            position: _itemSlides[1],
            child: _buildCurrencySection(settings, ref),
          ),
        ),
        const SizedBox(height: 12),

        FadeTransition(
          opacity: _itemFades[2],
          child: SlideTransition(
            position: _itemSlides[2],
            child: _buildExportSection(context),
          ),
        ),
        const SizedBox(height: 12),

        FadeTransition(
          opacity: _itemFades[3],
          child: SlideTransition(
            position: _itemSlides[3],
            child: _buildVersionSection(),
          ),
        ),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildHeader() {
    return Column(
      children: [
        const Icon(Icons.account_circle, size: 80, color: AppColors.gold),
        const SizedBox(height: 12),
        Text('\u8bbe\u7f6e', style: AppTextStyles.sectionTitle),
      ],
    );
  }

  Widget _buildLanguageSection(dynamic settings, WidgetRef ref) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('\u8bed\u8a00', style: AppTextStyles.goldLabel),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildLanguageOption('en', 'English', settings.locale, ref),
              const SizedBox(width: 12),
              _buildLanguageOption('zh', '中文', settings.locale, ref),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildLanguageOption(String code, String label, String current, WidgetRef ref) {
    final selected = current == code;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        ref.read(settingsProvider.notifier).updateLocale(code);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent.withOpacity(0.3) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.glassBorder,
          ),
        ),
        child: Text(label, style: AppTextStyles.chipLabel),
      ),
    );
  }

  Widget _buildCurrencySection(dynamic settings, WidgetRef ref) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('\u5e01\u79cd', style: AppTextStyles.goldLabel),
          const SizedBox(height: 12),
          Row(
            children: [
              _buildCurrencyOption('\$', 'USD', settings.currencySymbol, ref),
              const SizedBox(width: 12),
              _buildCurrencyOption('¥', 'CNY', settings.currencySymbol, ref),
              const SizedBox(width: 12),
              _buildCurrencyOption('€', 'EUR', settings.currencySymbol, ref),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCurrencyOption(String symbol, String label, String current, WidgetRef ref) {
    final selected = current == symbol;
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        ref.read(settingsProvider.notifier).updateCurrency(symbol);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppColors.accent.withOpacity(0.3) : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.glassBorder,
          ),
        ),
        child: Text('$symbol $label', style: AppTextStyles.chipLabel),
      ),
    );
  }

  Widget _buildExportSection(BuildContext context) {
    return GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('\u6570\u636e', style: AppTextStyles.goldLabel),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('\u5bfc\u51fa\u529f\u80fd\u5373\u5c06\u4e0a\u7ebf')),
              );
            },
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: AppColors.glassBorder),
              ),
              child: Center(
                child: Text('\u5bfc\u51fa\u6570\u636e', style: AppTextStyles.chipLabel),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVersionSection() {
    return GlassCard(
      child: Center(
        child: Text('VaultLedger v1.0.0', style: AppTextStyles.bodyText),
      ),
    );
  }
}