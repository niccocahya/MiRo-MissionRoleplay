import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/layout/miro_nav.dart';
import '../../shared/widgets/miro_avatar.dart';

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
