import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:material_ui/material_ui.dart';
import '../config/ad_config.dart';

/// Top banner separated from the scrollable content and bottom navigation.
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
  int _request = 0;

  bool _current(int request) =>
      mounted && widget.enabled && request == _request;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _loadBannerIfNeeded();
  }

  @override
  void didUpdateWidget(covariant AdaptiveBannerAdWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.enabled && !widget.enabled) {
      _request++;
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

    // A consent change or rotation can invalidate a request at any await.
    final request = ++_request;
    final previous = _bannerAd;
    _bannerAd = null;
    _isLoaded = false;
    try {
      await previous?.dispose();
      if (!_current(request)) return;
      final size = await AdSize.getLargeAnchoredAdaptiveBannerAdSize(width);
      if (!_current(request)) return;
      if (size == null) {
        _loadedWidth = null;
        return;
      }
      final banner = BannerAd(
        adUnitId: AdConfig.bannerUnitId,
        size: size,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) { debugPrint('PROBE loaded banner');
            if (!_current(request)) {
              ad.dispose();
              return;
            }
            setState(() {
              _bannerAd = ad as BannerAd;
              _isLoaded = true;
            });
          },
          onAdImpression:(ad){debugPrint('PROBE impression banner');}, onAdFailedToLoad: (ad, error) {debugPrint('PROBE failed banner $error');
            ad.dispose();
            if (_current(request)) _loadedWidth = null;
          },
        ),
      );
      await banner.load();
    } catch (_) {
      if (_current(request)) _loadedWidth = null;
    }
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
      child: (!widget.enabled || !_isLoaded || _bannerAd == null)
          ? const SizedBox.shrink()
          : Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: SizedBox(
                width: _bannerAd!.size.width.toDouble(),
                height: _bannerAd!.size.height.toDouble(),
                child: AdWidget(ad: _bannerAd!),
              ),
            ),
    );
  }
}
