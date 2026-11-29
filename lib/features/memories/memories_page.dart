import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/utils/miro_date.dart';
import '../../data/models/models.dart';
import '../../data/repositories/phase5_repositories.dart';
import '../../shared/widgets/kid_avatar.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/moment_image.dart';
import '../adventure/labels.dart';
import '../adventure/search_page.dart';
import 'widgets/moment_card.dart';

/// Filter anak di Memori; `null` = semua.
class MemoryFilterNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? id) => state = id;
}

final memoryFilterProvider =
    NotifierProvider<MemoryFilterNotifier, String?>(MemoryFilterNotifier.new);

/// Memori (HANDOFF 9) dan Memori kosong (49). Foto jurnal lama ikut tampil.
class MemoriesPage extends ConsumerWidget {
  const MemoriesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final filter = ref.watch(memoryFilterProvider);
    final moments = ref.watch(momentsProvider);
    final titles = {
      for (final m
          in ref.watch(allMissionsProvider).value ?? const <MissionData>[])
        m.id: m.title(MiroLocaleScope.langOf(context)),
    };
    final list = [
      for (final m in moments.value ?? const <Moment>[])
        if (filter == null || m.childIds.contains(filter)) m,
    ];

    Widget chip(String label, String? id, {Widget? leading}) => Padding(
          padding: const EdgeInsets.only(right: MiroSpace.x2),
          child: MiroChip(
            label: label,
            selected: filter == id,
            leading: leading,
            onTap: () => ref.read(memoryFilterProvider.notifier).select(id),
          ),
        );

    final header = <Widget>[
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(context.tr('memories.title'), style: MiroText.h1),
              ),
            ),
            Text(
              context.tr('memories.count', args: {'n': list.length}),
              style: MiroText.title.copyWith(color: MiroColors.ink2),
            ),
          ],
        ),
      ),
      const SizedBox(height: MiroSpace.x3),
      SizedBox(
        height: 48,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          children: [
            chip(context.tr('memories.all'), null),
            for (final k in kids)
              chip(k.name, k.id, leading: KidAvatar(child: k, size: 24)),
          ],
        ),
      ),
    ];

    Widget body;
    if (moments.hasError) {
      body = MiroErrorView(onRetry: () => ref.invalidate(momentsProvider));
    } else if (!moments.hasValue) {
      body = const Padding(
        padding: EdgeInsets.all(20),
        child: MiroSkeleton(height: 200, radius: MiroRadius.lg),
      );
    } else if (list.isEmpty) {
      final kid = kids.where((k) => k.id == filter).firstOrNull;
      body = MiroEmptyState(
        illustration: const MascotImage(pose: MascotPose.wave, height: 130),
        title: kid == null
            ? context.tr('memories.emptyTitle')
            : context.tr('memories.emptyChildTitle', args: {'name': kid.name}),
        body: context.tr('memories.emptyBody'),
        steps: [
          context.tr('memories.emptyStep1'),
          context.tr('memories.emptyStep2'),
          context.tr('memories.emptyStep3'),
        ],
        actionLabel: context.tr('memories.emptyCta'),
        onAction: () => context.go(Routes.adventure),
      );
    } else {
      body = _Months(moments: list, titles: titles, kids: kids);
    }

    return Scaffold(
      backgroundColor: MiroColors.app,
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: () => ref.refresh(momentsProvider.future),
          child: ListView(
            padding: const EdgeInsets.only(bottom: MiroSpace.x8),
            children: [...header, const SizedBox(height: MiroSpace.x4), body],
          ),
        ),
      ),
    );
  }
}

class _Months extends StatelessWidget {
  const _Months({
    required this.moments,
    required this.titles,
    required this.kids,
  });

  final List<Moment> moments;
  final Map<String, String> titles;
  final List<ChildProfile> kids;

  @override
  Widget build(BuildContext context) {
    final byMonth = <DateTime, List<Moment>>{};
    for (final m in moments) {
      final d = MiroDate.dayOf(m.completedAt);
      byMonth.putIfAbsent(DateTime.utc(d.year, d.month), () => []).add(m);
    }
    final months = byMonth.keys.toList()..sort((a, b) => b.compareTo(a));
    final current = byMonth[months.first]!;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _CollageCard(
            month: months.first,
            moments: current,
          ),
          for (final month in months) ...[
            const SizedBox(height: MiroSpace.x5),
            Text(context.monthYear(month), style: MiroText.h3),
            const SizedBox(height: MiroSpace.x3),
            _Masonry(
              children: [
                for (final (i, m) in byMonth[month]!.indexed)
                  MomentCard(
                    moment: m,
                    title: titles[m.missionId] ?? '',
                    kids: kids,
                    // Tinggi foto bervariasi 130 sampai 170 (HANDOFF 9).
                    photoHeight: const [170.0, 130.0, 150.0, 160.0][i % 4],
                    onTap: () => context.push(Routes.moment, extra: m),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Dua kolom bergantian (masonry sederhana, gap 12).
class _Masonry extends StatelessWidget {
  const _Masonry({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    Widget col(int start) => Expanded(
          child: Column(
            children: [
              for (var i = start; i < children.length; i += 2) ...[
                if (i > 1) const SizedBox(height: 12),
                children[i],
              ],
            ],
          ),
        );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [col(0), const SizedBox(width: 12), col(1)],
    );
  }
}

class _CollageCard extends StatelessWidget {
  const _CollageCard({required this.month, required this.moments});

  final DateTime month;
  final List<Moment> moments;

  @override
  Widget build(BuildContext context) {
    Widget polaroid(String url, double angle) => Transform.rotate(
          angle: angle,
          child: Container(
            width: 58,
            height: 66,
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 10),
            decoration: BoxDecoration(
              color: MiroColors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: MiroColors.coral200),
            ),
            child: MomentImage(url: url, cacheWidth: 160),
          ),
        );
    final urls = [for (final m in moments) m.photoUrls.first];
    return MiroCard(
      variant: MiroCardVariant.coral,
      onTap: () => context.push(Routes.collage(month)),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            height: 76,
            child: Stack(
              children: [
                if (urls.length > 1)
                  Positioned(left: 0, top: 6, child: polaroid(urls[1], -0.12)),
                Positioned(left: 34, top: 0, child: polaroid(urls.first, 0.06)),
              ],
            ),
          ),
          const SizedBox(width: MiroSpace.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  context.tr(
                    'memories.collageTitle',
                    args: {'month': context.monthName(month.month)},
                  ),
                  style: MiroText.title,
                ),
                const SizedBox(height: 2),
                Text(
                  context
                      .tr('memories.collageBody', args: {'n': moments.length}),
                  style: MiroText.label.copyWith(color: MiroColors.ink2),
                ),
              ],
            ),
          ),
          Icon(
            PhosphorIcons.caretRight(PhosphorIconsStyle.bold),
            color: MiroColors.coral700,
            size: 20,
          ),
        ],
      ),
    );
  }
}
