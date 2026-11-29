import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/utils/miro_date.dart';
import '../../data/models/models.dart';
import '../../data/repositories/phase5_repositories.dart';
import '../../shared/widgets/kid_avatar.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_avatar.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/moment_image.dart';
import '../adventure/labels.dart';
import '../adventure/search_page.dart';

/// Detail momen (HANDOFF 34): foto 300 px dengan indikator halaman, judul,
/// anak + tanggal, kutipan refleksi, chip ringkas. Tanpa rekaman suara (C4).
class MomentDetailPage extends ConsumerStatefulWidget {
  const MomentDetailPage({super.key, required this.moment});

  final Moment moment;

  @override
  ConsumerState<MomentDetailPage> createState() => _MomentDetailPageState();
}

class _MomentDetailPageState extends ConsumerState<MomentDetailPage> {
  int _page = 0;

  @override
  Widget build(BuildContext context) {
    final m = widget.moment;
    final lang = MiroLocaleScope.langOf(context);
    final kids = [
      for (final k
          in ref.watch(childrenProvider).value ?? const <ChildProfile>[])
        if (m.childIds.contains(k.id)) k,
    ];
    final mission =
        (ref.watch(allMissionsProvider).value ?? const <MissionData>[])
            .where((x) => x.id == m.missionId)
            .firstOrNull;
    final role = roleColor(m.roleId);
    final roleName = context.roleShort(
      RoleData(id: m.roleId, nameId: m.roleId, nameEn: m.roleId),
    );
    final day = MiroDate.dayOf(m.completedAt);

    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('moment.title'),
        onBack: () => context.pop(),
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('moment.toCollage'),
          // Kolase satu misi: bisa disimpan/dikirim per misi.
          onPressed: () => context.push(
            Routes.collage(
              DateTime.utc(day.year, day.month),
              momentId: m.id,
            ),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 300,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(MiroRadius.xxl),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: role.soft,
                    child: PageView(
                      onPageChanged: (i) => setState(() => _page = i),
                      children: [
                        for (final (i, url) in m.photoUrls.indexed)
                          Semantics(
                            image: true,
                            label: context.tr(
                              'moment.page',
                              args: {'n': i + 1, 'total': m.photoUrls.length},
                            ),
                            child: MomentImage(url: url, cacheWidth: 1000),
                          ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 14,
                    top: 14,
                    child: MiroPill(label: roleName, role: role),
                  ),
                  if (m.photoUrls.length > 1)
                    Positioned(
                      bottom: 12,
                      left: 0,
                      right: 0,
                      child: ExcludeSemantics(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            for (var i = 0; i < m.photoUrls.length; i++)
                              Container(
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 3),
                                width: i == _page ? 18 : 8,
                                height: 8,
                                decoration: BoxDecoration(
                                  color: i == _page
                                      ? MiroColors.white
                                      : MiroColors.white
                                          .withValues(alpha: 0.55),
                                  borderRadius:
                                      BorderRadius.circular(MiroRadius.pill),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: MiroSpace.x4),
          Text(mission?.title(lang) ?? '', style: MiroText.h2),
          const SizedBox(height: MiroSpace.x2),
          Row(
            children: [
              AvatarStack(
                size: 28,
                avatars: [
                  for (final k in kids)
                    KidAvatar(child: k, size: 28, border: true),
                ],
              ),
              const SizedBox(width: MiroSpace.x2),
              Expanded(
                child: Text(
                  context.tr(
                    'moment.kidsDate',
                    args: {
                      'names':
                          context.joinNames([for (final k in kids) k.name]),
                      'date': context.longDate(m.completedAt),
                    },
                  ),
                  style: MiroText.label.copyWith(color: MiroColors.ink2),
                ),
              ),
            ],
          ),
          if (m.note != null) ...[
            const SizedBox(height: MiroSpace.x4),
            MiroCard(
              variant: MiroCardVariant.cream,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('moment.quote'),
                    style: MiroText.label.copyWith(
                      color: MiroColors.amber800,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text('"${m.note}"', style: MiroText.bodyLg),
                ],
              ),
            ),
          ],
          const SizedBox(height: MiroSpace.x4),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (m.xp > 0)
                MiroPill(
                  label: context.tr('moment.xp', args: {'n': m.xp}),
                  tone: MiroPillTone.amber,
                  size: MiroPillSize.m,
                ),
              for (final e in m.skills.entries)
                MiroPill(
                  label: context.tr(
                    'detail.skill',
                    args: {'skill': context.skillLabel(e.key), 'n': e.value},
                  ),
                  tone: MiroPillTone.green,
                  size: MiroPillSize.m,
                ),
              if (mission != null)
                MiroPill(
                  label: context.tr(
                    'moment.minutes',
                    args: {'n': mission.durationMinutes},
                  ),
                  tone: MiroPillTone.sky,
                  size: MiroPillSize.m,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
