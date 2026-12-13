import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import '../config/ad_config.dart';

/// Anchored Adaptive Banner Ad placed above the Bottom Navigation Bar.
/// Collapses smoothly to zero height when offline, unsupported, or failed to load.
class AdaptiveBannerAdWidget extends StatefulWidget {
  const AdaptiveBannerAdWidget({
    super.key,
    required this.enabled,
  });

  final bool enabled;

  @override
  State<AdaptiveBannerAdWidget> createState() => _AdaptiveBannerAdWidgetState();
}

class _AdaptiveBannerAdWidgetState extends State<AdaptiveBannerAdWidget> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  int? _loadedWidth;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadBannerIfNeeded();
  }

  @override
  void didUpdateWidget(covariant AdaptiveBannerAdWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      _bannerAd?.dispose();
      _bannerAd = null;
      _loadedWidth = null;
      if (_isLoaded) {
        setState(() => _isLoaded = false);
      }
    } else if (widget.enabled && !oldWidget.enabled) {
      _loadBannerIfNeeded();
    }
  }

  Future<void> _loadBannerIfNeeded() async {
    if (!widget.enabled || !AdConfig.isSupportedMobilePlatform) return;

    final width = MediaQuery.sizeOf(context).width.truncate();
    if (width <= 0 || _loadedWidth == width) return;
    _loadedWidth = width;

    final adSize =
        await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
    if (adSize == null || !mounted) return;

    await _bannerAd?.dispose();
    _bannerAd = null;
    if (mounted) {
      setState(() => _isLoaded = false);
    }

    final banner = BannerAd(
      adUnitId: AdConfig.bannerUnitId,
      size: adSize,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _bannerAd = ad as BannerAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
          if (mounted) {
            setState(() {
              _bannerAd = null;
              _isLoaded = false;
            });
          }
        },
      ),
    );
    await banner.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      child: (!_isLoaded || _bannerAd == null)
          ? const SizedBox.shrink()
          : SizedBox(
              width: _bannerAd!.size.width.toDouble(),
              height: _bannerAd!.size.height.toDouble(),
              child: AdWidget(ad: _bannerAd!),
            ),
    );
  }
}
