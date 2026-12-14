import 'dart:io';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:in_app_purchase_android/in_app_purchase_android.dart';
import 'package:in_app_purchase_android/billing_client_wrappers.dart';

import 'api_client.dart';

bool get supportsStreakPurchases => Platform.isAndroid || Platform.isIOS;

const _product = 'streak_recovery';
const _path = '/personal/devotionals/streak/mobile';

sealed class RecoveryOffer {
  const RecoveryOffer(this.remaining);
  final int remaining;

  static RecoveryOffer? parse(Map<String, dynamic>? data) {
    if (data == null) return null;
    final count = data['remaining'] as int;
    if (data['paid'] == true) {
      return PendingEntry(count, DateTime.parse(data['day'] as String));
    }
    return RecoveryPrice(
      count,
      data['token'] as String,
      data['start'] as String,
      data['end'] as String,
      data['previousDays'] as int?,
    );
  }
}

class PendingEntry extends RecoveryOffer {
  const PendingEntry(super.remaining, this.day);
  final DateTime day;
}

class RecoveryPrice extends RecoveryOffer {
  const RecoveryPrice(
    super.remaining,
    this.token,
    this.start,
    this.end, [
    this.previousDays,
  ]);
  final int? previousDays;
  final String token, start, end;
}

// Google Play can return a canceled or failed checkout without a product ID.
bool isStreakUpdate(PurchaseDetails purchase) =>
    purchase.productID == _product ||
    (purchase.productID.isEmpty &&
        (purchase.status == PurchaseStatus.canceled ||
            purchase.status == PurchaseStatus.error));

class StreakStore {
  StreakStore(this.client);
  final ApiClient client;
  InAppPurchase get _store => InAppPurchase.instance;
  InAppPurchaseAndroidPlatformAddition get _android =>
      _store.getPlatformAddition<InAppPurchaseAndroidPlatformAddition>();

  Stream<PurchaseDetails> get updates =>
      _store.purchaseStream.expand((batch) => batch).where(isStreakUpdate);

  Future<RecoveryOffer?> offer() async {
    final response = await client.dio.get<Map<String, dynamic>>(_path);
    return RecoveryOffer.parse(
      response.data?['offer'] as Map<String, dynamic>?,
    );
  }

  Future<void> restart(RecoveryPrice price) async {
    await client.dio.post<void>('$_path/restart', data: {'token': price.token});
  }

  Future<ProductDetails?> product() async {
    if (!await _store.isAvailable()) return null;
    final result = await _store.queryProductDetails({_product});
    return result.productDetails.singleOrNull;
  }

  Future<bool> buy(ProductDetails product, RecoveryPrice price) =>
      _store.buyConsumable(
        purchaseParam: PurchaseParam(
          productDetails: product,
          applicationUserName: price.token,
        ),
        autoConsume: !Platform.isAndroid,
      );

  Future<void> resume() async {
    if (Platform.isAndroid) await _store.restorePurchases();
  }

  Future<void> redeem(PurchaseDetails purchase) async {
    final data = purchase.verificationData;
    await client.dio.post<void>(
      '$_path/redeem',
      data: purchase is GooglePlayPurchaseDetails
          ? {
              'receipt': data.localVerificationData,
              'signature': purchase.billingClientPurchase.signature,
            }
          : {'receipt': data.serverVerificationData},
    );
    if (purchase is GooglePlayPurchaseDetails) {
      final result = await _android.consumePurchase(purchase);
      if (result.responseCode != BillingResponse.ok &&
          result.responseCode != BillingResponse.itemNotOwned) {
        throw StateError('Purchase consumption failed');
      }
    } else if (purchase.pendingCompletePurchase) {
      await _store.completePurchase(purchase);
    }
  }
}
