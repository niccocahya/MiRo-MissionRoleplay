import 'dart:io';

import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../repositories/repositories.dart';
import 'billing.dart';

/// Google Play Billing / App Store lewat `in_app_purchase`.
class InAppBillingStore implements BillingStore {
  InAppBillingStore([InAppPurchase? iap])
      : _iap = iap ?? InAppPurchase.instance;

  final InAppPurchase _iap;
  final _details = <String, ProductDetails>{};

  @override
  Future<bool> available() => _iap.isAvailable();

  @override
  Future<List<StoreProduct>> products(Set<String> ids) async {
    final res = await _iap.queryProductDetails(ids);
    for (final d in res.productDetails) {
      _details[d.id] = d;
    }
    return [
      for (final d in res.productDetails)
        StoreProduct(id: d.id, price: d.price),
    ];
  }

  @override
  Future<void> buy(String productId, String accountId) async {
    var d = _details[productId];
    if (d == null) {
      await products({productId});
      d = _details[productId];
    }
    if (d == null) throw const AppException(AppErrorCode.notFound);
    await _iap.buyNonConsumable(
      purchaseParam:
          PurchaseParam(productDetails: d, applicationUserName: accountId),
    );
  }

  @override
  Future<void> restore() => _iap.restorePurchases();

  @override
  Stream<List<StorePurchase>> get purchases => _iap.purchaseStream.map(
        (list) => [for (final p in list) _map(p)],
      );

  StorePurchase _map(PurchaseDetails p) => StorePurchase(
        productId: p.productID,
        status: switch (p.status) {
          PurchaseStatus.pending => StorePurchaseStatus.pending,
          PurchaseStatus.purchased => StorePurchaseStatus.purchased,
          PurchaseStatus.restored => StorePurchaseStatus.restored,
          PurchaseStatus.canceled => StorePurchaseStatus.canceled,
          PurchaseStatus.error => StorePurchaseStatus.error,
        },
        token: p.verificationData.serverVerificationData,
        platform: Platform.isIOS ? 'ios' : 'android',
        needsCompletion: p.pendingCompletePurchase,
        handle: p,
      );

  @override
  Future<void> complete(StorePurchase p) async {
    if (p.handle case final PurchaseDetails d when d.pendingCompletePurchase) {
      await _iap.completePurchase(d);
    }
  }
}

/// Verifikasi lewat Edge Function `verify-purchase` (service role di server;
/// klien tidak pernah menulis kolom paket, migrasi 0015).
class SupabasePurchaseVerifier implements PurchaseVerifier {
  @override
  Future<VerifiedPlan> verify(StorePurchase p) async {
    final FunctionResponse res;
    try {
      res = await Supabase.instance.client.functions.invoke(
        'verify-purchase',
        body: {
          'platform': p.platform,
          'productId': p.productId,
          'token': p.token,
        },
      );
    } on FunctionException catch (e) {
      throw AppException(
        e.status == 401 ? AppErrorCode.auth : AppErrorCode.unknown,
        'verify-purchase ${e.status}',
      );
    } on SocketException {
      throw const AppException(AppErrorCode.offline);
    } on Exception catch (e) {
      if (e.runtimeType.toString() == 'ClientException') {
        throw const AppException(AppErrorCode.offline);
      }
      rethrow;
    }
    final j = res.data;
    if (j is! Map) throw const AppException(AppErrorCode.unknown);
    return VerifiedPlan(
      family: j['plan'] == 'family',
      status: '${j['status'] ?? ''}',
      expiresAt: DateTime.tryParse('${j['expiresAt'] ?? ''}'),
      trialEndsAt: DateTime.tryParse('${j['trialEndsAt'] ?? ''}'),
    );
  }
}
