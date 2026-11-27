import 'dart:io';

class AdHelper {
  // Flag to easily switch between test and live ads
  static const bool isTestMode = true;

  // --- ANDROID AD UNITS ---
  // Official Google Test Ad Unit IDs
  static const String _androidTestBannerId = 'ca-app-pub-3940256099942544/6300978111';
  static const String _androidTestInterstitialId = 'ca-app-pub-3940256099942544/1033173712';
  static const String _androidTestRewardedId = 'ca-app-pub-3940256099942544/5224354917';

  // REPLACE THESE WITH YOUR LIVE ANDROID AD UNIT IDS WHEN READY
  static const String _androidLiveBannerId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
  static const String _androidLiveInterstitialId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
  static const String _androidLiveRewardedId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';

  // --- IOS AD UNITS ---
  // Official Google Test Ad Unit IDs
  static const String _iosTestBannerId = 'ca-app-pub-3940256099942544/2934735716';
  static const String _iosTestInterstitialId = 'ca-app-pub-3940256099942544/4411468910';
  static const String _iosTestRewardedId = 'ca-app-pub-3940256099942544/1712485313';

  // REPLACE THESE WITH YOUR LIVE IOS AD UNIT IDS WHEN READY
  static const String _iosLiveBannerId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
  static const String _iosLiveInterstitialId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';
  static const String _iosLiveRewardedId = 'ca-app-pub-XXXXXXXXXXXXXXXX/XXXXXXXXXX';

  static String get bannerAdUnitId {
    if (isTestMode) {
      if (Platform.isAndroid) return _androidTestBannerId;
      if (Platform.isIOS) return _iosTestBannerId;
    } else {
      if (Platform.isAndroid) return _androidLiveBannerId;
      if (Platform.isIOS) return _iosLiveBannerId;
    }
    return _androidTestBannerId;
  }

  static String get interstitialAdUnitId {
    if (isTestMode) {
      if (Platform.isAndroid) return _androidTestInterstitialId;
      if (Platform.isIOS) return _iosTestInterstitialId;
    } else {
      if (Platform.isAndroid) return _androidLiveInterstitialId;
      if (Platform.isIOS) return _iosLiveInterstitialId;
    }
    return _androidTestInterstitialId;
  }

  static String get rewardedAdUnitId {
    if (isTestMode) {
      if (Platform.isAndroid) return _androidTestRewardedId;
      if (Platform.isIOS) return _iosTestRewardedId;
    } else {
      if (Platform.isAndroid) return _androidLiveRewardedId;
      if (Platform.isIOS) return _iosLiveRewardedId;
    }
    return _androidTestRewardedId;
  }
}
