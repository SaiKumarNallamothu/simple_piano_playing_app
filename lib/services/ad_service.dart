import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import 'ad_helper.dart';

/// Asks for ad consent where the law requires it, then starts the ads SDK.
class AdService {
  AdService._();

  static final AdService instance = AdService._();

  /// True once ads may be requested.
  final ValueNotifier<bool> canShowAds = ValueNotifier(false);

  /// True where users must be able to change their consent later on.
  final ValueNotifier<bool> needsPrivacyOptions = ValueNotifier(false);

  bool _started = false;

  /// Never throws: the piano has to work without ads.
  Future<void> start() async {
    if (_started || !AdHelper.isSupported) return;
    _started = true;
    try {
      await _requestConsent();
      await _refreshPrivacyOptions();
      // Google's test ads need no consent, and the test app ID has no consent
      // form configured.
      if (AdHelper.usesTestAds || await ConsentInformation.instance.canRequestAds()) {
        await MobileAds.instance.initialize();
        canShowAds.value = true;
      }
    } catch (e) {
      debugPrint('Ads are unavailable: $e');
    }
  }

  Future<void> _requestConsent() {
    final done = Completer<void>();
    ConsentInformation.instance.requestConsentInfoUpdate(
      ConsentRequestParameters(),
      () async {
        try {
          await ConsentForm.loadAndShowConsentFormIfRequired((error) {
            if (error != null) debugPrint('Consent form: ${error.message}');
          });
        } catch (e) {
          debugPrint('Consent form: $e');
        }
        done.complete();
      },
      (error) {
        debugPrint('Consent update: ${error.message}');
        done.complete();
      },
    );
    return done.future;
  }

  Future<void> _refreshPrivacyOptions() async {
    final status = await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
    needsPrivacyOptions.value = status == PrivacyOptionsRequirementStatus.required;
  }

  Future<void> showPrivacyOptions() async {
    await ConsentForm.showPrivacyOptionsForm((error) {
      if (error != null) debugPrint('Privacy options: ${error.message}');
    });
  }
}
