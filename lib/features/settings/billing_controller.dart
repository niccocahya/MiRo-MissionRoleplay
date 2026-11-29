import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/providers/data_providers.dart';
import '../../data/billing/billing.dart';
import '../../data/billing/store_billing.dart';
import '../../data/repositories/repositories.dart';

final billingStoreProvider =
    Provider<BillingStore>((ref) => InAppBillingStore());
final purchaseVerifierProvider =
    Provider<PurchaseVerifier>((ref) => SupabasePurchaseVerifier());

enum BillingIssue { unavailable, offline, failed }

class BillingState {
  const BillingState({
    this.prices = const {},
    this.busy = false,
    this.issue,
    this.activated = false,
  });

  /// Harga lokal dari toko per product ID (kosong = pakai harga contoh).
  final Map<String, String> prices;
  final bool busy;
  final BillingIssue? issue;

  /// Server baru saja mengaktifkan Paket Keluarga.
  final bool activated;

  BillingState copyWith({
    Map<String, String>? prices,
    bool? busy,
    BillingIssue? issue,
    bool clearIssue = false,
    bool? activated,
  }) =>
      BillingState(
        prices: prices ?? this.prices,
        busy: busy ?? this.busy,
        issue: clearIssue ? null : issue ?? this.issue,
        activated: activated ?? this.activated,
      );
}

/// Langganan Paket Keluarga (Fase 8). Paket hanya aktif setelah server
/// memverifikasi pembelian; pembelian baru ditandai selesai setelah itu, jadi
/// pembelian yang gagal diverifikasi (misalnya offline) dikirim ulang toko
/// saat app dibuka lagi.
class BillingController extends Notifier<BillingState> {
  StreamSubscription<List<StorePurchase>>? _sub;

  BillingStore get _store => ref.read(billingStoreProvider);

  @override
  BillingState build() {
    _sub = _store.purchases.listen(
      _onPurchases,
      onError: (Object _) =>
          state = state.copyWith(busy: false, issue: BillingIssue.failed),
    );
    ref.onDispose(() => _sub?.cancel());
    Future.microtask(_loadPrices);
    return const BillingState();
  }

  Future<void> _loadPrices() async {
    try {
      if (!await _store.available()) return;
      final list = await _store.products(kFamilyProducts);
      state = state.copyWith(prices: {for (final p in list) p.id: p.price});
    } catch (_) {
      // Harga contoh tetap tampil; tombol akan melapor bila toko tidak siap.
    }
  }

  Future<void> buy({required bool yearly}) async {
    if (state.busy) return; // aksi ganda (QA §5)
    final account = ref.read(accountProvider).value;
    if (account == null) return;
    state = state.copyWith(busy: true, clearIssue: true);
    try {
      if (!await _store.available()) {
        state = state.copyWith(busy: false, issue: BillingIssue.unavailable);
        return;
      }
      await _store.buy(yearly ? kFamilyYearly : kFamilyMonthly, account.id);
    } catch (_) {
      state = state.copyWith(busy: false, issue: BillingIssue.unavailable);
    }
  }

  Future<void> restore() async {
    if (state.busy) return;
    state = state.copyWith(busy: true, clearIssue: true);
    try {
      await _store.restore();
    } catch (_) {
      state = state.copyWith(issue: BillingIssue.unavailable);
    } finally {
      state = state.copyWith(busy: false);
    }
  }

  void clearIssue() => state = state.copyWith(clearIssue: true);

  Future<void> _onPurchases(List<StorePurchase> list) async {
    for (final p in list.where((p) => kFamilyProducts.contains(p.productId))) {
      switch (p.status) {
        case StorePurchaseStatus.pending:
          state = state.copyWith(busy: true);
        case StorePurchaseStatus.canceled:
        case StorePurchaseStatus.error:
          if (p.needsCompletion) await _store.complete(p);
          state = state.copyWith(
            busy: false,
            issue: p.status == StorePurchaseStatus.error
                ? BillingIssue.failed
                : null,
          );
        case StorePurchaseStatus.purchased:
        case StorePurchaseStatus.restored:
          await _verify(p);
      }
    }
  }

  Future<void> _verify(StorePurchase p) async {
    state = state.copyWith(busy: true);
    try {
      final plan = await ref.read(purchaseVerifierProvider).verify(p);
      await _store.complete(p);
      ref.invalidate(accountProvider);
      state = state.copyWith(busy: false, activated: plan.family);
    } on AppException catch (e) {
      state = state.copyWith(
        busy: false,
        issue: e.code == AppErrorCode.offline
            ? BillingIssue.offline
            : BillingIssue.failed,
      );
    } catch (_) {
      state = state.copyWith(busy: false, issue: BillingIssue.failed);
    }
  }
}

final billingProvider = NotifierProvider<BillingController, BillingState>(
  BillingController.new,
);
