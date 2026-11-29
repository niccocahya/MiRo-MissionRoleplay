import 'package:flutter/material.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:miro_app/core/providers/data_providers.dart';
import 'package:miro_app/data/billing/billing.dart';
import 'package:miro_app/data/models/models.dart';
import 'package:miro_app/data/repositories/account_actions.dart';
import 'package:miro_app/data/repositories/companion_repository.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/features/adventure/adventure_page.dart';
import 'package:miro_app/features/notifications/inbox_page.dart';
import 'package:miro_app/features/profile/child_edit_page.dart';
import 'package:miro_app/features/profile/children_page.dart';
import 'package:miro_app/features/profile/companions_page.dart';
import 'package:miro_app/features/profile/edit_profile_page.dart';
import 'package:miro_app/features/profile/profile_home_page.dart';
import 'package:miro_app/features/settings/billing_controller.dart';
import 'package:miro_app/features/settings/plans_page.dart';
import 'package:miro_app/features/settings/privacy_page.dart';
import 'package:miro_app/features/settings/settings_page.dart';
import 'package:miro_app/shared/sheets/type_confirm_sheet.dart';

import '../../helpers/golden.dart';
import '../adventure/adventure_golden_test.dart'
    show SheetHost, adventureOverrides;

FakeData freeData() {
  final d = FakeData();
  final a = d.account;
  d.account = Account(
    id: a.id,
    name: a.name,
    email: a.email,
    plan: Plan.free,
    dailyGoalMinutes: a.dailyGoalMinutes,
    fish: a.fish,
    honorific: a.honorific,
  );
  return d;
}

List<Override> phase6Overrides(
  FakeData d, {
  AccountActions? actions,
  BillingStore? store,
  PurchaseVerifier? verifier,
}) =>
    [
      ...adventureOverrides(d),
      billingStoreProvider.overrideWithValue(store ?? FakeBillingStore()),
      purchaseVerifierProvider
          .overrideWithValue(verifier ?? FakePurchaseVerifier()),
      accountActionsProvider.overrideWithValue(actions ?? FakeAccountActions()),
      companionRepositoryProvider.overrideWithValue(FakeCompanionRepository()),
      inboxMarkReadProvider.overrideWithValue((_) async {}),
      inboxProvider.overrideWithValue([
        InboxItem(
          id: 'n1',
          type: 'mission_completed',
          titleId: 'Misi Selesai!',
          titleEn: 'Mission Completed!',
          bodyId: 'Membuat Bola Biskuit berhasil diselesaikan, +30 XP.',
          bodyEn: 'Mission completed, +30 XP.',
          at: d.now.subtract(const Duration(hours: 1)),
          isRead: false,
        ),
        InboxItem(
          id: 'n2',
          type: 'achievement',
          titleId: 'Lencana Baru!',
          titleEn: 'New Badge!',
          bodyId: 'Dapat lencana Koki Rajin.',
          bodyEn: 'Earned the Busy Chef badge.',
          at: d.now.subtract(const Duration(days: 2)),
          isRead: true,
        ),
      ]),
    ];

void main() {
  const dir = '../../goldens/profile';
  final d = FakeData();
  final screens = <String, Widget Function()>{
    '06-profil': () => const ProfileHomePage(),
    '44-ubah-profil': () => const EditProfilePage(),
    '36-kelola-anak': () => const ChildrenPage(),
    '39-ubah-anak': () => ChildEditPage(child: d.children.first),
    '41-pendamping': () => const CompanionsPage(),
    '37-pengaturan': () => const SettingsPage(),
    '42-privasi': () => const PrivacyPage(),
    '38-paket-keluarga-aktif': () => const PlansPage(),
    '54-notifikasi': () => const InboxPage(),
    '40-hapus-anak': () => SheetHost(
          open: (c) => showTypeConfirmSheet(
            c,
            title: 'Hapus profil Rafi?',
            body: 'Yang ikut terhapus permanen dan tidak bisa dikembalikan:',
            word: 'RAFI',
            confirmLabel: 'HAPUS',
          ),
        ),
  };
  for (final e in screens.entries) {
    goldenMatrix(
      e.key,
      e.value,
      goldensDir: dir,
      overrides: phase6Overrides(FakeData()),
    );
  }
  goldenMatrix(
    '38-paket',
    () => const PlansPage(),
    goldensDir: dir,
    overrides: phase6Overrides(freeData()),
  );
  goldenMatrix(
    '46-peran-terkunci',
    () => const AdventurePage(),
    goldensDir: dir,
    overrides: phase6Overrides(freeData()),
  );
}
