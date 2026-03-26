import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:aether_cast/services/admob_service.dart';
import 'package:aether_cast/theme/app_theme.dart';
import 'dart:math';

class AdmobBannerWidget extends StatefulWidget {
  const AdmobBannerWidget({Key? key}) : super(key: key);

  @override
  State<AdmobBannerWidget> createState() => _AdmobBannerWidgetState();
}

class _AdmobBannerWidgetState extends State<AdmobBannerWidget>
    with TickerProviderStateMixin {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  late AnimationController _entranceController;
  late Animation<double> _slideAnimation;
  late Animation<double> _opacityAnimation;

  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;

  late AnimationController _glowController;
  late Animation<double> _glowAnimation;

  @override
  void initState() {
    super.initState();

    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _slideAnimation = Tween<double>(begin: 60.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: Curves.easeOutCubic,
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
      ),
    );

    _shimmerController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    );

    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(
        parent: _shimmerController,
        curve: Curves.easeInOut,
      ),
    );

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3500),
    );

    _glowAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _glowController,
        curve: Curves.easeInOut,
      ),
    );

    _loadAd();
  }

  void _loadAd() {
    _bannerAd = AdmobService.createBannerAd(
      onAdLoaded: (Ad ad) {
        if (mounted) {
          setState(() {
            _isLoaded = true;
          });
          _entranceController.forward();
          _shimmerController.forward();
          Future<void>.delayed(const Duration(milliseconds: 800), () {
            if (mounted) {
              _glowController.repeat(reverse: true);
            }
          });
        }
      },
      onAdFailedToLoad: (Ad ad, LoadAdError error) {
        ad.dispose();
        if (mounted) {
          setState(() {
            _isLoaded = false;
            _bannerAd = null;
          });
          Future<void>.delayed(const Duration(seconds: 30), () {
            if (mounted && _bannerAd == null) {
              _loadAd();
            }
          });
        }
      },
    );
    _bannerAd?.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    _entranceController.dispose();
    _shimmerController.dispose();
    _glowController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          _entranceController,
          _shimmerController,
          _glowController,
        ]),
        builder: (BuildContext context, Widget? child) {
          if (!_isLoaded || _bannerAd == null) {
            return const SizedBox.shrink();
          }

          final double glowValue = _glowAnimation.value;
          final double topBorderOpacity =
              0.15 + sin(glowValue * pi) * 0.12;

          return Transform.translate(
            offset: Offset(0, _slideAnimation.value),
            child: Opacity(
              opacity: _opacityAnimation.value,
              child: Container(
                height: 50.0,
                decoration: BoxDecoration(
                  color: AppColors.adBackground,
                  border: Border(
                    top: BorderSide(
                      color: AppColors.accent.withOpacity(topBorderOpacity),
                      width: 1.0,
                    ),
                  ),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppColors.accent.withOpacity(
                        0.03 + sin(glowValue * pi) * 0.03,
                      ),
                      blurRadius: 12,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: Stack(
                  children: <Widget>[
                    if (_shimmerController.isAnimating ||
                        _shimmerController.isCompleted)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: CustomPaint(
                            painter: _AdShimmerPainter(
                              shimmerPosition: _shimmerAnimation.value,
                              opacity: (1.0 - _entranceController.value)
                                  .clamp(0.0, 0.3),
                            ),
                          ),
                        ),
                      ),
                    Positioned.fill(
                      child: ClipRect(
                        child: AdWidget(ad: _bannerAd!),
                      ),
                    ),
                    Positioned(
                      top: 0,
                      left: 0,
                      right: 0,
                      height: 1,
                      child: IgnorePointer(
                        child: CustomPaint(
                          painter: _GlowLinePainter(
                            progress: glowValue,
                            color: AppColors.accent,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _AdShimmerPainter extends CustomPainter {
  final double shimmerPosition;
  final double opacity;

  _AdShimmerPainter({
    required this.shimmerPosition,
    required this.opacity,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0.001) return;

    final double shimmerWidth = size.width * 0.4;
    final double shimmerCenter = shimmerPosition * size.width;

    final Paint shimmerPaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          Colors.white.withOpacity(0.0),
          Colors.white.withOpacity(opacity * 0.15),
          Colors.white.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(
        shimmerCenter - shimmerWidth / 2,
        0,
        shimmerWidth,
        size.height,
      ));

    canvas.drawRect(
      Rect.fromLTWH(
        shimmerCenter - shimmerWidth / 2,
        0,
        shimmerWidth,
        size.height,
      ),
      shimmerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _AdShimmerPainter oldDelegate) {
    return oldDelegate.shimmerPosition != shimmerPosition ||
        oldDelegate.opacity != opacity;
  }
}

class _GlowLinePainter extends CustomPainter {
  final double progress;
  final Color color;

  _GlowLinePainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final double glowCenterX = size.width * (0.3 + sin(progress * pi) * 0.4);
    final double glowWidth = size.width * 0.3;

    final Paint glowPaint = Paint()
      ..shader = LinearGradient(
        colors: <Color>[
          color.withOpacity(0.0),
          color.withOpacity(0.08 + sin(progress * pi) * 0.06),
          color.withOpacity(0.0),
        ],
        stops: const <double>[0.0, 0.5, 1.0],
      ).createShader(Rect.fromLTWH(
        glowCenterX - glowWidth / 2,
        -4,
        glowWidth,
        8,
      ))
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    canvas.drawRect(
      Rect.fromLTWH(glowCenterX - glowWidth / 2, -2, glowWidth, 4),
      glowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _GlowLinePainter oldDelegate) {
    return oldDelegate.progress != progress;
  }
}