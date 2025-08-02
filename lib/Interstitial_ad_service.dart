// interstitial_ad_service.dart
import 'package:google_mobile_ads/google_mobile_ads.dart';

class InterstitialAdService {
  static InterstitialAd? _interstitialAd;
  static bool _isAdReady = false;
  static int _compressCounter = 0;

  static void initialize() {
    _loadInterstitialAd();
  }

  static void _loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/1033173712', // ✅ test ad unit
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (InterstitialAd ad) {
          print("🎉 Interstitial loaded");
          _interstitialAd = ad;
          _isAdReady = true;

          _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _loadInterstitialAd();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _loadInterstitialAd();
            },
          );
        },
        onAdFailedToLoad: (LoadAdError error) {
          print("❌ Failed to load interstitial: $error");
          _isAdReady = false;
          _interstitialAd = null;
        },
      ),
    );
  }

  static void showAdIfNeeded() {
    _compressCounter++;
    print("🔁 Compress count: $_compressCounter");

    if (_compressCounter % 3 == 0 && _isAdReady) {
      print("✅ Showing Interstitial Ad");
      _interstitialAd?.show();
    } else {
      print("⛔ Ad not ready or not 3rd time yet");
    }
  }
}