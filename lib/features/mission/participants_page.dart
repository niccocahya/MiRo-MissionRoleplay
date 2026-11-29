import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/router/app_page_transition.dart';
import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_text_link.dart';
import '../adventure/adventure_providers.dart';
import '../adventure/labels.dart';
import 'mission_run_controller.dart';
import 'widgets/participant_widgets.dart';

/// Pilih peserta (HANDOFF 3): hanya untuk akun dengan ≥ 2 anak. Default =
/// anak aktif di switcher.
class ParticipantsPage extends ConsumerStatefulWidget {
  const ParticipantsPage({super.key, required this.mission});

  final MissionData mission;

  @override
  ConsumerState<ParticipantsPage> createState() => _ParticipantsPageState();
}

class _ParticipantsPageState extends ConsumerState<ParticipantsPage> {
  Set<String>? _picked;

  @override
  Widget build(BuildContext context) {
    final m = widget.mission;
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final active = ref.watch(activeChildrenProvider).value ?? const [];
    final picked = _picked ??= {for (final k in active) k.id};
    final missions = ref.watch(roleMissionsProvider(m.roleId)).value;
    final number = (missions?.indexWhere((x) => x.id == m.id) ?? -1) + 1;
    final role = roleColor(m.roleId);
    final all = kids.isNotEmpty && picked.length == kids.length;
    final chosen = [
      for (final k in kids)
        if (picked.contains(k.id)) k,
    ];

    void toggleAll() => setState(
          () => _picked = all ? <String>{} : {for (final k in kids) k.id},
        );

    final cta = chosen.isEmpty
        ? context.tr('participants.ctaNone')
        : chosen.length == 1
            ? context.tr(
                'participants.ctaOne',
                args: {'name': chosen.first.name.toUpperCase()},
              )
            : context.tr('participants.ctaMany', args: {'n': chosen.length});

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.goBack(Routes.adventure);
      },
      child: MiroScaffold(
        header: MiroPageHeader(
          title: number > 0
              ? context.tr(
                  'participants.progress',
                  args: {'n': number, 'total': missions!.length},
                )
              : null,
          onBack: () => context.goBack(Routes.adventure),
        ),
        footer: MiroStickyFooter(
          primary: MiroButton(
            label: cta,
            onPressed: chosen.isEmpty
                ? null
                : () {
                    ref
                        .read(missionRunProvider.notifier)
                        .start(m, [for (final k in chosen) k.id]);
                    context.pushReplacement(Routes.play(m.id));
                  },
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MissionSummaryCard(mission: m, role: role),
            const SizedBox(height: MiroSpace.x5),
            Text(context.tr('participants.title'), style: MiroText.h2),
            const SizedBox(height: 6),
            Text(
              context.tr('participants.body'),
              style: MiroText.body.copyWith(color: MiroColors.ink2),
            ),
            const SizedBox(height: MiroSpace.x5),
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      context.tr(
                        'participants.count',
                        args: {'n': chosen.length, 'total': kids.length},
                      ),
                      style: MiroText.label.copyWith(color: MiroColors.ink2),
                    ),
                  ),
                ),
                MiroTextLink(
                  label: all
                      ? context.tr('participants.none')
                      : context.tr('participants.all'),
                  onPressed: toggleAll,
                ),
              ],
            ),
            const SizedBox(height: MiroSpace.x3),
            Semantics(
              container: true,
              label: context.tr('participants.group'),
              child: LayoutBuilder(
                builder: (context, c) {
                  final w = (c.maxWidth - 24) / 3;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      for (final k in kids)
                        SizedBox(
                          width: w,
                          child: ParticipantCard(
                            child: k,
                            selected: picked.contains(k.id),
                            minAge: m.ageMin,
                            onTap: () => setState(() {
                              if (!picked.remove(k.id)) picked.add(k.id);
                            }),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: MiroSpace.x5),
            RewardSummary(mission: m),
          ],
        ),
      ),
    );
  }
}
