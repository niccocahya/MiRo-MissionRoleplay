import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/tr.dart';
import '../../core/utils/copy.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/layout/miro_nav.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../../shared/widgets/motion/miro_motion.dart';
import '../adventure/labels.dart';
import 'mission_run_controller.dart';
import 'widgets/done_sections.dart';

/// Perayaan (HANDOFF 5): satu tombol, satu konfeti. Ketuk di mana saja =
/// lompat ke keadaan akhir. Hasil dihitung tanpa menyimpan; penyimpanan
/// terjadi setelah Refleksi (DECISIONS C2).
class DonePage extends ConsumerStatefulWidget {
  const DonePage({super.key});

  @override
  ConsumerState<DonePage> createState() => _DonePageState();
}

class _DonePageState extends ConsumerState<DonePage> {
  late final _confetti = ConfettiController(duration: MiroMotion.confetti);
  late Future<MissionRunResult?> _result;
  bool _skip = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _result = ref.read(missionRunProvider.notifier).preview();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !reduceMotionOf(context, ref)) _confetti.play();
    });
  }

  @override
  void dispose() {
    _confetti.dispose();
    super.dispose();
  }

  /// "Lihat perkembangan anak": simpan dulu tanpa refleksi.
  Future<void> _seeProgress() async {
    setState(() => _saving = true);
    try {
      final run = ref.read(missionRunProvider);
      await ref.read(missionRunProvider.notifier).commit();
      final kids = await ref.read(childrenProvider.future);
      if (!mounted) return;
      final first = kids.where((k) => run?.childIds.contains(k.id) ?? false);
      context.go(Routes.adventure);
      if (first.isNotEmpty) context.push(Routes.growth, extra: first.first);
      await ref.read(missionRunProvider.notifier).discard();
    } on AppException {
      if (mounted) showMiroToast(context, context.tr('reflect.saveError'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(missionRunProvider);
    if (run == null) return const SizedBox.shrink();
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final players = [
      for (final k in kids)
        if (run.childIds.contains(k.id)) k,
    ];
    final names = run.isClass
        ? (ref.watch(activeClassProvider).value?.name ?? '')
        : context.joinNames([for (final k in players) k.name]);
    final animate = !_skip && !reduceMotionOf(context, ref);

    Widget rise(Widget child, Duration delay) =>
        animate ? MiroRise(delay: delay, child: child) : child;

    return Stack(
      children: [
        CelebrationLayout(
          onSkip: () => setState(() => _skip = true),
          visual: animate ? MiroPopIn(child: _visual(run)) : _visual(run),
          title: context.tr('done.title'),
          subtitle: context.trFor(
            'done.subtitle',
            teacher: run.isClass,
            args: {
              'names': names,
              'role': context.roleNoun(run.mission.roleId),
            },
          ),
          content: FutureBuilder<MissionRunResult?>(
            future: _result,
            builder: (context, snap) {
              if (snap.hasError) {
                return MiroErrorView(
                  onRetry: () => setState(() {
                    _result = ref.read(missionRunProvider.notifier).preview();
                  }),
                );
              }
              final r = snap.data;
              if (r == null) return const MiroSkeleton(height: 120);
              return DoneSummary(
                run: run,
                result: r,
                players: players,
                names: names,
                rise: rise,
              );
            },
          ),
          footer: rise(
            MiroStickyFooter(
              primary: MiroButton(
                label: context.tr('done.continue'),
                variant: MiroButtonVariant.dark,
                onPressed: _saving
                    ? null
                    : () => context.pushReplacement(
                          Routes.reflect(run.mission.id),
                        ),
              ),
              secondary: MiroTextLink(
                label: context.tr('done.seeProgress'),
                tone: MiroTextLinkTone.ink,
                onPressed: _saving ? null : _seeProgress,
              ),
            ),
            MiroMotion.celebrateCta,
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: IgnorePointer(
            child: ConfettiWidget(
              confettiController: _confetti,
              blastDirectionality: BlastDirectionality.explosive,
              numberOfParticles: 7,
              emissionFrequency: 0.6,
              maxBlastForce: 22,
              minBlastForce: 8,
              gravity: 0.3,
              shouldLoop: false,
              colors: const [
                MiroColors.coral500,
                MiroColors.amber500,
                MiroColors.sky500,
                MiroColors.green500,
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _visual(MissionRunDraft run) {
    final small = MediaQuery.sizeOf(context).height < 700;
    return MascotImage(
      pose: MascotPose.winFor(roleColor(run.mission.roleId)),
      height: small ? 150 : 234,
      width: small ? 122 : 190,
    );
  }
}
