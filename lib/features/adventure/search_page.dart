import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../shared/widgets/adventure/mission_timeline.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_field.dart';
import 'adventure_providers.dart';
import 'labels.dart';
import 'mission_actions.dart';

/// Semua misi lintas peran, urut sesuai tab peran.
final allMissionsProvider = FutureProvider<List<MissionData>>((ref) async {
  final roles = await ref.watch(rolesProvider.future);
  final repo = ref.watch(missionRepositoryProvider);
  return [for (final r in roles) ...await repo.missionsForRole(r.id)];
});

/// Cari misi (DECISIONS B9): judul, filter peran, dan favorit (B10).
class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _q = TextEditingController();
  String? _role;
  bool _favorites = false;

  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  Future<void> _open(MissionData m) async {
    final t = await ref.read(roleTimelineProvider(m.roleId).future);
    final row = t.rows.where((r) => r.mission.id == m.id).firstOrNull;
    if (row == null || !mounted) return;
    await openMissionDetail(context, ref, row: row, timeline: t);
  }

  @override
  Widget build(BuildContext context) {
    final lang = MiroLocaleScope.langOf(context);
    final roles = ref.watch(rolesProvider).value ?? const <RoleData>[];
    final favs = ref.watch(favoriteMissionIdsProvider);
    final all = ref.watch(allMissionsProvider);
    final q = _q.text.trim().toLowerCase();

    Widget chip(String label, bool on, VoidCallback tap, {IconData? icon}) =>
        Padding(
          padding: const EdgeInsets.only(right: MiroSpace.x2),
          child: MiroChip(
            label: label,
            selected: on,
            small: true,
            onTap: tap,
            leading: icon == null ? null : Icon(icon, size: 16),
          ),
        );

    return MiroScaffold(
      scrollable: false,
      header: MiroPageHeader(
        title: context.tr('search.title'),
        onBack: () => context.pop(),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          MiroTextField(
            label: context.tr('search.title'),
            hint: context.tr('search.hint'),
            controller: _q,
            icon: PhosphorIcons.magnifyingGlass(PhosphorIconsStyle.bold),
            textInputAction: TextInputAction.search,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: MiroSpace.x3),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                chip(
                  context.tr('search.favorites'),
                  _favorites,
                  () => setState(() => _favorites = !_favorites),
                  icon: PhosphorIcons.heart(PhosphorIconsStyle.fill),
                ),
                chip(
                  context.tr('search.all'),
                  _role == null,
                  () => setState(() => _role = null),
                ),
                for (final r in roles)
                  chip(
                    context.roleShort(r),
                    _role == r.id,
                    () => setState(() => _role = r.id),
                  ),
              ],
            ),
          ),
          const SizedBox(height: MiroSpace.x3),
          Expanded(
            child: switch (all) {
              AsyncError() => MiroErrorView(
                  onRetry: () => ref.invalidate(allMissionsProvider),
                ),
              AsyncData(:final value) => _results(
                  context,
                  [
                    for (final m in value)
                      if ((_role == null || m.roleId == _role) &&
                          (!_favorites || favs.contains(m.id)) &&
                          (q.isEmpty ||
                              m.title(lang).toLowerCase().contains(q)))
                        m,
                  ],
                  lang,
                  favs,
                ),
              _ => const Center(child: MiroSkeleton(height: 64)),
            },
          ),
        ],
      ),
    );
  }

  Widget _results(
    BuildContext context,
    List<MissionData> list,
    String lang,
    Set<String> favs,
  ) {
    if (list.isEmpty) {
      return SingleChildScrollView(
        child: MiroEmptyState(
          illustration:
              const MascotImage(pose: MascotPose.thinking, height: 120),
          title: context.tr('search.emptyTitle'),
          body: _favorites && favs.isEmpty
              ? context.tr('search.noFavorites')
              : context.tr('search.emptyBody'),
        ),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: MiroSpace.x6),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (context, i) {
        final m = list[i];
        final role = context.roleShort(
          RoleData(id: m.roleId, nameId: m.roleId, nameEn: m.roleId),
        );
        return MissionListCard(
          title: m.title(lang),
          status: role,
          statusColor: roleColor(m.roleId).lip,
          detail: context.tr('home.minutes', args: {'n': m.durationMinutes}),
          semanticsLabel: '${m.title(lang)}, $role',
          trailing: favs.contains(m.id)
              ? Icon(
                  PhosphorIcons.heart(PhosphorIconsStyle.fill),
                  size: 18,
                  color: MiroColors.coral600,
                )
              : null,
          onTap: () => _open(m),
        );
      },
    );
  }
}
