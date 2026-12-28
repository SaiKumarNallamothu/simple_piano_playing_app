import 'package:flutter/foundation.dart';

class AdHelper {
  AdHelper._();

  // The "Simple Piano" Android app in AdMob. Its application ID is in
  // AndroidManifest.xml. Only the banner is shown in the app so far.
  static const String _livePublisher = 'ca-app-pub-9215767386390942';
  static const String _androidLiveBannerId = '$_livePublisher/5159944714';
  static const String _androidLiveInterstitialId = '$_livePublisher/7579270675';
  static const String _androidLiveRewardedId = '$_livePublisher/5292852831';
  static const String _androidLiveRewardedInterstitialId = '$_livePublisher/8907618033';
  static const String _androidLiveNativeId = '$_livePublisher/9040526150';
  static const String _androidLiveAppOpenId = '$_livePublisher/3256882280';

  // TODO before an iOS release: add an iOS app in AdMob, paste its unit IDs
  // here and its application ID in Info.plist.
  static const String _iosLiveBannerId = '';
  static const String _iosLiveInterstitialId = '';
  static const String _iosLiveRewardedId = '';
  static const String _iosLiveRewardedInterstitialId = '';
  static const String _iosLiveNativeId = '';
  static const String _iosLiveAppOpenId = '';

  // Official Google test ad units.
  static const String _testPublisher = 'ca-app-pub-3940256099942544';
  static const String _androidTestBannerId = '$_testPublisher/6300978111';
  static const String _androidTestInterstitialId = '$_testPublisher/1033173712';
  static const String _androidTestRewardedId = '$_testPublisher/5224354917';
  static const String _androidTestRewardedInterstitialId = '$_testPublisher/5354046379';
  static const String _androidTestNativeId = '$_testPublisher/2247696110';
  static const String _androidTestAppOpenId = '$_testPublisher/9257395921';
  static const String _iosTestBannerId = '$_testPublisher/2934735716';
  static const String _iosTestInterstitialId = '$_testPublisher/4411468910';
  static const String _iosTestRewardedId = '$_testPublisher/1712485313';
  static const String _iosTestRewardedInterstitialId = '$_testPublisher/6978759866';
  static const String _iosTestNativeId = '$_testPublisher/3986624511';
  static const String _iosTestAppOpenId = '$_testPublisher/5575463023';

  static bool get _isIOS => defaultTargetPlatform == TargetPlatform.iOS;

  /// The ads SDK only exists for Android and iOS.
  static bool get isSupported =>
      !kIsWeb && (_isIOS || defaultTargetPlatform == TargetPlatform.android);

  static bool get usesTestAds => bannerAdUnitId.startsWith(_testPublisher);

  static String get bannerAdUnitId => _isIOS
      ? _unitId(live: _iosLiveBannerId, test: _iosTestBannerId)
      : _unitId(live: _androidLiveBannerId, test: _androidTestBannerId);

  static String get interstitialAdUnitId => _isIOS
      ? _unitId(live: _iosLiveInterstitialId, test: _iosTestInterstitialId)
      : _unitId(live: _androidLiveInterstitialId, test: _androidTestInterstitialId);

  static String get rewardedAdUnitId => _isIOS
      ? _unitId(live: _iosLiveRewardedId, test: _iosTestRewardedId)
      : _unitId(live: _androidLiveRewardedId, test: _androidTestRewardedId);

  static String get rewardedInterstitialAdUnitId => _isIOS
      ? _unitId(live: _iosLiveRewardedInterstitialId, test: _iosTestRewardedInterstitialId)
      : _unitId(live: _androidLiveRewardedInterstitialId, test: _androidTestRewardedInterstitialId);

  static String get nativeAdUnitId => _isIOS
      ? _unitId(live: _iosLiveNativeId, test: _iosTestNativeId)
      : _unitId(live: _androidLiveNativeId, test: _androidTestNativeId);

  static String get appOpenAdUnitId => _isIOS
      ? _unitId(live: _iosLiveAppOpenId, test: _iosTestAppOpenId)
      : _unitId(live: _androidLiveAppOpenId, test: _androidTestAppOpenId);

  /// Live ads are only ever used in release builds: tapping your own live ads
  /// during development can get an AdMob account suspended.
  static String _unitId({required String live, required String test}) =>
      kReleaseMode && live.isNotEmpty ? live : test;
}
