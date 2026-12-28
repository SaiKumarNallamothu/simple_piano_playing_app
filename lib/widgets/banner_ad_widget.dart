import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../services/ad_helper.dart';
import '../services/ad_service.dart';

/// A banner that takes up its full height from the start, so nothing moves
/// under the user's finger when the ad arrives.
class BannerAdWidget extends StatefulWidget {
  const BannerAdWidget({super.key, this.adSize = AdSize.banner});

  final AdSize adSize;

  @override
  State<BannerAdWidget> createState() => _BannerAdWidgetState();
}

class _BannerAdWidgetState extends State<BannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    AdService.instance.canShowAds.addListener(_loadAd);
    _loadAd();
  }

  @override
  void dispose() {
    AdService.instance.canShowAds.removeListener(_loadAd);
    _bannerAd?.dispose();
    super.dispose();
  }

  void _loadAd() {
    if (!AdService.instance.canShowAds.value || _bannerAd != null) return;
    _bannerAd = BannerAd(
      adUnitId: AdHelper.bannerAdUnitId,
      size: widget.adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _isLoaded = true);
        },
        onAdFailedToLoad: (ad, error) {
          debugPrint('Banner ad failed to load: ${error.message} (code ${error.code})');
          ad.dispose();
          _bannerAd = null;
          if (mounted) setState(() => _isLoaded = false);
        },
      ),
    )..load();
  }

  @override
  Widget build(BuildContext context) {
    if (!AdHelper.isSupported) return const SizedBox.shrink();
    return SizedBox(
      width: widget.adSize.width.toDouble(),
      height: widget.adSize.height.toDouble(),
      child: _isLoaded ? AdWidget(ad: _bannerAd!) : null,
    );
  }
}
