import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/dashed.dart';
import '../../shared/widgets/kid_avatar.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_list.dart';
import '../../shared/widgets/miro_pressable.dart';
import 'add_child.dart';

/// Batas anak per paket (DECISIONS C1).
int childLimit(Plan? plan) => plan == Plan.family ? 5 : 1;

/// Label kesukaan anak; kunci lama tanpa terjemahan tampil apa adanya.
String interestLabel(BuildContext context, String id) {
  final key = 'interest.$id';
  final v = context.tr(key);
  return v == key ? id : v;
}

/// Kelola anak (HANDOFF 36): batas paket, kartu per anak (ubah / buka
/// Perkembangan), tambah anak, pendamping lain.
class ChildrenPage extends ConsumerWidget {
  const ChildrenPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final account = ref.watch(accountProvider).value;
    final kids = ref.watch(childrenProvider);
    final list = kids.value ?? const <ChildProfile>[];
    final max = childLimit(account?.plan);
    final planName = account?.plan == Plan.family
        ? context.tr('plan.familyName')
        : context.tr('plan.freeName');

    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('children.title'),
        onBack: () => context.pop(),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MiroBanner(
            bordered: true,
            leading:
                const MascotImage(pose: MascotPose.main, height: 56, width: 44),
            message: context.tr(
              'children.info',
              args: {'plan': planName, 'max': max},
            ),
          ),
          const SizedBox(height: MiroSpace.x4),
          Text(
            context.tr('children.count', args: {'n': list.length, 'max': max}),
            style: MiroText.label.copyWith(color: MiroColors.ink2),
          ),
          const SizedBox(height: MiroSpace.x2),
          if (kids.hasError)
            MiroErrorView(onRetry: () => ref.invalidate(childrenProvider))
          else
            for (final k in list) ...[
              _ChildRow(child: k),
              const SizedBox(height: 10),
            ],
          MiroPressable(
            onTap: list.length < max
                ? () => openAddChild(context, ref)
                : () => showMiroToast(context, context.tr('children.limit')),
            color: MiroColors.surface,
            lipColor: MiroColors.surface,
            lip: 0,
            radius: MiroRadius.xl,
            semanticsLabel: context.tr('children.add'),
            excludeChildSemantics: true,
            child: DashedBorder(
              color: MiroColors.navy300,
              radius: MiroRadius.xl,
              child: SizedBox(
                height: 56,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      PhosphorIcons.plus(PhosphorIconsStyle.bold),
                      size: 20,
                      color: MiroColors.navy700,
                    ),
                    const SizedBox(width: MiroSpace.x2),
                    Text(
                      context.tr('children.add'),
                      style: MiroText.bodyStrong
                          .copyWith(fontWeight: FontWeight.w900),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroListGroup(
            children: [
              MiroListRow(
                icon: PhosphorIcons.usersThree(PhosphorIconsStyle.bold),
                tone: MiroListTone.teacher,
                title: context.tr('children.companions'),
                subtitle: context.tr('children.companionsBody'),
                onTap: () => context.push(Routes.companions),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChildRow extends StatelessWidget {
  const _ChildRow({required this.child});

  final ChildProfile child;

  @override
  Widget build(BuildContext context) {
    final likes = [for (final i in child.interests) interestLabel(context, i)];
    return MiroCard(
      onTap: () => context.push(Routes.growth, extra: child),
      padding: const EdgeInsets.fromLTRB(14, 12, 4, 12),
      child: Row(
        children: [
          KidAvatar(child: child, size: 48),
          const SizedBox(width: MiroSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(child.name, style: MiroText.title),
                Text(
                  likes.isEmpty
                      ? context
                          .tr('children.metaPlain', args: {'age': child.age})
                      : context.tr(
                          'children.meta',
                          args: {'age': child.age, 'likes': likes.join(', ')},
                        ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: MiroText.label.copyWith(color: MiroColors.ink2),
                ),
              ],
            ),
          ),
          const SizedBox(width: MiroSpace.x2),
          // Desain 36: pil level di kanan, lalu pensil kecil (target 44).
          MiroPill(
            label: context.tr('profile.level', args: {'n': child.level.level}),
            tone: MiroPillTone.amber,
          ),
          IconButton(
            tooltip: context.tr('children.edit', args: {'name': child.name}),
            iconSize: 18,
            color: MiroColors.ink2,
            icon: Icon(PhosphorIcons.pencilSimple(PhosphorIconsStyle.bold)),
            onPressed: () => context.push(Routes.childEdit, extra: child),
          ),
        ],
      ),
    );
  }
}
