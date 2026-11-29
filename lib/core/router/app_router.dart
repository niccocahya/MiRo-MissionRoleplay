import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/models/models.dart';
import '../../features/adventure/adventure_page.dart';
import '../../features/adventure/adventure_providers.dart';
import '../../features/adventure/search_page.dart';
import '../../features/badges/badge_providers.dart';
import '../../features/badges/badges_page.dart';
import '../../features/badges/certificate_page.dart';
import '../../features/challenges/challenges_page.dart';
import '../../features/classroom/class_start_page.dart';
import '../../features/classroom/class_stats_page.dart';
import '../../features/growth/growth_page.dart';
import '../../features/memories/collage_page.dart';
import '../../features/memories/memories_page.dart';
import '../../features/memories/moment_detail_page.dart';
import '../../data/repositories/phase5_repositories.dart';
import '../../features/celebrate/level_up_page.dart';
import '../../features/celebrate/new_badge_page.dart';
import '../../features/celebrate/streak_restart_page.dart';
import '../../features/mission/capture_page.dart';
import '../../features/mission/done_page.dart';
import '../../features/mission/participants_page.dart';
import '../../features/mission/play_page.dart';
import '../../features/mission/reflect_page.dart';
import '../../features/mission/require_run.dart';
import '../../features/shell/app_shell.dart';
import '../providers/language_provider.dart';
import '../theme/app_colors.dart';
import 'app_page_transition.dart';

// Import semua halaman
import '../../features/onboarding/account_type_page.dart';
import '../../features/onboarding/auth_page.dart';
import '../../features/onboarding/forgot_password_page.dart';
import '../../features/onboarding/language_page.dart';
import '../../features/onboarding/splash_page.dart';
import '../../features/setup/child_basic_page.dart';
import '../../features/setup/child_preferences_pages.dart';
import '../../features/setup/class_setup_page.dart';
import '../../features/setup/goal_and_notifications_pages.dart';
import '../../features/setup/notifications_permission_page.dart';
import '../../features/setup/more_children_page.dart';
import 'routes.dart';
import '../../features/identify/identify_page.dart';
import '../../features/help/help_center_page.dart';
import '../../features/profile/child_edit_page.dart';
import '../../features/profile/children_page.dart';
import '../../features/profile/companions_page.dart';
import '../../features/profile/edit_profile_page.dart';
import '../../features/profile/profile_home_page.dart';
import '../../features/settings/privacy_page.dart';
import '../../features/settings/settings_page.dart';
import '../../features/notifications/inbox_page.dart';
import '../../features/settings/plans_page.dart';
import '../../features/dev/gallery_page.dart';

/// Tab navigasi bawah v2 (DECISIONS B2). Nama lama dipertahankan untuk
/// `custom_bottom_nav_bar.dart` lama (tidak dipakai lagi, dihapus Fase 9).
const List<String> kTabRoutePaths = kShellTabs;

