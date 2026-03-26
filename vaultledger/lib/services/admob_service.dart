import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdMobService {
  static const String _testBannerIdAndroid = 'ca-app-pub-3940256099942544/6300978111';
  static const String _testBannerIdIos = 'ca-app-pub-3940256099942544/2934735716';

  static String get bannerAdUnitId {
    const String? definedId = String.fromEnvironment('BANNER_AD_UNIT_ID') == ''
        ? null
        : String.fromEnvironment('BANNER_AD_UNIT_ID');
    if (definedId != null) return definedId;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return _testBannerIdAndroid;
    }
    return _testBannerIdIos;
  }

  static Future<void> initialize() async {
    await MobileAds.instance.initialize();
  }

  static BannerAd createBannerAd({
    required void Function(Ad) onAdLoaded,
    required void Function(Ad, LoadAdError) onAdFailedToLoad,
  }) {
    return BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: onAdLoaded,
        onAdFailedToLoad: onAdFailedToLoad,
      ),
    );
  }
}