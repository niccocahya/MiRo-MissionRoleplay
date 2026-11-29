import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/utils/miro_date.dart';
import '../../data/repositories/class_repository.dart';
import '../../shared/sheets/class_switcher_sheet.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_list.dart';
import '../setup/class_setup_page.dart';

/// Sesi selesai satu kelas.
final classRunsProvider = FutureProvider.family<List<ClassRunRecord>, String>(
  (ref, id) {
    ref.watch(missionProgressProvider); // muat ulang setelah sesi tersimpan
    return ref.watch(classRepositoryProvider).runs(id);
  },
);

/// Buka sheet Pilih kelas (52).
Future<void> openClassSwitcher(BuildContext context, WidgetRef ref) async {
  final state = await ref.read(classesProvider.future);
  final current = ref.read(activeClassIdProvider).value;
  if (!context.mounted) return;
  final picked = await showClassSwitcherSheet(
    context,
    classes: state.classes,
    current: current,
    ageLabel: (r) => classAgeLabel(context, r),
    onAdd: () => context.push('${Routes.setupClass}?add=1'),
  );
  if (picked != null) {
    await ref.read(activeClassIdProvider.notifier).select(picked);
  }
}

/// Bagian atas Beranda Guru (HANDOFF 12): 3 tile (level kelas, siswa,
/// sesi minggu ini) + tautan Statistik kelas. Tanpa data siswa.
class TeacherClassHeader extends ConsumerWidget {
  const TeacherClassHeader({super.key, required this.classroom});

  final Classroom classroom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final runs = ref.watch(classRunsProvider(classroom.id)).value ?? const [];
    final today = MiroDate.dayOf(ref.watch(clockProvider)());
    final weekStart = MiroDate.weekStart(today);
    final week = runs
        .where((r) => !MiroDate.dayOf(r.completedAt).isBefore(weekStart))
        .length;

    Widget tile(String value, String label) => Expanded(
          child: MiroCard(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value, style: MiroText.h3),
                Text(
                  label,
                  style: MiroText.label.copyWith(color: MiroColors.ink2),
                ),
              ],
            ),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              tile('${classroom.level.level}', context.tr('thome.level')),
              const SizedBox(width: 10),
              tile('${classroom.estStudents}', context.tr('thome.students')),
              const SizedBox(width: 10),
              tile('$week', context.tr('thome.weekSessions')),
            ],
          ),
        ),
        const SizedBox(height: MiroSpace.x3),
        MiroListGroup(
          children: [
            MiroListRow(
              icon: PhosphorIcons.chartBar(PhosphorIconsStyle.bold),
              tone: MiroListTone.teacher,
              title: context.tr('thome.stats'),
              onTap: () => context.push(Routes.classStats),
            ),
          ],
        ),
      ],
    );
  }
}

/// Akun Guru tanpa kelas, atau sebelum migrasi kelas diterapkan.
class TeacherNoClass extends StatelessWidget {
  const TeacherNoClass({super.key, required this.serverReady});

  final bool serverReady;

  @override
  Widget build(BuildContext context) {
    if (!serverReady) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: MiroSpace.x5),
        child: MiroBanner(
          tone: MiroBannerTone.cream,
          icon: PhosphorIcons.hourglass(PhosphorIconsStyle.bold),
          message: context.tr('class.serverWait'),
        ),
      );
    }
    return MiroEmptyState(
      illustration: const MascotImage(pose: MascotPose.teacherWin, height: 140),
      title: context.tr('thome.noClassTitle'),
      body: context.tr('thome.noClassBody'),
      actionLabel: context.tr('thome.noClassCta'),
      onAction: () => context.push('${Routes.setupClass}?add=1'),
    );
  }
}
