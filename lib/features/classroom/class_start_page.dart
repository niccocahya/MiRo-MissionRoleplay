import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_controls.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../adventure/labels.dart';
import '../mission/mission_run_controller.dart';
import '../mission/widgets/participant_widgets.dart';

/// Mulai misi di kelas (HANDOFF 3 "Akun Guru", 13): jumlah hadir (default
/// perkiraan kelas, 1 sampai 60), kerja kelompok (2 sampai 10). Nama siswa
/// tidak pernah diminta.
class ClassStartPage extends ConsumerStatefulWidget {
  const ClassStartPage({super.key, required this.mission});

  final MissionData mission;

  @override
  ConsumerState<ClassStartPage> createState() => _ClassStartPageState();
}

class _ClassStartPageState extends ConsumerState<ClassStartPage> {
  int? _attendees;
  bool _groupWork = false;
  int _groups = 4;

  @override
  Widget build(BuildContext context) {
    final m = widget.mission;
    final klass = ref.watch(activeClassProvider).value;
    final est = klass?.estStudents ?? 20;
    final n = _attendees ??= est;
    final role = roleColor(m.roleId);
    final perGroup = (n / _groups).ceil();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) context.go(Routes.adventure);
      },
      child: MiroScaffold(
        header: MiroPageHeader(
          title: context.tr('classRun.mode'),
          onBack: () => context.go(Routes.adventure),
        ),
        footer: MiroStickyFooter(
          primary: MiroButton(
            label: context.tr('classRun.cta', args: {'n': n}),
            onPressed: klass == null
                ? null
                : () {
                    ref.read(missionRunProvider.notifier).startClass(
                          m,
                          classroomId: klass.id,
                          attendees: n,
                          groups: _groupWork ? _groups : null,
                        );
                    context.pushReplacement(Routes.play(m.id));
                  },
          ),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MissionSummaryCard(mission: m, role: role),
            const SizedBox(height: 6),
            Text(
              context.tr(
                'classRun.where',
                args: {
                  'role': context.roleFull(m.roleId),
                  'class': klass?.name ?? '',
                },
              ),
              style: MiroText.label.copyWith(color: MiroColors.ink2),
            ),
            const SizedBox(height: MiroSpace.x5),
            Text(context.tr('classRun.attendQ'), style: MiroText.h3),
            const SizedBox(height: 4),
            Text(
              context.tr('classRun.attendNote'),
              style: MiroText.label.copyWith(color: MiroColors.ink2),
            ),
            const SizedBox(height: MiroSpace.x3),
            MiroStepper(
              value: n,
              min: 1,
              max: 60,
              caption: context.tr('classRun.of', args: {'n': est}),
              onChanged: (v) => setState(() => _attendees = v),
            ),
            const SizedBox(height: MiroSpace.x4),
            MiroCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              context.tr('classRun.groupWork'),
                              style: MiroText.title,
                            ),
                            Text(
                              context.tr('classRun.groupNote'),
                              style: MiroText.label
                                  .copyWith(color: MiroColors.ink2),
                            ),
                          ],
                        ),
                      ),
                      MiroSwitch(
                        value: _groupWork,
                        label: context.tr('classRun.groupWork'),
                        onChanged: (v) => setState(() => _groupWork = v),
                      ),
                    ],
                  ),
                  if (_groupWork) ...[
                    const SizedBox(height: MiroSpace.x3),
                    MiroStepper(
                      value: _groups,
                      min: 2,
                      max: 10,
                      caption:
                          context.tr('classRun.groups', args: {'n': _groups}),
                      onChanged: (v) => setState(() => _groups = v),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      context.tr('classRun.perGroup', args: {'n': perGroup}),
                      style: MiroText.label.copyWith(color: MiroColors.ink2),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: MiroSpace.x4),
            MiroCard(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(context.tr('classRun.reward'), style: MiroText.title),
                  MiroPill(
                    label:
                        context.tr('participants.xp', args: {'n': m.xpReward}),
                    tone: MiroPillTone.amber,
                    icon: PhosphorIcons.star(PhosphorIconsStyle.fill),
                  ),
                  for (final e in m.skillsReward.entries)
                    MiroPill(
                      label: context.tr(
                        'detail.skill',
                        args: {
                          'skill': context.skillLabel(e.key),
                          'n': e.value,
                        },
                      ),
                      tone: MiroPillTone.sky,
                    ),
                ],
              ),
            ),
            const SizedBox(height: MiroSpace.x3),
            MiroBanner(
              tone: MiroBannerTone.cream,
              icon: PhosphorIcons.shieldCheck(PhosphorIconsStyle.bold),
              message: context.tr('classRun.photoNote'),
            ),
          ],
        ),
      ),
    );
  }
}
