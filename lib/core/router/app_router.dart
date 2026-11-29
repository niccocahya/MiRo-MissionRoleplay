import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

// Import widget custom navbar kita
import '../../shared/widgets/custom_bottom_nav_bar.dart';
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
import '../../features/setup/goal_and_notifications_pages.dart';
import '../../features/setup/more_children_page.dart';
import 'routes.dart';
import '../../features/identify/identify_page.dart';
import '../../features/home/home_page.dart';
import '../../features/missions/missions_page.dart';
import '../../features/progress/progress_page.dart';
import '../../features/profile/profile_page.dart';
import '../../features/notifications/notifications_page.dart';
import '../../features/dev/gallery_page.dart';

// Urutan 4 tab navbar bawah -- SATU sumber kebenaran dipakai router (buat
// nentuin tabIndex tiap rute, lihat appTabPage()) DAN CustomBottomNavBar
// (buat gambar navbar-nya sendiri) biar dua-duanya nggak bisa nyimpang.
const List<String> kTabRoutePaths = [
  '/home',
  '/missions',
  '/progress',
  '/profile',
];

class ScaffoldWithNavBar extends StatelessWidget {
  const ScaffoldWithNavBar({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // 1. Konten Halaman (Home, Missions, dll)
          Positioned.fill(child: child),

          // 2. Floating Bottom Nav Bar (Melayang di atas)
          const Positioned(
            bottom: 24, // Jarak dari bawah layar
            left: 0,
            right: 0,
            // BUKAN const — widget const dikanonikalisasi jadi 1 objek yang
            // sama persis tiap kali, jadi Flutter skip rebuild-nya walau
            // parent (ScaffoldWithNavBar) rebuild. Non-const di sini yang
            // bikin lingkaran penandanya (AnimatedPositioned di dalam
            // CustomBottomNavBar) bisa BERGESER pas ganti tab -- tiap
            // navigasi manggil build() lagi dengan `location` baru, dan itu
            // cuma kejadian kalau widget-nya beneran di-rebuild tiap kali.
            child: Center(child: CustomBottomNavBar()),
          ),
        ],
      ),
    );
  }
}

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
                  onPressed: () => context.go('/home'),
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
              key: state.pageKey, child: const ChildLearningStylePage(),),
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
        child: const ClassSetupPlaceholderPage(),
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
      path: '/notifications',
      pageBuilder: (context, state) =>
          appPage(key: state.pageKey, child: const NotificationsPage()),
    ),

    ShellRoute(
      builder: (context, state, child) => ScaffoldWithNavBar(child: child),
      routes: [
        GoRoute(
          path: '/home',
          pageBuilder: (context, state) => appTabPage(
            key: state.pageKey,
            tabIndex: 0,
            child: const HomePage(),
          ),
        ),
        GoRoute(
          path: '/missions',
          pageBuilder: (context, state) => appTabPage(
            key: state.pageKey,
            tabIndex: 1,
            child: MissionsPage(roleId: state.uri.queryParameters['role']),
          ),
        ),
        GoRoute(
          path: '/progress',
          pageBuilder: (context, state) => appTabPage(
            key: state.pageKey,
            tabIndex: 2,
            child: const ProgressPage(),
          ),
        ),
        GoRoute(
          path: '/profile',
          pageBuilder: (context, state) => appTabPage(
            key: state.pageKey,
            tabIndex: 3,
            child: const ProfilePage(),
          ),
        ),
      ],
    ),
  ],
);
