import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/layout/miro_nav.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../profile/screens/memory_book_page.dart';

/// Urutan 4 tab (DECISIONS B2). Satu sumber untuk router dan navigasi.
const kShellTabs = [
  Routes.adventure,
  Routes.challenges,
  Routes.memories,
  Routes.profile,
];

/// Kerangka tab utama: isi tab + navigasi bawah 80 px (DESIGN_SYSTEM §7.11).
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.location, required this.child});

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final index = kShellTabs.indexWhere(location.startsWith);
    final name = ref.watch(accountProvider).value?.name ?? '';
    final initial = name.isEmpty ? '' : name.characters.first.toUpperCase();
    return Scaffold(
      backgroundColor: MiroColors.app,
      body: child,
      bottomNavigationBar: MiroBottomNav(
        index: index < 0 ? 0 : index,
        onTap: (i) => context.go(kShellTabs[i]),
        profileAvatar: (active) => MiroAvatar(
          size: 36,
          initial: initial,
          background: active ? MiroColors.coral100 : MiroColors.navy100,
          initialColor: active ? MiroColors.coral700 : MiroColors.navy700,
        ),
      ),
    );
  }
}

/// Tab Tantangan: dibangun di Fase 5 (10). Sementara pesan singkat.
class ChallengesSoonPage extends StatelessWidget {
  const ChallengesSoonPage({super.key});

  @override
  Widget build(BuildContext context) {
    return MiroScaffold(
      body: MiroEmptyState(
        illustration: const MascotImage(pose: MascotPose.wave, height: 140),
        title: context.tr('soon.challengesTitle'),
        body: context.tr('soon.challengesBody'),
      ),
    );
  }
}

/// Tab Memori: Memori v2 (09) dibangun di Fase 5. Sementara membuka buku
/// memori lama agar foto lama tetap bisa dilihat.
class MemoriesSoonPage extends ConsumerWidget {
  const MemoriesSoonPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kids = ref.watch(activeChildrenProvider).value ?? const [];
    return MiroScaffold(
      body: MiroEmptyState(
        illustration: const MascotImage(pose: MascotPose.main, height: 140),
        title: context.tr('soon.memoriesTitle'),
        body: context.tr('soon.memoriesBody'),
        actionLabel: kids.isEmpty ? null : context.tr('soon.memoriesCta'),
        onAction: kids.isEmpty
            ? null
            : () => Navigator.of(context, rootNavigator: true).push(
                  MaterialPageRoute<void>(
                    builder: (_) => MemoryBookPage(childId: kids.first.id),
                  ),
                ),
      ),
    );
  }
}

/// Layar Progres lama sebagai halaman biasa (bukan tab lagi, B2) sampai
/// Perkembangan anak (20) selesai. Fitur PDF laporan tetap ada (B11).
class LegacyPageWithBack extends StatelessWidget {
  const LegacyPageWithBack({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: MiroColors.app,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            MiroPageHeader(
              onBack: () => context.canPop()
                  ? context.pop()
                  : context.go(Routes.adventure),
            ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
