import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:miro_app/core/providers/data_providers.dart';
import 'package:miro_app/data/billing/billing.dart';
import 'package:miro_app/data/models/models.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/data/repositories/repositories.dart';
import 'package:miro_app/features/settings/billing_controller.dart';

void main() {
  late FakeBillingStore store;
  late FakePurchaseVerifier verifier;
  late ProviderContainer c;

  setUp(() async {
    store = FakeBillingStore();
    verifier = FakePurchaseVerifier();
    c = ProviderContainer(
      overrides: [
        accountRepositoryProvider
            .overrideWithValue(FakeAccountRepository(FakeData())),
        billingStoreProvider.overrideWithValue(store),
        purchaseVerifierProvider.overrideWithValue(verifier),
      ],
    );
    addTearDown(c.dispose);
    c.listen(billingProvider, (_, __) {});
    await c.read(accountProvider.future);
    await pumpEventQueue();
  });

  const bought = StorePurchase(
    productId: kFamilyYearly,
    status: StorePurchaseStatus.purchased,
    token: 'tok-1',
    needsCompletion: true,
  );

  test('harga dari toko dimuat', () {
    expect(c.read(billingProvider).prices[kFamilyYearly], 'Rp299.000');
  });

  test('beli: akun diteruskan ke toko, aksi ganda diabaikan', () async {
    await c.read(billingProvider.notifier).buy(yearly: true);
    await c.read(billingProvider.notifier).buy(yearly: false);
    expect(store.bought, [(kFamilyYearly, 'acc-dinda')]);
    expect(c.read(billingProvider).busy, isTrue);
  });

  test('pembelian diverifikasi server dulu, baru ditandai selesai', () async {
    store.emit([bought]);
    await pumpEventQueue();
    expect(verifier.verified, ['tok-1']);
    expect(store.completed, ['tok-1']);
    final s = c.read(billingProvider);
    expect(s.activated, isTrue);
    expect(s.busy, isFalse);
  });

  test('offline saat verifikasi: tidak ditandai selesai (dikirim ulang toko)',
      () async {
    verifier.error = const AppException(AppErrorCode.offline);
    store.emit([bought]);
    await pumpEventQueue();
    expect(store.completed, isEmpty);
    expect(c.read(billingProvider).issue, BillingIssue.offline);
    expect(c.read(billingProvider).activated, isFalse);
  });

  test('dibatalkan: tidak ada verifikasi, tidak sibuk', () async {
    await c.read(billingProvider.notifier).buy(yearly: true);
    store.emit([
      const StorePurchase(
        productId: kFamilyYearly,
        status: StorePurchaseStatus.canceled,
      ),
    ]);
    await pumpEventQueue();
    expect(verifier.verified, isEmpty);
    expect(c.read(billingProvider).busy, isFalse);
    expect(c.read(billingProvider).issue, isNull);
  });

  test('produk lain diabaikan', () async {
    store.emit([
      const StorePurchase(
        productId: 'lain',
        status: StorePurchaseStatus.purchased,
        token: 'x',
      ),
    ]);
    await pumpEventQueue();
    expect(verifier.verified, isEmpty);
  });

  group('Account plan', () {
    final past = DateTime.now().subtract(const Duration(days: 1));
    final future = DateTime.now().add(const Duration(days: 5));
    Account read(Map<String, Object?> extra) =>
        Account.fromJson({'id': 'a', 'full_name': 'A', ...extra});

    test('langganan habis dibaca Gratis, juga dari cache', () {
      final a = read({
        'plan': 'family',
        'plan_source': 'store',
        'plan_expires_at': past.toIso8601String(),
      });
      expect(a.plan, Plan.free);
    });

    test('uji coba berjalan tetap Keluarga dengan tanggalnya', () {
      final a = read({
        'plan': 'family',
        'plan_source': 'store',
        'plan_expires_at': future.toIso8601String(),
        'trial_ends_at': future.toIso8601String(),
      });
      expect(a.plan, Plan.family);
      expect(a.trialEndsAt, isNotNull);
    });

    test('legacy tidak pernah turun (H1)', () {
      final a = read({
        'plan': 'family',
        'plan_source': 'legacy',
        'plan_expires_at': past.toIso8601String(),
      });
      expect(a.plan, Plan.family);
    });
  });
}
