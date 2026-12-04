import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/di/providers.dart';

/// Whether Pro is sold on this phone. iOS only for now: Android needs a
/// payments profile on the Play Console account first.
final bool proAvailable = Platform.isIOS;

/// How an attempt to buy Pro ended.
enum ProPurchase {
  bought,

  /// Waiting for someone's approval, such as a parent's.
  pending,
  canceled,
  failed,
}

/// Whether the user has Pro: a subscription that removes the ads and allows
/// more diary photos.
///
/// Sold through RevenueCat, whose dashboard decides which plans are offered.
/// The last known answer is kept on the phone, for launches without internet.
class ProService extends Notifier<bool> {
  /// RevenueCat's public key for the iOS app; not a secret.
  static const _apiKey = 'appl_RSmrmHsHMCvSoxSIKitPDryeEUr';

  /// What every plan unlocks, as named in RevenueCat.
  static const _entitlement = 'pro';

  static const _ownedKey = 'pro_owned';
  static const _syncedKey = 'pro_synced';
  static const _offeredAtKey = 'pro_offered_at';
  static const _offerEvery = Duration(days: 7);

  /// For code that has no access to providers.
  static bool isOwned(SharedPreferences prefs) =>
      prefs.getBool(_ownedKey) ?? false;

  /// Connected on first use, which only happens where [proAvailable].
  late final Future<void> _connected = _connect();

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  bool build() => isOwned(_prefs);

  Future<void> _connect() async {
    await Purchases.configure(PurchasesConfiguration(_apiKey));
    // Renewals, expiries and late approvals arrive here.
    Purchases.addCustomerInfoUpdateListener(_apply);
  }

  void _apply(CustomerInfo info) {
    final owned = info.entitlements.active.containsKey(_entitlement);
    _prefs.setBool(_ownedKey, owned);
    state = owned;
  }

  /// The plans on offer with their prices; empty when the store cannot be
  /// reached or does not sell them.
  Future<List<Package>> loadPlans() async {
    try {
      await _connected;
      final offerings = await Purchases.getOfferings()
          .timeout(const Duration(seconds: 15));
      return offerings.current?.availablePackages ?? const [];
    } catch (_) {
      return const [];
    }
  }

  Future<ProPurchase> buy(Package plan) async {
    try {
      final result = await Purchases.purchase(PurchaseParams.package(plan));
      _apply(result.customerInfo);
      return state ? ProPurchase.bought : ProPurchase.failed;
    } on PlatformException catch (e) {
      return switch (PurchasesErrorHelper.getErrorCode(e)) {
        PurchasesErrorCode.purchaseCancelledError => ProPurchase.canceled,
        PurchasesErrorCode.paymentPendingError => ProPurchase.pending,
        _ => ProPurchase.failed,
      };
    } catch (_) {
      return ProPurchase.failed;
    }
  }

  /// Checks the subscription without showing anything. True when the user has
  /// Pro. With [askStore], purchases are looked up in the App Store again,
  /// which may ask for the account's password.
  Future<bool> restore({bool askStore = false}) async {
    try {
      await _connected;
      if (askStore) {
        _apply(await Purchases.restorePurchases());
      } else if (_prefs.getBool(_syncedKey) ?? false) {
        _apply(await Purchases.getCustomerInfo());
      } else {
        // A fresh install is a stranger to RevenueCat until it is shown what
        // this Apple account has bought before.
        _apply((await Purchases.syncPurchasesForResult()).customerInfo);
        await _prefs.setBool(_syncedKey, true);
      }
    } catch (_) {
      // Best-effort: whatever is known already stands.
    }
    return state;
  }

  /// Whether it is time to bring Pro up unasked.
  bool get shouldOffer {
    if (!proAvailable || state) return false;
    final last = _prefs.getInt(_offeredAtKey);
    return last == null ||
        DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(last)) >=
            _offerEvery;
  }

  void markOffered() =>
      _prefs.setInt(_offeredAtKey, DateTime.now().millisecondsSinceEpoch);
}

final proProvider = NotifierProvider<ProService, bool>(ProService.new);
