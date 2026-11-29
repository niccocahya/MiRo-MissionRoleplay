import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/settings_provider.dart';
import '../../core/router/routes.dart';
import '../../core/services/step_reader.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/sheets/confirm_exit_sheet.dart';
import '../../shared/sheets/class_switcher_sheet.dart';
import '../../shared/widgets/kid_avatar.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_icon_button.dart';
import '../../shared/widgets/miro_progress.dart';
import '../adventure/labels.dart';
import 'mission_run_controller.dart';
import 'widgets/prepare_band.dart';
import 'widgets/step_card.dart';

/// Mainkan misi (HANDOFF 4): satu langkah per layar, orang dewasa membaca,
/// anak bermain, lalu "SUDAH!".
class PlayPage extends ConsumerStatefulWidget {
  const PlayPage({super.key});

  @override
  ConsumerState<PlayPage> createState() => _PlayPageState();
}

class _PlayPageState extends ConsumerState<PlayPage> {
  final _titleFocus = FocusNode();
  bool? _tipsOpen;

  @override
  void dispose() {
    _titleFocus.dispose();
    super.dispose();
  }

  Future<void> _exit(MissionRunDraft run, List<ChildProfile> kids) async {
    final names = run.isClass
        ? (ref.read(activeClassProvider).value?.name ?? '')
        : context.joinNames([
            for (final k in kids)
              if (run.childIds.contains(k.id)) k.name,
          ]);
    final total = run.mission.steps(MiroLocaleScope.langOf(context)).length;
    final stop = await showConfirmExitSheet(
      context,
      names: names,
      step: total == 0 ? 0 : run.step + 1,
      total: total,
    );
    if (!stop || !mounted) return;
    await ref.read(stepReaderProvider).stop();
    await ref.read(missionRunProvider.notifier).discard();
    if (mounted) context.goBack(Routes.adventure);
  }

  void _next(MissionRunDraft run, int total) {
    HapticFeedback.lightImpact(); // ANIMATION §8: langkah selesai
    ref.read(stepReaderProvider).stop();
    if (run.step + 1 >= total) {
      ref.read(missionRunProvider.notifier).finishSteps();
      // Privasi 42: foto dimatikan = langsung ke Perayaan.
      final photos = ref.read(settingsProvider).photos;
      context.pushReplacement(
        photos ? Routes.capture(run.mission.id) : Routes.done(run.mission.id),
      );
      return;
    }
    setState(() => _tipsOpen = null);
    ref.read(missionRunProvider.notifier).setStep(run.step + 1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _titleFocus.requestFocus();
    });
  }

  @override
  Widget build(BuildContext context) {
    final run = ref.watch(missionRunProvider);
    if (run == null) return const SizedBox.shrink();
    final lang = MiroLocaleScope.langOf(context);
    final m = run.mission;
    final steps = m.steps(lang);
    final total = steps.isEmpty ? 1 : steps.length;
    final i = run.step.clamp(0, total - 1);
    final step = steps.isEmpty ? null : steps[i];
    final last = i + 1 >= total;
    final role = roleColor(m.roleId);
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final players = [
      for (final k in kids)
        if (run.childIds.contains(k.id)) k,
    ];
    final teacher = ref.watch(accountProvider).value?.isTeacher ?? false;
    final reduce = reduceMotionOf(context, ref);
    final tips = step == null
        ? null
        : step.tips.isNotEmpty
            ? step.tips.join('\n')
            : (i == 0 ? m.tip(lang) : null);
    final body = step == null
        ? context.tr('play.noSteps')
        : step.instructions.join('\n');
    final title = step?.title ??
        (steps.isEmpty
            ? m.title(lang)
            : context.tr('play.stepTitle', args: {'n': i + 1}));

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _exit(run, kids);
      },
      child: MiroScaffold(
        background: MiroColors.app,
        backgroundDecoration: const MiroHeaderPanel(height: 200),
        header: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, MiroSpace.x5, 0),
          child: Row(
            children: [
              MiroIconButton(
                icon: PhosphorIcons.x(PhosphorIconsStyle.bold),
                iconColor: MiroColors.navy300,
                variant: MiroIconButtonVariant.ghost,
                label: context.tr('play.close'),
                onPressed: () => _exit(run, kids),
              ),
              const SizedBox(width: MiroSpace.x2),
              Expanded(
                child: MiroProgressBar(
                  value: i / total,
                  color: MiroColors.green500,
                  semanticsLabel: context
                      .tr('play.progress', args: {'n': i, 'total': total}),
                ),
              ),
              const SizedBox(width: MiroSpace.x3),
              if (run.isClass)
                ClassBadge(
                  colorIndex:
                      ref.watch(activeClassProvider).value?.colorIndex ?? 0,
                  size: 32,
                )
              else
                AvatarStack(
                  size: 32,
                  overlap: 10,
                  avatars: [
                    for (final k in players)
                      KidAvatar(child: k, size: 32, border: true),
                  ],
                ),
            ],
          ),
        ),
        footer: MiroStickyFooter(
          primary: MiroButton(
            label: last ? context.tr('play.finish') : context.tr('play.done'),
            variant: MiroButtonVariant.success,
            icon: PhosphorIcons.check(PhosphorIconsStyle.bold),
            onPressed: () => _next(run, total),
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (m.tools(lang).isNotEmpty) ...[
              PrepareBand(
                role: role,
                tools: m.tools(lang),
                ready: run.toolsReady,
                onToggle: (t) =>
                    ref.read(missionRunProvider.notifier).toggleTool(t),
              ),
              const SizedBox(height: MiroSpace.x4),
            ],
            AnimatedSwitcher(
              duration: reduce ? Duration.zero : MiroMotion.stepIn,
              switchInCurve: MiroMotion.easeOut,
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween(
                    begin: const Offset(0.25, 0),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              child: StepCard(
                key: ValueKey(i),
                role: role,
                stepLabel:
                    context.tr('play.step', args: {'n': i + 1, 'total': total}),
                title: title,
                body: body,
                tips: tips,
                tipsTitle: teacher
                    ? context.tr('play.tipsTeacher')
                    : context.tr('play.tipsParent'),
                tipsOpen: _tipsOpen ?? i == 0,
                onToggleTips: () =>
                    setState(() => _tipsOpen = !(_tipsOpen ?? i == 0)),
                imageUrls: step?.imageCandidates ?? const [],
                titleFocus: _titleFocus,
                nextLabel: last
                    ? context.tr('play.nextCapture')
                    : context.tr(
                        'play.next',
                        args: {
                          'title': steps[i + 1].title ??
                              context.tr('play.stepTitle', args: {'n': i + 2}),
                        },
                      ),
                onSpeak: !ref.watch(settingsProvider.select((s) => s.voice))
                    ? null
                    : () => ref
                        .read(stepReaderProvider)
                        .speak('$title. $body', lang: lang),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
