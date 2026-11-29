import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/game/badges.dart';
import '../../core/l10n/tr.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/kid_avatar.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../adventure/labels.dart';
import 'badge_providers.dart';
import 'widgets/badge_widgets.dart';

/// Koleksi lencana (HANDOFF 22) + daftar sertifikat (32) untuk satu anak.
class BadgesPage extends ConsumerWidget {
  const BadgesPage({super.key, required this.child});

  final ChildProfile child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.watch(childAchievementsProvider(child.id));
    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('badges.title'),
        onBack: () => context.pop(),
        trailing: Container(
          padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
          decoration: BoxDecoration(
            color: MiroColors.sky50,
            borderRadius: BorderRadius.circular(MiroRadius.pill),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              KidAvatar(child: child, size: 28),
              const SizedBox(width: 6),
              Text(child.name, style: MiroText.title),
            ],
          ),
        ),
      ),
      body: switch (a) {
        AsyncData(:final value) => _Body(child: child, a: value),
        AsyncError() => MiroErrorView(
            onRetry: () => ref.invalidate(childAchievementsProvider(child.id)),
          ),
        _ => const MiroSkeleton(height: 180, radius: MiroRadius.xxl),
      },
    );
  }
}

class _Body extends StatelessWidget {
  const _Body({required this.child, required this.a});

  final ChildProfile child;
  final ChildAchievements a;

  @override
  Widget build(BuildContext context) {
    final next = a.nextCertificateRole;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (next != null) NextCertificate(roleId: next, a: a),
        const SizedBox(height: MiroSpace.x5),
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('badges.childBadges', args: {'name': child.name}),
                style: MiroText.h3,
              ),
            ),
            Text(
              context.tr(
                'badges.collected',
                args: {'n': a.collected, 'total': a.collectable},
              ),
              style: MiroText.label.copyWith(color: MiroColors.ink2),
            ),
          ],
        ),
        const SizedBox(height: MiroSpace.x4),
        LayoutBuilder(
          builder: (context, c) {
            final w = (c.maxWidth - 24) / 3;
            return Wrap(
              spacing: 12,
              runSpacing: 18,
              children: [
                for (final d in kTieredBadges)
                  SizedBox(width: w, child: BadgeTile(def: d, a: a)),
              ],
            );
          },
        ),
        const SizedBox(height: MiroSpace.x6),
        Text(context.tr('badges.certificates'), style: MiroText.h3),
        const SizedBox(height: MiroSpace.x3),
        if (a.certificates.isEmpty)
          Text(
            context.tr('badges.noCertificates'),
            style: MiroText.body.copyWith(color: MiroColors.ink2),
          )
        else
          for (final cert in a.certificates) ...[
            MiroCard(
              variant: MiroCardVariant.tinted,
              role: roleColor(cert.roleId),
              onTap: () => context.push(
                Routes.certificate,
                extra: (child, cert),
              ),
              child: Row(
                children: [
                  Icon(
                    PhosphorIcons.certificate(PhosphorIconsStyle.fill),
                    color: roleColor(cert.roleId).lip,
                    size: 28,
                  ),
                  const SizedBox(width: MiroSpace.x3),
                  Expanded(
                    child: Text(
                      context.tr(
                        'cert.name',
                        args: {'role': context.roleFull(cert.roleId)},
                      ),
                      style: MiroText.title,
                    ),
                  ),
                  Icon(
                    PhosphorIcons.caretRight(PhosphorIconsStyle.bold),
                    size: 18,
                    color: MiroColors.navy400,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],
      ],
    );
  }
}
