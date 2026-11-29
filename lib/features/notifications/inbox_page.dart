import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/providers/notification_prefs_provider.dart';
import '../../core/providers/notification_provider.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../core/utils/miro_date.dart';
import '../../core/utils/text_clean.dart';
import '../../data/models/json_read.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot.dart';
import '../../shared/widgets/miro_card.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_link.dart';

/// Satu notifikasi (tabel `notifications` lama).
class InboxItem {
  const InboxItem({
    required this.id,
    required this.type,
    required this.titleId,
    required this.titleEn,
    required this.bodyId,
    required this.bodyEn,
    required this.at,
    required this.isRead,
  });

  final String id;
  final String type;
  final String titleId;
  final String titleEn;
  final String bodyId;
  final String bodyEn;
  final DateTime at;
  final bool isRead;

  factory InboxItem.fromJson(Map<String, dynamic> j) => InboxItem(
        id: readString(j['id']),
        type: readString(j['type']),
        titleId: stripEmoji(readString(j['title_id'])),
        titleEn: stripEmoji(readString(j['title_en'])),
        bodyId: stripEmoji(readString(j['desc_id'])),
        bodyEn: stripEmoji(readString(j['desc_en'])),
        at: readDate(j['created_at']) ?? DateTime.fromMillisecondsSinceEpoch(0),
        isRead: readBool(j['is_read']),
      );
}

/// Notifikasi yang terlihat (kategori yang tidak dibisukan). Bisa ditimpa
/// di tes tanpa Supabase.
final inboxProvider = Provider<List<InboxItem>>((ref) {
  try {
    return [
      for (final n in ref.watch(visibleNotificationsProvider))
        InboxItem.fromJson(n),
    ];
  } catch (_) {
    return const [];
  }
});

/// Tandai dibaca: satu ([id]) atau semua (`null`). Memakai provider lama.
final inboxMarkReadProvider = Provider<Future<void> Function(String? id)>(
  (ref) => (id) async {
    if (id == null) {
      await ref.read(markAllNotificationsReadProvider)();
    } else {
      await ref.read(markNotificationReadProvider)(id);
    }
  },
);

/// Notifikasi (HANDOFF 54): grup Hari ini / Minggu ini / Sebelumnya, belum
/// dibaca berlatar krem + titik coral, ketuk membuka layar terkait.
class InboxPage extends ConsumerWidget {
  const InboxPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(inboxProvider);
    final today = MiroDate.dayOf(ref.watch(clockProvider)());
    final weekStart = MiroDate.weekStart(today);
    final groups = <String, List<InboxItem>>{
      'inbox.today': [],
      'inbox.week': [],
      'inbox.older': [],
    };
    for (final n in items) {
      final d = MiroDate.dayOf(n.at);
      groups[d == today
              ? 'inbox.today'
              : !d.isBefore(weekStart)
                  ? 'inbox.week'
                  : 'inbox.older']!
          .add(n);
    }

    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('inbox.title'),
        onBack: () =>
            context.canPop() ? context.pop() : context.go(Routes.adventure),
        trailing: items.any((n) => !n.isRead)
            ? MiroTextLink(
                label: context.tr('inbox.markRead'),
                tone: MiroTextLinkTone.sky,
                onPressed: () => ref.read(inboxMarkReadProvider)(null),
              )
            : null,
      ),
      body: items.isEmpty
          ? MiroEmptyState(
              illustration:
                  const MascotImage(pose: MascotPose.main, height: 120),
              title: context.tr('inbox.emptyTitle'),
              body: context.tr('inbox.emptyBody'),
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final g in groups.entries)
                  if (g.value.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.only(left: MiroSpace.x1),
                      child: Text(
                        context.tr(g.key),
                        style: MiroText.label.copyWith(color: MiroColors.ink3),
                      ),
                    ),
                    const SizedBox(height: MiroSpace.x2),
                    MiroCard(
                      padding: EdgeInsets.zero,
                      child: Column(
                        children: [
                          for (final (i, n) in g.value.indexed) ...[
                            if (i > 0)
                              const Divider(
                                height: 1,
                                color: MiroColors.divider,
                              ),
                            _Item(item: n),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: MiroSpace.x5),
                  ],
              ],
            ),
    );
  }
}

class _Item extends ConsumerWidget {
  const _Item({required this.item});

  final InboxItem item;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final id = MiroLocaleScope.langOf(context) == 'id';
    final (icon, ink, soft) = switch (item.type) {
      'achievement' => (
          PhosphorIcons.medal(PhosphorIconsStyle.fill),
          MiroColors.amber800,
          MiroColors.amber100,
        ),
      'certificate' => (
          PhosphorIcons.certificate(PhosphorIconsStyle.fill),
          MiroColors.coral700,
          MiroColors.coral100,
        ),
      _ => (
          PhosphorIcons.mapTrifold(PhosphorIconsStyle.fill),
          MiroColors.sky700,
          MiroColors.sky50,
        ),
    };
    final local = item.at.toUtc().add(MiroDate.jakartaOffset);
    final time =
        '${local.hour.toString().padLeft(2, '0')}.${local.minute.toString().padLeft(2, '0')}';
    final title = id ? item.titleId : item.titleEn;
    return Semantics(
      button: true,
      label: '$title. ${id ? item.bodyId : item.bodyEn}'
          '${item.isRead ? '' : ', ${context.tr('inbox.unread')}'}',
      excludeSemantics: true,
      child: InkWell(
        onTap: () {
          if (!item.isRead) ref.read(inboxMarkReadProvider)(item.id);
          context.go(
            item.type == 'mission_completed' ? Routes.memories : Routes.profile,
          );
        },
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: soft,
                  borderRadius: BorderRadius.circular(MiroRadius.md),
                ),
                child: Icon(icon, color: ink, size: 22),
              ),
              const SizedBox(width: MiroSpace.x3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: MiroText.cardTitle.copyWith(
                        fontWeight:
                            item.isRead ? FontWeight.w800 : FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      id ? item.bodyId : item.bodyEn,
                      style: MiroText.label.copyWith(
                        color: MiroColors.ink2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      time,
                      style: MiroText.small.copyWith(color: MiroColors.ink3),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: MiroSpace.x2),
              // Titik belum dibaca (desain 54), sejajar judul.
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: SizedBox.square(
                  dimension: 8,
                  child: item.isRead
                      ? null
                      : const DecoratedBox(
                          decoration: BoxDecoration(
                            color: MiroColors.coral500,
                            shape: BoxShape.circle,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
