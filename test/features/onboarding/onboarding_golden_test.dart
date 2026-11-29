import 'package:flutter/widgets.dart';
import 'package:miro_app/core/providers/data_providers.dart';
import 'package:miro_app/data/models/models.dart';
import 'package:miro_app/data/repositories/auth_repository.dart';
import 'package:miro_app/data/repositories/fake_repositories.dart';
import 'package:miro_app/features/onboarding/account_type_page.dart';
import 'package:miro_app/features/onboarding/auth_page.dart';
import 'package:miro_app/features/onboarding/forgot_password_page.dart';
import 'package:miro_app/features/onboarding/language_page.dart';
import 'package:miro_app/features/onboarding/splash_page.dart';
import 'package:miro_app/features/setup/child_basic_page.dart';
import 'package:miro_app/features/setup/child_preferences_pages.dart';
import 'package:miro_app/features/setup/goal_and_notifications_pages.dart';
import 'package:miro_app/features/setup/notifications_permission_page.dart';
import 'package:miro_app/features/setup/more_children_page.dart';
import 'package:miro_app/features/setup/setup_draft.dart';

import '../../helpers/golden.dart';

/// Draft seperti di mockup: Rafi, 6 tahun, sudah memilih beberapa hal.
class _MockupDraft extends SetupDraftNotifier {
  @override
  SetupDraft build() => const SetupDraft(
        accountType: AccountType.parent,
        name: 'Rafi',
        age: 6,
        interests: ['gambar', 'baca'],
        learningStyles: ['visual', 'auditory'],
        focusSkills: ['motoric', 'creativity'],
      );
}

void main() {
  final data = FakeData(withChildren: false);
  final overrides = [
    setupDraftProvider.overrideWith(_MockupDraft.new),
    authRepositoryProvider.overrideWithValue(FakeAuthRepository()),
    accountRepositoryProvider.overrideWithValue(FakeAccountRepository(data)),
    childRepositoryProvider.overrideWithValue(FakeChildRepository(data)),
  ];
  const dir = '../../goldens/onboarding';

  final screens = <String, Widget Function()>{
    '14-splash': () => const SplashPage(autoNavigate: false),
    '23-bahasa': () => const LanguagePage(),
    '01-tipe-akun': () => const AccountTypePage(),
    '15-daftar': () => const AuthPage(),
    '15-masuk': () => const AuthPage(loginFirst: true),
    '43-lupa-sandi': () =>
        const ForgotPasswordPage(initialEmail: 'bunda.dinda@gmail.com'),
    '16-setup-anak': () => const ChildBasicPage(),
    '24-kesukaan': () => const ChildInterestsPage(),
    '25-gaya-belajar': () => const ChildLearningStylePage(),
    '26-keahlian': () => const ChildSkillsPage(),
    '27-tambah-anak': () => const MoreChildrenPage(),
    '17-target-harian': () => const DailyGoalPage(),
    '28-izin-notif': () => const NotificationsPermissionPage(),
  };

  for (final e in screens.entries) {
    goldenMatrix(e.key, e.value, goldensDir: dir, overrides: overrides);
  }
}
