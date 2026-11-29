import 'dart:async';

/// Product ID langganan Paket Keluarga (sama di Play Console dan App Store
/// Connect). Uji coba 7 hari diatur di toko sebagai penawaran gratis.
const kFamilyMonthly = 'miro_plus_monthly';
const kFamilyYearly = 'miro_plus_yearly';
const kFamilyProducts = {kFamilyMonthly, kFamilyYearly};

/// Produk dari toko, dengan harga lokal yang sudah diformat toko.
class StoreProduct {
  const StoreProduct({required this.id, required this.price});

  final String id;
  final String price;
}

enum StorePurchaseStatus { pending, purchased, restored, canceled, error }

/// Satu kabar pembelian dari toko.
class StorePurchase {
  const StorePurchase({
    required this.productId,
    required this.status,
    this.token = '',
    this.platform = 'android',
    this.needsCompletion = false,
    this.handle,
  });

  final String productId;
  final StorePurchaseStatus status;

  /// Token Google Play atau data struk App Store, dikirim ke server.
  final String token;
  final String platform;
  final bool needsCompletion;

  /// Objek asli dari toko, hanya untuk `complete`.
  final Object? handle;
}

/// Toko aplikasi (Google Play / App Store).
abstract interface class BillingStore {
  Future<bool> available();
  Future<List<StoreProduct>> products(Set<String> ids);

  /// Mulai beli. `accountId` diteruskan ke toko (obfuscatedAccountId /
  /// appAccountToken) agar server bisa memastikan pembelian milik akun ini.
  Future<void> buy(String productId, String accountId);
  Future<void> restore();
  Stream<List<StorePurchase>> get purchases;

  /// Tandai selesai (acknowledge). Hanya setelah server memverifikasi.
  Future<void> complete(StorePurchase p);
}

/// Hasil verifikasi server.
class VerifiedPlan {
  const VerifiedPlan({
    required this.family,
    required this.status,
    this.expiresAt,
    this.trialEndsAt,
  });

  final bool family;
  final String status;
  final DateTime? expiresAt;
  final DateTime? trialEndsAt;
}

/// Server memeriksa pembelian ke toko lalu mengubah paket akun.
abstract interface class PurchaseVerifier {
  Future<VerifiedPlan> verify(StorePurchase p);
}

/// Toko palsu untuk tes dan galeri.
class FakeBillingStore implements BillingStore {
  FakeBillingStore({this.isAvailable = true});

  final bool isAvailable;
  final _ctl = StreamController<List<StorePurchase>>.broadcast();
  final completed = <String>[];
  final bought = <(String, String)>[];
  int restores = 0;

  void emit(List<StorePurchase> list) => _ctl.add(list);

  @override
  Future<bool> available() async => isAvailable;

  @override
  Future<List<StoreProduct>> products(Set<String> ids) async => [
        if (ids.contains(kFamilyYearly))
          const StoreProduct(id: kFamilyYearly, price: 'Rp299.000'),
        if (ids.contains(kFamilyMonthly))
          const StoreProduct(id: kFamilyMonthly, price: 'Rp39.000'),
      ];

  @override
  Future<void> buy(String productId, String accountId) async =>
      bought.add((productId, accountId));

  @override
  Future<void> restore() async => restores++;

  @override
  Stream<List<StorePurchase>> get purchases => _ctl.stream;

  @override
  Future<void> complete(StorePurchase p) async => completed.add(p.token);
}

class FakePurchaseVerifier implements PurchaseVerifier {
  FakePurchaseVerifier({this.error});

  Object? error;
  final verified = <String>[];

  @override
  Future<VerifiedPlan> verify(StorePurchase p) async {
    if (error case final e?) throw e;
    verified.add(p.token);
    return const VerifiedPlan(family: true, status: 'trial');
  }
}
