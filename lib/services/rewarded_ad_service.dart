import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// How an offer to watch an ad for a reward ended.
enum RewardedAdResult {
  /// Watched to the end.
  earned,

  /// Closed early.
  dismissed,

  /// There was no ad to show. Not the user's doing, so callers give the
  /// reward anyway.
  unavailable,
}

/// Shows an ad the user chose to watch in exchange for something.
///
/// Loaded only once asked for: most people never ask, and an ad fetched and
/// left unshown drags down the show rate in AdMob.
class RewardedAdService {
  /// Rewarded ad units from the AdMob console. While empty, release builds
  /// show no ad and the reward is free.
  static const String _androidAdUnitId = '';
  static const String _iosAdUnitId = '';

  /// Google's public test units, used in debug builds.
  static const String _androidTestAdUnitId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _iosTestAdUnitId =
      'ca-app-pub-3940256099942544/1712485313';

  static String get _adUnitId {
    if (kDebugMode) {
      return Platform.isIOS ? _iosTestAdUnitId : _androidTestAdUnitId;
    }
    return Platform.isIOS ? _iosAdUnitId : _androidAdUnitId;
  }

  /// How long someone is kept waiting for an ad to load.
  static const _maxWait = Duration(seconds: 15);

  bool _personalised = false;

  /// Records the App Tracking Transparency outcome.
  void setPersonalisedAds({required bool personalised}) {
    _personalised = personalised;
  }

  /// Loads and shows an ad; completes once it has left the screen. Once
  /// loaded, the ad is dropped unless [stillWanted].
  Future<RewardedAdResult> show({
    required bool Function() stillWanted,
  }) async {
    if (_adUnitId.isEmpty) return RewardedAdResult.unavailable;
    final ad = await _load();
    if (ad == null) return RewardedAdResult.unavailable;
    if (!stillWanted()) {
      ad.dispose();
      return RewardedAdResult.dismissed;
    }

    var earned = false;
    final result = Completer<RewardedAdResult>();
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        result.complete(
          earned ? RewardedAdResult.earned : RewardedAdResult.dismissed,
        );
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        result.complete(RewardedAdResult.unavailable);
      },
    );
    await ad.show(onUserEarnedReward: (_, _) => earned = true);
    return result.future;
  }

  Future<RewardedAd?> _load() {
    final loaded = Completer<RewardedAd?>();
    RewardedAd.load(
      adUnitId: _adUnitId,
      request: AdRequest(nonPersonalizedAds: !_personalised),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          // Too late: the wait is over and the reward already given.
          if (loaded.isCompleted) {
            ad.dispose();
          } else {
            loaded.complete(ad);
          }
        },
        onAdFailedToLoad: (_) {
          if (!loaded.isCompleted) loaded.complete(null);
        },
      ),
    );
    return loaded.future.timeout(
      _maxWait,
      onTimeout: () {
        loaded.complete(null);
        return null;
      },
    );
  }
}

final rewardedAdServiceProvider =
    Provider<RewardedAdService>((ref) => RewardedAdService());
