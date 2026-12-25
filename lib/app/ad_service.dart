import 'dart:async';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:wortise/wortise.dart';

class AdService extends ChangeNotifier {
  static const String assetKey = 'acc0061b-7af4-4fd1-99ed-4946c5469a84';
  static const String bannerAdUnitId = '64981581-064e-4872-b7de-a44927d3f4cc';
  static const String rewardedAdUnitId = 'e98b766c-715b-4e29-87e5-ba59bf122684';
  static const String nativeAdUnitId = 'dbad011a-62dd-4a18-9fcc-72f1720f61b3';
  static const String interstitialAdUnitId =
      'ae213753-667a-44a7-a76b-61a7a00835d0';
  static const String appOpenAdUnitId = 'fa3d7721-bb00-4012-837e-cf0d5608269e';

  static const MethodChannel _attChannel = MethodChannel('vaultkey/att');
  static const Duration _interstitialMinInterval = Duration(seconds: 45);

  bool _initialized = false;
  bool _adsLoaded = false;
  bool _disposed = false;
  DateTime? _lastInterstitialShownAt;

  InterstitialAd? _interstitial;
  RewardedAd? _rewarded;
  AppOpenAd? _appOpenAd;
  AppOpenManager? _appOpenManager;

  Completer<void>? _interstitialCompleter;
  Completer<void>? _rewardCompleter;
  VoidCallback? _pendingRewardCallback;

  Timer? _interstitialRetryTimer;
  Timer? _rewardedRetryTimer;
  Timer? _appOpenRetryTimer;

  bool get isSupportedPlatform =>
      !kIsWeb && (Platform.isIOS || Platform.isAndroid);

  bool get isReadyToShowBanner => isSupportedPlatform && _adsLoaded;

  /// Step 1: Configure test mode (debug/profile) and initialize Wortise SDK.
  Future<void> initialize() async {
    if (!isSupportedPlatform || _initialized) return;
    _initialized = true;

    try {
      if (kDebugMode || kProfileMode) {
        await AdSettings.setTestEnabled(true);
      }

      await WortiseSdk.initialize(assetKey);
    } catch (e) {
      debugPrint('Wortise initialization error: $e');
    }
  }

  /// Step 2 (post first frame): Request iOS ATT, then GDPR/UMP consent,
  /// then preload fullscreen/App Open ads and allow BannerAd to mount.
  Future<void> prepareAndLoadAds() async {
    if (!isSupportedPlatform || _adsLoaded || _disposed) return;

    if (!_initialized) {
      await initialize();
    }

    if (Platform.isIOS) {
      try {
        await _attChannel.invokeMethod<int>('requestTrackingAuthorization');
      } catch (e) {
        debugPrint('ATT authorization request error: $e');
      }
    }

    try {
      await ConsentManager.requestIfRequired();
    } catch (e) {
      debugPrint('Wortise consent request error: $e');
    }

    if (_disposed) return;

    try {
      _interstitial = InterstitialAd(
        interstitialAdUnitId,
        reloadOnDismissed: true,
        listener: _onInterstitialEvent,
      );
      unawaited(_interstitial!.loadAd());

      _rewarded = RewardedAd(
        rewardedAdUnitId,
        reloadOnDismissed: true,
        listener: _onRewardedEvent,
      );
      unawaited(_rewarded!.loadAd());

      _appOpenAd = AppOpenAd(
        appOpenAdUnitId,
        autoReload: true,
        listener: _onAppOpenEvent,
      );
      _appOpenManager = AppOpenManager.register(_appOpenAd!);
      unawaited(_appOpenAd!.loadAd());

      _adsLoaded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Wortise ad preload error: $e');
    }
  }

  void _onInterstitialEvent(InterstitialAdEvent event, dynamic args) {
    switch (event) {
      case InterstitialAdEvent.DISMISSED:
      case InterstitialAdEvent.FAILED_TO_SHOW:
        if (_interstitialCompleter != null &&
            !_interstitialCompleter!.isCompleted) {
          _interstitialCompleter!.complete();
        }
      case InterstitialAdEvent.FAILED_TO_LOAD:
        _scheduleRetry(
          timer: _interstitialRetryTimer,
          assign: (t) => _interstitialRetryTimer = t,
          delay: const Duration(seconds: 15),
          action: () => _interstitial?.loadAd(),
        );
      case InterstitialAdEvent.CLICKED:
      case InterstitialAdEvent.IMPRESSION:
      case InterstitialAdEvent.LOADED:
      case InterstitialAdEvent.REVENUE_PAID:
      case InterstitialAdEvent.SHOWN:
        break;
    }
  }

