import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/services/image_export.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/utils/miro_date.dart';
import '../../data/models/models.dart';
import '../../data/repositories/phase5_repositories.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../adventure/labels.dart';
import '../adventure/search_page.dart';
import 'widgets/collage_canvas.dart';

/// Jumlah sesi misi selesai di satu bulan (footer kolase).
final monthSessionsProvider =
    FutureProvider.family<int, DateTime>((ref, month) async {
  final acts = await ref.watch(missionRepositoryProvider).streakActivities();
  return acts.where((a) {
    final d = MiroDate.dayOf(a.completedAt);
    return d.year == month.year && d.month == month.month;
  }).length;
});

/// Kolase bulanan (HANDOFF 35): kanvas krem berisi sampai 6 polaroid, gaya
/// Ceria/Grid/Album, simpan ke galeri atau kirim lewat share sheet.
class CollagePage extends ConsumerStatefulWidget {
  const CollagePage({super.key, required this.month, this.momentId});

  /// Bulan (UTC tanggal 1).
  final DateTime month;

  /// Kolase satu misi (dari Detail momen 34): hanya foto momen ini.
  final String? momentId;

  @override
  ConsumerState<CollagePage> createState() => _CollagePageState();
}

class _CollagePageState extends ConsumerState<CollagePage> {
  final _canvas = GlobalKey();
  CollageStyle _style = CollageStyle.cheerful;
  bool _busy = false;

  Future<void> _export({required bool share, required String names}) async {
    if (_busy) return;
    setState(() => _busy = true);
    final month = context.monthName(widget.month.month);
    final text = context.tr(
      'collage.shareText',
      args: {'names': names, 'month': month},
    );
    final png = await ImageExport.capture(_canvas);
    final name = widget.momentId == null
        ? 'miro-kolase-${widget.month.year}-${widget.month.month}'
        : 'miro-misi-${widget.momentId.hashCode.abs()}';
    final ok = png != null &&
        (share
            ? await ImageExport.share(png, name, text)
            : await ImageExport.saveToGallery(png, name));
    if (!mounted) return;
    setState(() => _busy = false);
    if (!share || !ok) {
      showMiroToast(
        context,
        context.tr(ok ? 'collage.saved' : 'collage.saveFailed'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = MiroLocaleScope.langOf(context);
    final kids = ref.watch(childrenProvider).value ?? const <ChildProfile>[];
    final titles = {
      for (final m
          in ref.watch(allMissionsProvider).value ?? const <MissionData>[])
        m.id: m.title(lang),
    };
    final single = widget.momentId;
    final moments = [
      for (final m in ref.watch(momentsProvider).value ?? const <Moment>[])
        if (single != null ? m.id == single : _inMonth(m.completedAt)) m,
    ];
    final one = single != null ? moments.firstOrNull : null;
    final childIds = {for (final m in moments) ...m.childIds};
    final names = [
      for (final k in kids)
        if (childIds.contains(k.id)) k.name,
    ].join(', ');
    final month = context.monthName(widget.month.month);

    return MiroScaffold(
      header: MiroPageHeader(
        title: one != null
            ? (titles[one.missionId] ?? '')
            : context.tr('collage.title', args: {'month': month}),
        onBack: () => context.pop(),
      ),
      footer: MiroStickyFooter(
        primary: Row(
          children: [
            Expanded(
              child: MiroButton(
                label: context.tr('collage.save'),
                variant: MiroButtonVariant.secondary,
                icon: PhosphorIcons.downloadSimple(PhosphorIconsStyle.bold),
                onPressed: _busy || moments.isEmpty
                    ? null
                    : () => _export(share: false, names: names),
              ),
            ),
            const SizedBox(width: MiroSpace.x3),
            Expanded(
              child: MiroButton(
                label: context.tr('collage.send'),
                icon: PhosphorIcons.shareNetwork(PhosphorIconsStyle.bold),
                onPressed: _busy || moments.isEmpty
                    ? null
                    : () => _export(share: true, names: names),
              ),
            ),
          ],
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          RepaintBoundary(
            key: _canvas,
            child: CollageCanvas(
              style: _style,
              heading: one != null
                  ? (titles[one.missionId] ?? '')
                  : context.tr('collage.heading', args: {'month': month}),
              showEmpty: one == null,
              names: names,
              items: one != null
                  ? [for (final u in one.photoUrls) (u, '')]
                  : [
                      for (final m in moments.take(6))
                        (m.photoUrls.first, titles[m.missionId] ?? ''),
                    ],
              footer: one != null
                  ? '${one.completedAt.toLocal().day} ${context.monthName(one.completedAt.toLocal().month)} ${one.completedAt.toLocal().year}'
                  : context.tr(
                      'collage.footer',
                      args: {
                        'n': moments.length,
                        'm': ref
                                .watch(monthSessionsProvider(widget.month))
                                .value ??
                            moments.length,
                      },
                    ),
            ),
          ),
          const SizedBox(height: MiroSpace.x4),
          Text(
            context.tr('collage.style'),
            style: MiroText.label.copyWith(color: MiroColors.ink2),
          ),
          const SizedBox(height: MiroSpace.x2),
          Row(
            children: [
              for (final (i, s) in CollageStyle.values.indexed) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: MiroChip(
                    label: context.tr('collage.${s.name}'),
                    selected: _style == s,
                    onTap: () => setState(() => _style = s),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  bool _inMonth(DateTime t) {
    final d = MiroDate.dayOf(t);
    return d.year == widget.month.year && d.month == widget.month.month;
  }
}
