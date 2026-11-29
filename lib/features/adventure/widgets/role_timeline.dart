import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/game/mission_path.dart';
import '../../../core/l10n/tr.dart';
import '../../../core/utils/copy.dart';
import '../../../core/providers/data_providers.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/adventure/mission_timeline.dart';
import '../../../shared/widgets/kid_avatar.dart';
import '../../../shared/widgets/miro_avatar.dart';
import '../../../shared/widgets/miro_button.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/miro_feedback.dart';
import '../../../shared/widgets/motion/miro_motion.dart';
import '../adventure_providers.dart';
import '../labels.dart';
import '../mission_actions.dart';

/// Timeline misi satu peran: kartu aktif, selesai, terkunci, Misi Puncak,
/// dan kartu sertifikat jika semua selesai (HANDOFF 2).
class RoleTimelineList extends ConsumerStatefulWidget {
  const RoleTimelineList({
    super.key,
    required this.timeline,
    required this.role,
    required this.roleData,
    required this.newUser,
  });

  final RoleTimeline timeline;
  final MiroRole role;
  final RoleData roleData;
  final bool newUser;

  @override
  ConsumerState<RoleTimelineList> createState() => _RoleTimelineListState();
}

class _RoleTimelineListState extends ConsumerState<RoleTimelineList> {
  final _shake = <String, int>{};

  void _locked(MissionRow row) {
    HapticFeedback.selectionClick();
    setState(() => _shake[row.mission.id] = (_shake[row.mission.id] ?? 0) + 1);
    showMiroToast(context, context.tr('home.lockedToast'));
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.timeline;
    if (t.rows.isEmpty) {
      return Text(context.tr('home.noMissions'), style: MiroText.body);
    }
    final kids = ref.watch(activeChildrenProvider).value ?? const [];
    final lang = MiroLocaleScope.langOf(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        MissionTimeline(
          role: widget.role,
          rows: [for (final row in t.rows) _row(context, row, kids, lang)],
        ),
        if (t.allDone) ...[
          const SizedBox(height: MiroSpace.x4),
          MiroCard(
            variant: MiroCardVariant.tinted,
            role: widget.role,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(
                    'home.allDoneTitle',
                    args: {
                      'name': context.joinNames([for (final k in kids) k.name]),
                      'role': context.roleFull(widget.roleData.id),
                    },
                  ),
                  style: MiroText.h3,
                ),
                const SizedBox(height: 6),
                Text(context.tr('home.allDoneBody'), style: MiroText.body),
                const SizedBox(height: MiroSpace.x3),
                MiroButton(
                  label: context.tr('home.allDoneCta'),
                  variant: MiroButtonVariant.secondary,
                  size: MiroButtonSize.m,
                  onPressed: () => context.go(Routes.profile),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _row(
    BuildContext context,
    MissionRow row,
    List<ChildProfile> kids,
    String lang,
  ) {
    final m = row.mission;
    void open() =>
        openMissionDetail(context, ref, row: row, timeline: widget.timeline);
    final skill = m.skillsReward.keys.isEmpty
        ? null
        : context.skillLabel(m.skillsReward.keys.first);
    final badge = TimelineBadge(
      state: row.state,
      number: row.number,
      role: widget.role,
      capstone: m.isCapstone,
    );

    if (row.state == MissionRowState.active) {
      return TimelineRow(
        badgeTop: 22,
        badge: badge,
        card: MissionActiveCard(
          role: widget.role,
          tag: m.isCapstone
              ? context.tr('capstone.pill')
              : widget.newUser && row.number == 1
                  ? context.tr('home.firstMission')
                  : context.tr('home.nextMission'),
          title: m.title(lang),
          chips: [
            context.tr('home.minutesShort', args: {'n': m.durationMinutes}),
            if (skill != null) skill,
          ],
          startLabel: context.trFor(
            'home.start',
            teacher: ref.watch(accountProvider).value?.isTeacher ?? false,
          ),
          onStart: () => startMission(context, ref, m),
          onOpen: open,
        ),
      );
    }

    final locked = row.state == MissionRowState.locked;
    final (status, color) = switch (row.state) {
      MissionRowState.perfect => (
          context.tr('home.statusPerfect'),
          MiroColors.amber800,
        ),
      MissionRowState.done => (
          context.tr('home.statusDone'),
          MiroColors.green700,
        ),
      _ => m.isCapstone
          ? (context.tr('home.statusCapstone'), MiroColors.amber800)
          : (context.tr('home.statusLocked'), MiroColors.navy700),
    };
    final detail = locked || skill == null
        ? context.tr('home.minutes', args: {'n': m.durationMinutes})
        : skill;
    final doneKids = [
      for (final k in kids)
        if (row.doneBy.contains(k.id)) k,
    ];
    return MiroShake(
      signal: _shake[m.id] ?? 0,
      child: TimelineRow(
        badge: badge,
        card: MissionListCard(
          title: m.title(lang),
          status: status,
          statusColor: color,
          detail: detail,
          locked: locked,
          capstone: m.isCapstone,
          semanticsLabel: context.tr(
            'home.missionLabel',
            args: {'n': row.number, 'title': m.title(lang), 'status': status},
          ),
          trailing: kids.length > 1 && doneKids.isNotEmpty
              ? AvatarStack(
                  size: 22,
                  avatars: [
                    for (final k in doneKids)
                      KidAvatar(child: k, size: 22, border: true),
                  ],
                )
              : null,
          onTap: locked && !m.isCapstone ? () => _locked(row) : open,
        ),
      ),
    );
  }
}
