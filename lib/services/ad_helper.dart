import 'package:flutter/foundation.dart';

class AdHelper {
  AdHelper._();

  // TODO before release: paste your real AdMob unit IDs here, and replace the
  // test application ID in AndroidManifest.xml (and Info.plist).
  static const String _androidLiveBannerId = '';
  static const String _androidLiveInterstitialId = '';
  static const String _androidLiveRewardedId = '';
  static const String _iosLiveBannerId = '';
  static const String _iosLiveInterstitialId = '';
  static const String _iosLiveRewardedId = '';

  // Official Google test ad units.
  static const String _testPublisher = 'ca-app-pub-3940256099942544';
  static const String _androidTestBannerId = '$_testPublisher/6300978111';
  static const String _androidTestInterstitialId = '$_testPublisher/1033173712';
  static const String _androidTestRewardedId = '$_testPublisher/5224354917';
  static const String _iosTestBannerId = '$_testPublisher/2934735716';
  static const String _iosTestInterstitialId = '$_testPublisher/4411468910';
  static const String _iosTestRewardedId = '$_testPublisher/1712485313';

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

  /// Live ads are only ever used in release builds: tapping your own live ads
  /// during development can get an AdMob account suspended.
  static String _unitId({required String live, required String test}) =>
      kReleaseMode && live.isNotEmpty ? live : test;
}
