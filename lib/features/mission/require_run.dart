import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import 'mission_run_controller.dart';

/// Rute sesi misi (04 sampai 31) hanya masuk akal saat ada sesi aktif.
/// Dibuka tanpa sesi (app dimulai ulang, tautan lama): kembali ke Beranda,
/// yang menawarkan "Lanjutkan misi?" bila ada draf.
class RequireRun extends ConsumerWidget {
  const RequireRun({super.key, required this.child, this.needSaved = false});

  final Widget child;

  /// Layar 21 dan 31 butuh hasil yang sudah tersimpan.
  final bool needSaved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final run = ref.watch(missionRunProvider);
    final ok = run != null && (!needSaved || run.saved != null);
    // Tombol kembali sistem tidak boleh menutup app atau membuang sesi
    // tanpa konfirmasi; tiap layar punya tombol kembali/keluar sendiri.
    if (ok) return PopScope(canPop: false, child: child);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Rute yang sudah ditinggalkan (selesai lalu pindah) tidak ikut
      // mengalihkan.
      if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
        context.goBack(Routes.adventure);
      }
    });
    return const ColoredBox(color: MiroColors.app);
  }
}
