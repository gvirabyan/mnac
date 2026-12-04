import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';
import 'package:in_app_purchase_storekit/in_app_purchase_storekit.dart';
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

/// Whether the user owns Pro: a one-time purchase that removes the ads and
/// allows more diary photos.
///
/// Remembered on the phone and never taken back, so being offline or signed
/// out of the App Store does not bring the ads back.
class ProService extends Notifier<bool> {
  /// The product's id in App Store Connect.
  static const _productId = 'mnac_pro';

  static const _ownedKey = 'pro_owned';
  static const _offeredAtKey = 'pro_offered_at';
  static const _offerEvery = Duration(days: 7);

  /// For code that has no access to providers.
  static bool isOwned(SharedPreferences prefs) =>
      prefs.getBool(_ownedKey) ?? false;

  /// Connected on first use, which only happens where [proAvailable].
  late final InAppPurchasePlatform _store = _connect();

  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  bool build() => isOwned(_prefs);

  InAppPurchasePlatform _connect() {
    InAppPurchaseStoreKitPlatform.registerPlatform();
    final store = InAppPurchasePlatform.instance;
    // Open for as long as the app runs: an approval can come at any moment.
    store.purchaseStream.listen(_onPurchases);
    return store;
  }

  void _onPurchases(List<PurchaseDetails> purchases) {
    for (final purchase in purchases) {
      if (purchase.productID != _productId) continue;
      if (purchase.status != PurchaseStatus.purchased &&
          purchase.status != PurchaseStatus.restored) {
        continue;
      }
      _prefs.setBool(_ownedKey, true);
      state = true;
      // One left uncompleted is delivered again on the next launch.
      if (purchase.pendingCompletePurchase) {
        _store.completePurchase(purchase).ignore();
      }
    }
  }

  /// The product with its price, or null when the store cannot be reached or
  /// does not sell it.
  Future<ProductDetails?> loadProduct() async {
    try {
      final response = await _store
          .queryProductDetails({_productId})
          .timeout(const Duration(seconds: 15));
      return response.productDetails.firstOrNull;
    } catch (_) {
      return null;
    }
  }

  Future<ProPurchase> buy(ProductDetails product) async {
    final outcome = _store.purchaseStream
        .expand((purchases) => purchases)
        .firstWhere((purchase) => purchase.productID == _productId);
    try {
      await _store.buyNonConsumable(
        purchaseParam: PurchaseParam(productDetails: product),
      );
    } catch (_) {
      // Also how the store answers when an earlier purchase is still
      // unfinished, in which case Pro is already paid for.
      return await restore() ? ProPurchase.bought : ProPurchase.failed;
    }
    return switch ((await outcome).status) {
      PurchaseStatus.purchased ||
      PurchaseStatus.restored =>
        ProPurchase.bought,
      PurchaseStatus.pending => ProPurchase.pending,
      PurchaseStatus.canceled => ProPurchase.canceled,
      PurchaseStatus.error => ProPurchase.failed,
    };
  }

  /// Looks for an earlier purchase, without showing anything. True when Pro
  /// is owned. With [askStore], a purchase the phone does not know of is
  /// looked up in the App Store, which may ask for the account's password.
  Future<bool> restore({bool askStore = false}) async {
    try {
      // Found purchases arrive on the stream, an empty list if there are none.
      final answer = _store.purchaseStream.first;
      await _store.restorePurchases();
      await answer.timeout(const Duration(seconds: 5));
      if (!state && askStore) {
        await InAppPurchaseStoreKitPlatformAddition().sync();
        return restore();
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
