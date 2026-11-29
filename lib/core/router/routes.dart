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

  /// Tab utama (DECISIONS B2).
  static const adventure = '/adventure';
  static const challenges = '/challenges';
  static const memories = '/memories';
  static const profile = '/profile';

  /// Beranda = tab Petualangan.
  static const home = adventure;
  static const search = '/adventure/search';

  static const notificationsList = '/notifications';

  static String participants(String missionId) =>
      '/mission/$missionId/participants';
  static String play(String missionId) => '/mission/$missionId/play';
  static String capture(String missionId) => '/mission/$missionId/capture';
  static String done(String missionId) => '/mission/$missionId/done';
  static String reflect(String missionId) => '/mission/$missionId/reflect';
  static const levelUp = '/celebrate/level';
  static const newBadge = '/celebrate/badge';
  static const streakRestart = '/streak/restart';

  // Fase 5
  static const moment = '/memories/moment';
  static String collage(DateTime month, {String? momentId}) =>
      '/memories/collage?m=${month.year}-${month.month.toString().padLeft(2, '0')}'
      '${momentId == null ? '' : '&moment=${Uri.encodeQueryComponent(momentId)}'}';
  static const badges = '/badges';
  static const certificate = '/badges/certificate';
  static const growth = '/growth';

  // Fase 6
  static const editProfile = '/profile/edit';
  static const settings = '/settings';
  static const privacy = '/settings/privacy';
  static const plans = '/plans';
  static const children = '/profile/children';
  static const childEdit = '/profile/children/edit';
  static const companions = '/profile/companions';
  static const help = '/settings/help';

  // Fase 7
  static String classStart(String missionId) => '/mission/$missionId/class';
  static const classStats = '/class/stats';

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
