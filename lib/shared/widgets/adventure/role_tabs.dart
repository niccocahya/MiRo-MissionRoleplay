import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../../core/l10n/tr.dart';
import '../../../core/theme/miro_tokens.dart';
import '../mascot/mascot.dart';
import '../miro_pressable.dart';

/// Satu tab peran.
class RoleTabItem {
  const RoleTabItem({
    required this.id,
    required this.label,
    required this.role,
    this.locked = false,
  });

  final String id;
  final String label;
  final MiroRole role;

  /// Paket Gratis (HANDOFF 46): gambar pudar + lencana gembok.
  final bool locked;
}

/// Tab peran (DESIGN_SYSTEM §7.12): thumbnail 64 berisi Mink berkostum,
/// label di bawah, scroll horizontal. Panah kiri/kanan berpindah tab
/// (HANDOFF 2 aksesibilitas).
class RoleTabs extends StatelessWidget {
  const RoleTabs({
    super.key,
    required this.items,
    required this.activeId,
    required this.onChange,
    this.padding = const EdgeInsets.symmetric(horizontal: MiroSpace.x5),
  });

  final List<RoleTabItem> items;
  final String activeId;
  final ValueChanged<String> onChange;
  final EdgeInsets padding;

  void _move(int delta) {
    final i = items.indexWhere((e) => e.id == activeId);
    final next = (i + delta).clamp(0, items.length - 1);
    if (next != i) onChange(items[next].id);
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(1);
    return Focus(
      onKeyEvent: (_, e) {
        if (e is! KeyDownEvent) return KeyEventResult.ignored;
        if (e.logicalKey == LogicalKeyboardKey.arrowRight) {
          _move(1);
          return KeyEventResult.handled;
        }
        if (e.logicalKey == LogicalKeyboardKey.arrowLeft) {
          _move(-1);
          return KeyEventResult.handled;
        }
        return KeyEventResult.ignored;
      },
      child: SizedBox(
        height: _kTile + 6 + 8 + 22 * scale,
        // Desain 02: tile 60 px dibagi rata selebar layar; kalau tidak muat
        // (layar sempit atau peran bertambah), jarak minimum 10 lalu geser.
        child: LayoutBuilder(
          builder: (context, c) {
            final inner = c.maxWidth - padding.horizontal;
            final n = items.length;
            final spread = n < 2 ? 10.0 : (inner - n * _kTile) / (n - 1);
            final gap = spread < 10 ? 10.0 : spread;
            return ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: padding,
              itemCount: items.length,
              separatorBuilder: (_, __) => SizedBox(width: gap),
              itemBuilder: (context, i) => _RoleTab(
                item: items[i],
                active: items[i].id == activeId,
                onTap: () => onChange(items[i].id),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Lebar tile peran (desain 02: 60 x 60, radius 20).
const _kTile = 60.0;

class _RoleTab extends StatelessWidget {
  const _RoleTab({
    required this.item,
    required this.active,
    required this.onTap,
  });

  final RoleTabItem item;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final role = item.role;
    return Semantics(
      selected: active,
      button: true,
      label: item.locked
          ? '${item.label}, ${context.tr('home.statusLocked')}'
          : item.label,
      excludeSemantics: true,
      child: SizedBox(
        width: _kTile,
        child: Column(
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                MiroPressable(
                  onTap: onTap,
                  radius: MiroRadius.xl,
                  color: role.soft,
                  lip: active ? MiroLip.card : MiroLip.iconButton,
                  lipColor: active ? role.lip : MiroColors.navy200,
                  border: Border.all(
                    color: active ? role.base : MiroColors.navy200,
                    width: active ? 3 : 2,
                  ),
                  excludeChildSemantics: true,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(MiroRadius.xl - 3),
                    child: SizedBox(
                      width: _kTile - 6,
                      height: _kTile - 6,
                      child: Image.asset(
                        MascotPose.winFor(role).asset,
                        opacity: AlwaysStoppedAnimation(item.locked ? 0.6 : 1),
                        fit: BoxFit.cover,
                        alignment: const Alignment(0, -0.76),
                        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
                if (item.locked)
                  Positioned(
                    right: -4,
                    top: -4,
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        color: MiroColors.amber500,
                        shape: BoxShape.circle,
                        border: Border.all(color: MiroColors.white, width: 2),
                      ),
                      child: Icon(
                        PhosphorIcons.lock(PhosphorIconsStyle.bold),
                        size: 12,
                        color: MiroColors.navy900,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.visible,
              softWrap: false,
              style: MiroText.caption.copyWith(
                fontSize: 13,
                color: active ? MiroColors.navy900 : MiroColors.navy500,
                fontWeight: active ? FontWeight.w900 : FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