  void _onRewardedEvent(RewardedAdEvent event, dynamic args) {
    switch (event) {
      case RewardedAdEvent.COMPLETED:
        final cb = _pendingRewardCallback;
        _pendingRewardCallback = null;
        cb?.call();
      case RewardedAdEvent.DISMISSED:
      case RewardedAdEvent.FAILED_TO_SHOW:
        if (_rewardCompleter != null && !_rewardCompleter!.isCompleted) {
          _rewardCompleter!.complete();
        }
      case RewardedAdEvent.FAILED_TO_LOAD:
        _scheduleRetry(
          timer: _rewardedRetryTimer,
          assign: (t) => _rewardedRetryTimer = t,
          delay: const Duration(seconds: 10),
          action: () => _rewarded?.loadAd(),
        );
      case RewardedAdEvent.CLICKED:
      case RewardedAdEvent.IMPRESSION:
      case RewardedAdEvent.LOADED:
      case RewardedAdEvent.REVENUE_PAID:
      case RewardedAdEvent.SHOWN:
        break;
    }
  }

  void _onAppOpenEvent(AppOpenAdEvent event, dynamic args) {
    if (event == AppOpenAdEvent.FAILED_TO_LOAD) {
      _scheduleRetry(
        timer: _appOpenRetryTimer,
        assign: (t) => _appOpenRetryTimer = t,
        delay: const Duration(seconds: 20),
        action: () => _appOpenAd?.loadAd(),
      );
    }
  }

  void _scheduleRetry({
    required Timer? timer,
    required void Function(Timer?) assign,
    required Duration delay,
    required Future<void>? Function() action,
  }) {
    if (_disposed) return;
    timer?.cancel();
    assign(
      Timer(delay, () {
        if (_disposed) return;
        unawaited(action());
      }),
    );
  }

  Future<void> showInterstitialIfReady() async {
    if (!isSupportedPlatform) return;
    final ad = _interstitial;
    if (ad == null) return;

    final last = _lastInterstitialShownAt;
    if (last != null &&
        DateTime.now().difference(last) < _interstitialMinInterval) {
      return;
    }

    if (!await ad.isAvailable) {
      unawaited(ad.loadAd());
      return;
    }

    final completer = Completer<void>();
    _interstitialCompleter = completer;

    final shown = await ad.showAd();
    if (!shown) {
      _interstitialCompleter = null;
      return;
    }

    _lastInterstitialShownAt = DateTime.now();
    await completer.future.timeout(
      const Duration(seconds: 60),
      onTimeout: () {},
    );
    if (identical(_interstitialCompleter, completer)) {
      _interstitialCompleter = null;
    }
  }

  Future<bool> isRewardedReady() async {
    if (!isSupportedPlatform) return false;
    final ad = _rewarded;
    if (ad == null) return false;
    final available = await ad.isAvailable;
    if (!available) {
      unawaited(ad.loadAd());
    }
    return available;
  }

  Future<void> showRewarded({required VoidCallback onRewardEarned}) async {
    if (!isSupportedPlatform) return;
    final ad = _rewarded;
    if (ad == null) return;
    if (!await ad.isAvailable) {
      unawaited(ad.loadAd());
      return;
    }

    final completer = Completer<void>();
    _pendingRewardCallback = onRewardEarned;
    _rewardCompleter = completer;

    final shown = await ad.showAd();
    if (!shown) {
      _pendingRewardCallback = null;
      _rewardCompleter = null;
      return;
    }

    await completer.future.timeout(
      const Duration(seconds: 90),
      onTimeout: () {},
    );
    _pendingRewardCallback = null;
    if (identical(_rewardCompleter, completer)) {
      _rewardCompleter = null;
    }
  }

  /// Plays a single opt-in rewarded video ad and returns true if the reward
  /// was earned. Returns true immediately on unsupported desktop/test targets.
  Future<bool> watchOptInRewarded(
    BuildContext context, {
    required String actionLabel,
  }) async {
    if (!isSupportedPlatform) return true;
    final ad = _rewarded;
    if (ad == null) return false;

    var ready = await ad.isAvailable;
    if (!ready) {
      unawaited(ad.loadAd());
      await Future<void>.delayed(const Duration(seconds: 2));
      ready = await ad.isAvailable;
    }
    if (!ready) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Rewarded video for "$actionLabel" is still loading. Please try again in a moment.',
            ),
          ),
        );
      }
      return false;
    }

    var earned = false;
    final completer = Completer<void>();
    _pendingRewardCallback = () => earned = true;
    _rewardCompleter = completer;

    final shown = await ad.showAd();
    if (!shown) {
      _pendingRewardCallback = null;
      _rewardCompleter = null;
      return false;
    }

    await completer.future.timeout(
      const Duration(seconds: 90),
      onTimeout: () {},
    );
    _pendingRewardCallback = null;
    if (identical(_rewardCompleter, completer)) {
      _rewardCompleter = null;
    }
    return earned;
  }

  Widget? buildBanner() {
    if (!isReadyToShowBanner) return null;
    return const SizedBox(
      height: 50,
      width: double.infinity,
      child: BannerAd(
        adUnitId: bannerAdUnitId,
        adSize: AdSize.HEIGHT_50,
        keepAlive: true,
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _interstitialRetryTimer?.cancel();
    _rewardedRetryTimer?.cancel();
    _appOpenRetryTimer?.cancel();
    _interstitial?.destroy();
    _rewarded?.destroy();
    _appOpenManager?.destroy();
    super.dispose();
  }
}
