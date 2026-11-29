import '../../data/repositories/auth_repository.dart';

/// Path route v2 (ARCHITECTURE §3, design/SCREENS.md). Satu tempat agar
/// layar tidak menulis path sendiri-sendiri.
abstract final class Routes {
  static const splash = '/';
  static const language = '/welcome/language';
  static const accountType = '/welcome/account-type';
  static const auth = '/auth';
  static const forgot = '/auth/forgot';
  static const setupChild = '/setup/child';
  static const setupInterests = '/setup/child/interests';
  static const setupLearning = '/setup/child/learning-style';
  static const setupSkills = '/setup/child/skills';
  static const moreChildren = '/setup/more-children';
  static const dailyGoal = '/setup/daily-goal';
  static const notifications = '/setup/notifications';
  static const setupClass = '/setup/class';

  /// Beranda. Sampai Fase 4 selesai masih Beranda lama (`/home`).
  static const home = '/home';

  static String forDestination(AuthDestination d) => switch (d) {
        AuthDestination.language => language,
        AuthDestination.welcome => accountType,
        AuthDestination.setupChild => setupChild,
        AuthDestination.setupClass => setupClass,
        AuthDestination.home => home,
      };
}

/// Langkah onboarding untuk lesson bar (mockup 01 "2 dari 7", 15 "3 dari
/// 7"). Setup anak (16, 24, 25, 26) berbagi langkah 4 dengan sub-langkah.
abstract final class OnboardingSteps {
  static const total = 7;
  static const language = 1.0;
  static const accountType = 2.0;
  static const auth = 3.0;
  static const child = 4.0;
  static const interests = 4.25;
  static const learning = 4.5;
  static const skills = 4.75;
  static const moreChildren = 5.0;
  static const dailyGoal = 6.0;
  static const notifications = 7.0;
}
