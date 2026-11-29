import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/miro_button.dart';
import '../../../shared/widgets/miro_card.dart';
import '../../../shared/widgets/miro_chip.dart';
import '../labels.dart';

/// Pratinjau peran terkunci untuk paket Gratis (HANDOFF 46): 3 misi pertama
/// bergembok + CTA ke Paket Keluarga.
class LockedRolePreview extends StatelessWidget {
  const LockedRolePreview({
    super.key,
    required this.roleId,
    required this.missions,
  });

  final String roleId;
  final List<MissionData> missions;

  @override
  Widget build(BuildContext context) {
    final role = roleColor(roleId);
    final lang = MiroLocaleScope.langOf(context);
    return MiroCard(
      variant: MiroCardVariant.tinted,
      role: role,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: MiroPill(
              label: context.tr('locked.waiting', args: {'n': missions.length}),
              role: role,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            context
                .tr('locked.title', args: {'role': context.roleFull(roleId)}),
            style: MiroText.h3,
          ),
          const SizedBox(height: MiroSpace.x3),
          for (final m in missions.take(3))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Icon(
                    PhosphorIcons.lock(PhosphorIconsStyle.bold),
                    size: 18,
                    color: MiroColors.navy400,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(m.title(lang), style: MiroText.bodyStrong),
                  ),
                  Text(
                    context.tr(
                      'home.minutesShort',
                      args: {'n': m.durationMinutes},
                    ),
                    style: MiroText.label.copyWith(color: MiroColors.ink2),
                  ),
                ],
              ),
            ),
          const SizedBox(height: MiroSpace.x2),
          MiroButton(
            label: context.tr('plans.cta'),
            variant: MiroButtonVariant.reward,
            onPressed: () => context.push(Routes.plans),
          ),
        ],
      ),
    );
  }
}
