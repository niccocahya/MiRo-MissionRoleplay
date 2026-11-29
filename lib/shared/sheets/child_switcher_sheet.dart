import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../widgets/kid_avatar.dart';
import '../widgets/dashed.dart';
import '../widgets/miro_avatar.dart';
import '../widgets/miro_pressable.dart';
import '../widgets/miro_sheet.dart';
import '../widgets/miro_text_link.dart';
import '../widgets/radio_card.dart';

/// Ganti anak (HANDOFF 19): kartu radio per anak + "Semua anak" + tombol
/// putus-putus "Tambah anak". Mengembalikan pilihan, atau `null` jika
/// ditutup.
Future<ActiveProfile?> showChildSwitcherSheet(
  BuildContext context, {
  required List<ChildProfile> children,
  required ActiveProfile? current,
  required VoidCallback onManage,
  VoidCallback? onAdd,
}) =>
    showMiroSheet<ActiveProfile>(
      context,
      child: ChildSwitcherSheet(
        children: children,
        current: current,
        onManage: onManage,
        onAdd: onAdd,
      ),
    );

class ChildSwitcherSheet extends StatelessWidget {
  const ChildSwitcherSheet({
    super.key,
    required this.children,
    required this.current,
    required this.onManage,
    this.onAdd,
  });

  final List<ChildProfile> children;
  final ActiveProfile? current;
  final VoidCallback onManage;

  /// `null` = batas paket tercapai (tombol disembunyikan).
  final VoidCallback? onAdd;

  @override
  Widget build(BuildContext context) {
    void pick(ActiveProfile p) => Navigator.of(context).pop(p);
    return MiroSheet(
      title: context.tr('switcher.title'),
      titleTrailing: MiroTextLink(
        label: context.tr('switcher.manage'),
        onPressed: () {
          Navigator.of(context).pop();
          onManage();
        },
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final c in children) ...[
            RadioCard(
              title: c.name,
              subtitle: context.tr(
                'switcher.meta',
                args: {'age': c.age, 'level': c.level.level},
              ),
              leading: KidAvatar(child: c),
              selected: current == ActiveChild(c.id),
              onTap: () => pick(ActiveChild(c.id)),
            ),
            const SizedBox(height: 10),
          ],
          if (children.length > 1) ...[
            RadioCard(
              title: context.tr('switcher.all'),
              subtitle: context
                  .tr('switcher.allMeta', args: {'n': children.length}),
              leading: AvatarStack(
                size: 30,
                avatars: [
                  for (final c in children.take(2))
                    KidAvatar(child: c, size: 30, border: true),
                ],
              ),
              selected: current is AllChildren,
              onTap: () => pick(const AllChildren()),
            ),
            const SizedBox(height: 10),
          ],
          if (onAdd != null)
            MiroPressable(
              onTap: () {
                Navigator.of(context).pop();
                onAdd!();
              },
              color: MiroColors.surface,
              lipColor: MiroColors.surface,
              lip: 0,
              radius: MiroRadius.xl,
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
                        context.tr('switcher.add'),
                        style: MiroText.bodyStrong
                            .copyWith(fontWeight: FontWeight.w900),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
