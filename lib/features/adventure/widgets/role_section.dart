import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../core/theme/miro_tokens.dart';
import '../../../core/providers/data_providers.dart';
import '../../../data/models/models.dart';
import '../../../shared/widgets/adventure/role_tabs.dart';
import '../../../shared/widgets/miro_feedback.dart';
import '../adventure_providers.dart';
import '../labels.dart';
import '../../settings/plans_page.dart';
import 'locked_role.dart';
import 'role_timeline.dart';

/// "Pilih peran" + tab peran + timeline misi (HANDOFF 2 baris 3 sampai 5).
class RoleSection extends ConsumerWidget {
  const RoleSection({super.key, required this.roles, required this.newUser});

  final List<RoleData> roles;
  final bool newUser;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (roles.isEmpty) return const SizedBox.shrink();
    final selected = ref.watch(selectedRoleProvider);
    final active = roles.firstWhere(
      (r) => r.id == selected,
      orElse: () => roles.first,
    );
    final role = roleColor(active.id);
    final free = ref.watch(accountProvider).value?.plan == Plan.free;
    bool isLocked(String id) => free && !kFreeRoles.contains(id);
    final locked = isLocked(active.id);
    final timeline = ref.watch(roleTimelineProvider(active.id));
    final reduce = reduceMotionOf(context, ref);
    final t = timeline.value;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: MiroSpace.x5),
          child: Row(
            children: [
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(context.tr('home.pickRole'), style: MiroText.h2),
                ),
              ),
              if (locked)
                Text(
                  context.tr('locked.planLabel'),
                  style: MiroText.label.copyWith(
                    color: MiroColors.amber800,
                    fontWeight: FontWeight.w900,
                  ),
                )
              else if (t != null) ...[
                SizedBox(
                  width: 56,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(MiroRadius.pill),
                    child: LinearProgressIndicator(
                      value: t.rows.isEmpty ? 0 : t.doneCount / t.rows.length,
                      minHeight: 8,
                      color: role.base,
                      backgroundColor: MiroColors.navy100,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  liveRegion: true,
                  label: context.tr(
                    'home.roleAnnounce',
                    args: {
                      'role': context.roleFull(active.id, fallback: active),
                      'done': t.doneCount,
                      'total': t.rows.length,
                    },
                  ),
                  child: ExcludeSemantics(
                    child: Text(
                      context.tr(
                        'home.roleProgress',
                        args: {
                          'role': context.roleShort(active),
                          'done': t.doneCount,
                          'total': t.rows.length,
                        },
                      ),
                      style: MiroText.label.copyWith(
                        color: MiroColors.ink2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: MiroSpace.x3),
        RoleTabs(
          items: [
            for (final r in roles)
              RoleTabItem(
                id: r.id,
                label: context.roleShort(r),
                role: roleColor(r.id),
                locked: isLocked(r.id),
              ),
          ],
          activeId: active.id,
          onChange: (id) => ref.read(selectedRoleProvider.notifier).select(id),
        ),
        const SizedBox(height: MiroSpace.x4),
        AnimatedSwitcher(
          duration: reduce ? Duration.zero : MiroMotion.swap,
          switchInCurve: MiroMotion.easeOut,
          transitionBuilder: (child, anim) => FadeTransition(
            opacity: anim,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.02), end: Offset.zero)
                  .animate(anim),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey('${active.id}-${t != null}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: MiroSpace.x5),
              child: switch (timeline) {
                AsyncData(:final value) when locked => LockedRolePreview(
                    roleId: active.id,
                    missions: [for (final r in value.rows) r.mission],
                  ),
                AsyncData(:final value) => RoleTimelineList(
                    timeline: value,
                    role: role,
                    roleData: active,
                    newUser: newUser,
                  ),
                AsyncError() => MiroErrorView(
                    onRetry: () =>
                        ref.invalidate(roleTimelineProvider(active.id)),
                  ),
                _ => const _TimelineSkeleton(),
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _TimelineSkeleton extends StatelessWidget {
  const _TimelineSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var i = 0; i < 3; i++)
          const Padding(
            padding: EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                MiroSkeleton(width: 40, height: 40),
                SizedBox(width: 12),
                Expanded(
                  child: MiroSkeleton(height: 64, radius: MiroRadius.lg),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