// Dulu nggak ada errorBuilder sama sekali -- rute yang nggak cocok (link
// notifikasi yang salah ketik, deep link lama/rusak, dst.) jatuh ke
// halaman error bawaan GoRouter, yang gayanya generic Material dan nggak
// nyambung sama tampilan MiRO sama sekali.
class _RouteNotFoundPage extends ConsumerWidget {
  const _RouteNotFoundPage();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lang = ref.watch(languageProvider);
    final isId = lang == 'id';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.explore_off_rounded,
                  size: 64,
                  color: AppColors.primaryLighter,
                ),
                const SizedBox(height: 16),
                Text(
                  isId ? "Halaman nggak ketemu" : "Page not found",
                  style: const TextStyle(
                    color: AppColors.primary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  isId
                      ? "Sepertinya kamu nyasar. Yuk balik ke beranda."
                      : "Looks like you took a wrong turn. Let's head back home.",
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.primary.withValues(alpha: 0.6),
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 24),
                ElevatedButton(
                  onPressed: () => context.go(Routes.adventure),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(30),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 32,
                      vertical: 14,
                    ),
                  ),
                  child: Text(
                    isId ? "Ke Beranda" : "Go Home",
                    style: const TextStyle(color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Dipakai widget yang dirender DI LUAR tree Navigator utama (Mink
// penguin_chat_bot.dart, ditaruh sebagai SAUDARA `child` di
// MaterialApp.builder, bukan turunannya -- lihat catatan panjang di
// main.dart). Widget begitu nggak kebagian Navigator/Overlay dari mana
// pun secara alami, jadi showDialog/Navigator.of dari dalamnya bakal
// error "No Navigator found". Key ini kasih jalan buat manggil
// `rootNavigatorKey.currentContext!` sebagai context pengganti yang
// BENERAN turunan Navigator asli.
final GlobalKey<NavigatorState> rootNavigatorKey = GlobalKey<NavigatorState>();

// ==================== ROUTER UTAMA ====================
// Semua rute pakai transisi yang sama (lihat app_page_transition.dart) biar
// pindah tab & pindah halaman berasa konsisten, bukan potongan kasar di
// beberapa tempat dan slide di tempat lain.
final GoRouter router = GoRouter(
  navigatorKey: rootNavigatorKey,
  initialLocation: Routes.splash,
  errorBuilder: (context, state) => const _RouteNotFoundPage(),
  routes: [
    // ==================== ONBOARDING v2 (Fase 3) ====================
    GoRoute(
      path: Routes.splash,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const SplashPage()),
    ),
    GoRoute(
      path: Routes.language,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const LanguagePage()),
    ),
    GoRoute(
      path: Routes.accountType,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const AccountTypePage()),
    ),
    GoRoute(
      path: Routes.auth,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child:
            AuthPage(loginFirst: state.uri.queryParameters['mode'] == 'login'),
      ),
      routes: [
        GoRoute(
          path: 'forgot',
          pageBuilder: (context, state) => appPage(
            key: state.pageKey,
            child: ForgotPasswordPage(
              initialEmail: state.uri.queryParameters['email'] ?? '',
            ),
          ),
        ),
      ],
    ),
    GoRoute(
      path: Routes.setupChild,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const ChildBasicPage()),
      routes: [
        GoRoute(
          path: 'interests',
          pageBuilder: (context, state) =>
              appPage(key: state.pageKey, child: const ChildInterestsPage()),
        ),
        GoRoute(
          path: 'learning-style',
          pageBuilder: (context, state) => appPage(
            key: state.pageKey,
            child: const ChildLearningStylePage(),
          ),
        ),
        GoRoute(
          path: 'skills',
          pageBuilder: (context, state) =>
              appPage(key: state.pageKey, child: const ChildSkillsPage()),
        ),
      ],
    ),
    GoRoute(
      path: Routes.moreChildren,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const MoreChildrenPage()),
    ),
    GoRoute(
      path: Routes.dailyGoal,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const DailyGoalPage()),
    ),
    GoRoute(
      path: Routes.notifications,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: const NotificationsPermissionPage(),
      ),
    ),
    GoRoute(
      path: Routes.setupClass,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: ClassSetupPage(
          fromOnboarding: state.uri.queryParameters['add'] != '1',
        ),
      ),
    ),

    // ==================== RUTE LAMA (dialihkan) ====================
    // Keluar akun di layar lama memanggil /onboarding: kembali ke Splash,
    // yang menentukan layar berikutnya (ARCHITECTURE §3).
    GoRoute(path: '/onboarding', redirect: (context, state) => Routes.splash),
    // /identify?mode=add (tambah anak dari Profil lama) tetap memakai layar
    // lama sampai Kelola anak v2 selesai (Fase 6); onboarding anak pertama
    // dialihkan ke setup v2.
    GoRoute(
      path: '/identify',
      redirect: (context, state) =>
          state.uri.queryParameters['mode'] == 'add' ? null : Routes.setupChild,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: const IdentifyPage(isAddingChild: true),
      ),
    ),

    // Galeri widget v2 (COMPONENTS §7): hanya ada di build debug.
    if (kDebugMode)
      GoRoute(
        path: '/dev/gallery',
        pageBuilder: (context, state) =>
            appPage(key: state.pageKey, child: const GalleryPage()),
      ),

    // Rute Notifikasi diletakkan di luar ShellRoute agar menutupi Bottom Nav Bar saat dibuka
    GoRoute(
      path: Routes.notificationsList,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const InboxPage()),
    ),

    // Rute lama Beranda/Misi (B2) → Petualangan.
    GoRoute(path: '/home', redirect: (context, state) => Routes.adventure),
    GoRoute(path: '/missions', redirect: (context, state) => Routes.adventure),
    GoRoute(
      path: Routes.search,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const SearchPage()),
    ),

    // ==================== LOOP MISI (Fase 4) ====================
    GoRoute(
      path: '/mission/:id/participants',
      redirect: (context, state) =>
          state.extra is MissionData ? null : Routes.adventure,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: ParticipantsPage(mission: state.extra! as MissionData),
      ),
    ),
    GoRoute(
      path: '/mission/:id/class',
      redirect: (context, state) =>
          state.extra is MissionData ? null : Routes.adventure,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: ClassStartPage(mission: state.extra! as MissionData),
      ),
    ),
    GoRoute(
      path: '/mission/:id/play',
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: const RequireRun(child: PlayPage()),
      ),
    ),
    GoRoute(
      path: '/mission/:id/capture',
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: const RequireRun(child: CapturePage()),
      ),
    ),
    GoRoute(
      path: '/mission/:id/done',
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: const RequireRun(child: DonePage()),
      ),
    ),
    GoRoute(
      path: '/mission/:id/reflect',
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: const RequireRun(child: ReflectPage()),
      ),
    ),
    GoRoute(
      path: Routes.levelUp,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: const RequireRun(needSaved: true, child: LevelUpPage()),
      ),
    ),
    GoRoute(
      path: Routes.newBadge,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: const RequireRun(needSaved: true, child: NewBadgePage()),
      ),
    ),
    GoRoute(
      path: Routes.streakRestart,
      redirect: (context, state) =>
          state.extra is StreakView ? null : Routes.adventure,
      pageBuilder: (context, state) {
        final v = state.extra! as StreakView;
        return appPage(
          key: state.pageKey,
          child: StreakRestartPage(
            brokenCount: v.brokenCount,
            week: v.state.week,
          ),
        );
      },
    ),

    // ==================== FASE 5 ====================
    GoRoute(
      path: Routes.moment,
      redirect: (context, state) =>
          state.extra is Moment ? null : Routes.memories,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: MomentDetailPage(moment: state.extra! as Moment),
      ),
    ),
    GoRoute(
      path: '/memories/collage',
      pageBuilder: (context, state) {
        final m = RegExp(r'^(\d{4})-(\d{2})$')
            .firstMatch(state.uri.queryParameters['m'] ?? '');
        final now = DateTime.now();
        final month = m == null
            ? DateTime.utc(now.year, now.month)
            : DateTime.utc(int.parse(m[1]!), int.parse(m[2]!));
        return appPage(
          key: state.pageKey,
          child: CollagePage(
            month: month,
            momentId: state.uri.queryParameters['moment'],
          ),
        );
      },
    ),
    GoRoute(
      path: Routes.badges,
      redirect: (context, state) =>
          state.extra is ChildProfile ? null : Routes.profile,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: BadgesPage(child: state.extra! as ChildProfile),
      ),
    ),
    GoRoute(
      path: Routes.certificate,
      redirect: (context, state) =>
          state.extra is (ChildProfile, CertificateInfo)
              ? null
              : Routes.profile,
      pageBuilder: (context, state) {
        final (child, cert) = state.extra! as (ChildProfile, CertificateInfo);
        return appPage(
          key: state.pageKey,
          child: CertificatePage(child: child, cert: cert),
        );
      },
    ),
    GoRoute(
      path: Routes.growth,
      redirect: (context, state) =>
          state.extra is ChildProfile ? null : Routes.profile,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: GrowthPage(child: state.extra! as ChildProfile),
      ),
    ),

    // ==================== FASE 6 ====================
    GoRoute(
      path: Routes.editProfile,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const EditProfilePage()),
    ),
    GoRoute(
      path: Routes.classStats,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const ClassStatsPage()),
    ),
    GoRoute(
      path: Routes.plans,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const PlansPage()),
    ),
    GoRoute(
      path: Routes.children,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const ChildrenPage()),
    ),
    GoRoute(
      path: Routes.childEdit,
      redirect: (context, state) =>
          state.extra is ChildProfile ? null : Routes.children,
      pageBuilder: (context, state) => appPage(
        key: state.pageKey,
        child: ChildEditPage(child: state.extra! as ChildProfile),
      ),
    ),
    GoRoute(
      path: Routes.companions,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const CompanionsPage()),
    ),
    GoRoute(
      path: Routes.settings,
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const SettingsPage()),
      routes: [
        GoRoute(
          path: 'privacy',
          pageBuilder: (context, state) =>
              appPage(key: state.pageKey, child: const PrivacyPage()),
        ),
        GoRoute(
          path: 'help',
          pageBuilder: (context, state) =>
              appPage(key: state.pageKey, child: const HelpCenterPage()),
        ),
      ],
    ),

    // ==================== TAB UTAMA (B2) ====================
    ShellRoute(
      builder: (context, state, child) =>
          AppShell(location: state.uri.path, child: child),
      routes: [
        GoRoute(
          path: Routes.adventure,
          pageBuilder: (context, state) => appTabPage(
            key: state.pageKey,
            tabIndex: 0,
            child: const AdventurePage(),
          ),
        ),
        GoRoute(
          path: Routes.challenges,
          pageBuilder: (context, state) => appTabPage(
            key: state.pageKey,
            tabIndex: 1,
            child: const ChallengesPage(),
          ),
        ),
        GoRoute(
          path: Routes.memories,
          pageBuilder: (context, state) => appTabPage(
            key: state.pageKey,
            tabIndex: 2,
            child: const MemoriesPage(),
          ),
        ),
        GoRoute(
          path: Routes.profile,
          pageBuilder: (context, state) => appTabPage(
            key: state.pageKey,
            tabIndex: 3,
            child: const ProfileHomePage(),
          ),
        ),
      ],
    ),
  ],
);
