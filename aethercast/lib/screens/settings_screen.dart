import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:aether_cast/services/preferences_service.dart';
import 'package:aether_cast/services/locale_service.dart';
import 'package:aether_cast/widgets/glass_container.dart';
import 'package:aether_cast/theme/app_theme.dart';


class SettingsScreen extends StatefulWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen>
    with TickerProviderStateMixin {
  final PreferencesService _prefs = PreferencesService.instance;

  late bool _useMetric;
  late String _languageCode;
  late bool _notificationsEnabled;
  late int _refreshInterval;

  late AnimationController _entranceController;
  late Animation<double> _headerOpacity;
  late Animation<double> _headerSlide;

  late AnimationController _ambientController;
  late Animation<double> _ambientAnimation;

  final Map<int, AnimationController> _sectionControllers =
      <int, AnimationController>{};
  final Map<int, Animation<double>> _sectionOpacityAnimations =
      <int, Animation<double>>{};
  final Map<int, Animation<double>> _sectionSlideAnimations =
      <int, Animation<double>>{};

  static const int _sectionCount = 5;

  @override
  void initState() {
    super.initState();
    _useMetric = _prefs.useMetric;
    _languageCode = _prefs.languageCode;
    _notificationsEnabled = _prefs.notificationsEnabled;
    _refreshInterval = _prefs.refreshIntervalMinutes;

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _headerOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.35, curve: Curves.easeOut),
      ),
    );

    _headerSlide = Tween<double>(begin: -30.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOutCubic),
      ),
    );

    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 8000),
    );
    _ambientAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _ambientController, curve: Curves.easeInOut),
    );
    _ambientController.repeat(reverse: true);

    _initSectionAnimations();
    _entranceController.forward();
  }

  void _initSectionAnimations() {
    for (int i = 0; i < _sectionCount; i++) {
      final AnimationController controller = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 650),
      );
      _sectionControllers[i] = controller;

      _sectionOpacityAnimations[i] =
          Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
        ),
      );

      _sectionSlideAnimations[i] =
          Tween<double>(begin: 40.0, end: 0.0).animate(
        CurvedAnimation(
          parent: controller,
          curve: Curves.easeOutCubic,
        ),
      );

      final int delayMs = 200 + i * 100;
      Future<void>.delayed(Duration(milliseconds: delayMs), () {
        if (mounted) {
          controller.forward();
        }
      });
    }
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _ambientController.dispose();
    for (final AnimationController controller in _sectionControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Widget _buildSectionTitle(String title, {IconData? icon, Color? iconColor}) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, top: 24, bottom: 10),
      child: Row(
        children: <Widget>[
          if (icon != null) ...<Widget>[
            Icon(
              icon,
              size: 14,
              color: iconColor ?? AppColors.accent.withOpacity(0.6),
            ),
            const SizedBox(width: 8),
          ],
          Text(
            title,
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 12,
                  letterSpacing: 1.0,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }

  Widget _wrapWithSectionAnimation(int index, Widget child) {
    final AnimationController? ctrl = _sectionControllers[index];
    final Animation<double>? opacityAnim = _sectionOpacityAnimations[index];
    final Animation<double>? slideAnim = _sectionSlideAnimations[index];

    if (ctrl == null || opacityAnim == null || slideAnim == null) {
      return child;
    }

    return AnimatedBuilder(
      animation: ctrl,
      builder: (BuildContext context, Widget? innerChild) {
        return Transform.translate(
          offset: Offset(0, slideAnim.value),
          child: Opacity(
            opacity: opacityAnim.value,
            child: innerChild,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primary,
      body: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _entranceController,
          _ambientController,
        ]),
        builder: (BuildContext context, Widget? child) {
          return Stack(
            children: <Widget>[
              Positioned.fill(
                child: CustomPaint(
                  painter: _SettingsBackgroundPainter(
                    ambientValue: _ambientAnimation.value,
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    _buildHeader(context),
                    Expanded(
                      child: _buildSettingsList(context),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Transform.translate(
      offset: Offset(0, _headerSlide.value),
      child: Opacity(
        opacity: _headerOpacity.value,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          child: GlassContainer(
            borderRadius: 22,
            fillColor: Colors.white.withOpacity(0.05),
            borderColor: Colors.white.withOpacity(0.1),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: <Widget>[
                GestureDetector(
                  onTap: () {
                    HapticFeedback.lightImpact();
                    Navigator.of(context).pop();
                  },
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.06),
                      border: Border.all(
                        color: Colors.white.withOpacity(0.1),
                        width: 1.0,
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_back_ios_new,
                      color: Colors.white70,
                      size: 16,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        LocaleService.instance.tr('\u8BBE\u7F6E', 'Settings'),
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w500,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        LocaleService.instance.tr('\u81EA\u5B9A\u4E49\u4F60\u7684\u4F53\u9A8C', 'Customize your experience'),
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: Colors.white38,
                              fontSize: 12,
                            ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsList(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 40),
      children: <Widget>[
        _wrapWithSectionAnimation(0, _buildUnitsSection(context)),
        _wrapWithSectionAnimation(1, _buildLanguageSection(context)),
        _wrapWithSectionAnimation(2, _buildNotificationsSection(context)),
        _wrapWithSectionAnimation(3, _buildRefreshIntervalSection(context)),
        _wrapWithSectionAnimation(4, _buildAboutSection(context)),
      ],
    );
  }

  Widget _buildUnitsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildSectionTitle('UNITS', icon: Icons.straighten, iconColor: AppColors.accent),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GlassContainer(
            borderRadius: 16,
            fillColor: Colors.white.withOpacity(0.05),
            borderColor: Colors.white.withOpacity(0.08),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: <Widget>[
                _buildRadioTile<bool>(
                  title: 'Metric (°C, km/h)',
                  value: true,
                  groupValue: _useMetric,
                  onChanged: (bool? val) {
                    if (val == null) return;
                    HapticFeedback.selectionClick();
                    setState(() => _useMetric = val);
                    _prefs.setUseMetric(val);
                  },
                ),
                Divider(color: Colors.white.withOpacity(0.06), height: 1),
                _buildRadioTile<bool>(
                  title: 'Imperial (°F, mph)',
                  value: false,
                  groupValue: _useMetric,
                  onChanged: (bool? val) {
                    if (val == null) return;
                    HapticFeedback.selectionClick();
                    setState(() => _useMetric = val);
                    _prefs.setUseMetric(val);
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLanguageSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildSectionTitle('LANGUAGE', icon: Icons.language, iconColor: AppColors.accent),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GlassContainer(
            borderRadius: 16,
            fillColor: Colors.white.withOpacity(0.05),
            borderColor: Colors.white.withOpacity(0.08),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: <Widget>[
                _buildRadioTile<String>(
                  title: '中文',
                  value: 'zh',
                  groupValue: _languageCode,
                  onChanged: (String? val) {
                    if (val == null) return;
                    HapticFeedback.selectionClick();
                    setState(() => _languageCode = val);
                    _prefs.setLanguageCode(val);
                  },
                ),
                Divider(color: Colors.white.withOpacity(0.06), height: 1),
                _buildRadioTile<String>(
                  title: 'English',
                  value: 'en',
                  groupValue: _languageCode,
                  onChanged: (String? val) {
                    if (val == null) return;
                    HapticFeedback.selectionClick();
                    setState(() => _languageCode = val);
                    _prefs.setLanguageCode(val);
                  },
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNotificationsSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildSectionTitle('NOTIFICATIONS', icon: Icons.notifications_none, iconColor: AppColors.accent),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GlassContainer(
            borderRadius: 16,
            fillColor: Colors.white.withOpacity(0.05),
            borderColor: Colors.white.withOpacity(0.08),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  'Weather alerts',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Colors.white.withOpacity(0.9),
                      ),
                ),
                Switch(
                  value: _notificationsEnabled,
                  onChanged: (bool val) {
                    HapticFeedback.selectionClick();
                    setState(() => _notificationsEnabled = val);
                    _prefs.setNotificationsEnabled(val);
                  },
                  activeColor: AppColors.accent,
                  inactiveThumbColor: Colors.white38,
                  inactiveTrackColor: Colors.white12,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRefreshIntervalSection(BuildContext context) {
    final List<int> intervals = <int>[15, 30, 60, 120];
    final Map<int, String> labels = <int, String>{
      15: '15 min',
      30: '30 min',
      60: '1 hour',
      120: '2 hours',
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildSectionTitle('REFRESH INTERVAL', icon: Icons.refresh, iconColor: AppColors.accent),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GlassContainer(
            borderRadius: 16,
            fillColor: Colors.white.withOpacity(0.05),
            borderColor: Colors.white.withOpacity(0.08),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: intervals.map((int interval) {
                final bool isLast = interval == intervals.last;
                return Column(
                  children: <Widget>[
                    _buildRadioTile<int>(
                      title: labels[interval] ?? '$interval min',
                      value: interval,
                      groupValue: _refreshInterval,
                      onChanged: (int? val) {
                        if (val == null) return;
                        HapticFeedback.selectionClick();
                        setState(() => _refreshInterval = val);
                        _prefs.setRefreshIntervalMinutes(val);
                      },
                    ),
                    if (!isLast) Divider(color: Colors.white.withOpacity(0.06), height: 1),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildAboutSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _buildSectionTitle('ABOUT', icon: Icons.info_outline, iconColor: AppColors.accent),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: GlassContainer(
            borderRadius: 16,
            fillColor: Colors.white.withOpacity(0.05),
            borderColor: Colors.white.withOpacity(0.08),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'AetherCast',
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Version 1.0.0',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white38,
                        fontSize: 12,
                      ),
                ),
                const SizedBox(height: 12),
                Text(
                  'A cinematic weather experience.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Colors.white54,
                      ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRadioTile<T>({
    required String title,
    required T value,
    required T groupValue,
    required ValueChanged<T?> onChanged,
  }) {
    final bool selected = value == groupValue;
    return GestureDetector(
      onTap: () => onChanged(value),
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              title,
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: selected
                        ? Colors.white.withOpacity(0.95)
                        : Colors.white.withOpacity(0.6),
                  ),
            ),
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? AppColors.accent : Colors.white24,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppColors.accent,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsBackgroundPainter extends CustomPainter {
  final double ambientValue;

  _SettingsBackgroundPainter({required this.ambientValue});

  @override
  void paint(Canvas canvas, Size size) {
    final Rect rect = Offset.zero & size;
    final Paint bgPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          AppColors.primary,
          Color(0xFF0D1B2A),
          AppColors.primary,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final double glowX = size.width * (0.3 + ambientValue * 0.4);
    final double glowY = size.height * 0.25;
    final Paint glowPaint = Paint()
      ..shader = RadialGradient(
        colors: <Color>[
          AppColors.accent.withOpacity(0.03 + ambientValue * 0.02),
          AppColors.accent.withOpacity(0.0),
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(glowX, glowY),
        radius: size.width * 0.6,
      ));
    canvas.drawRect(rect, glowPaint);
  }

  @override
  bool shouldRepaint(covariant _SettingsBackgroundPainter oldDelegate) {
    return oldDelegate.ambientValue != ambientValue;
  }
}