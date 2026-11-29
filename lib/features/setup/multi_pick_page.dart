import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/l10n/tr.dart';
import '../../core/router/routes.dart';
import '../../core/theme/miro_tokens.dart';
import '../../shared/widgets/choice_card.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/mascot/mascot_says.dart';
import '../../shared/widgets/miro_button.dart';

/// Satu pilihan di layar pilih-banyak (24, 25, 26).
class PickItem {
  const PickItem({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.soft,
    this.subtitle,
  });

  final String id;
  final String label;
  final String? subtitle;
  final IconData icon;
  final Color color;
  final Color soft;
}

/// Kerangka layar pilih-banyak setup anak (HANDOFF 24, 25, 26): pertanyaan
/// maskot, petunjuk + penghitung, kartu pilihan, catatan opsional, LANJUT.
/// Batas tercapai: kartu bergoyang dan getar ringan (M3).
class MultiPickPage extends StatefulWidget {
  const MultiPickPage({
    super.key,
    required this.step,
    required this.question,
    required this.hint,
    required this.counter,
    required this.items,
    required this.selected,
    required this.onToggle,
    required this.onBack,
    required this.onNext,
    this.layout = ChoiceCardLayout.grid,
    this.note,
    this.nextEnabled = true,
  });

  final double step;
  final String question;
  final String hint;
  final String counter;
  final List<PickItem> items;
  final List<String> selected;

  /// `false` = batas tercapai.
  final bool Function(String id) onToggle;
  final VoidCallback onBack;
  final VoidCallback onNext;
  final ChoiceCardLayout layout;
  final Widget? note;
  final bool nextEnabled;

  @override
  State<MultiPickPage> createState() => _MultiPickPageState();
}

class _MultiPickPageState extends State<MultiPickPage> {
  final _shake = <String, int>{};

  void _tap(String id) {
    if (!widget.onToggle(id)) {
      HapticFeedback.selectionClick(); // ANIMATION §8: batas pilihan
      setState(() => _shake[id] = (_shake[id] ?? 0) + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final grid = widget.layout == ChoiceCardLayout.grid;
    final cards = [
      for (final it in widget.items)
        ChoiceCard(
          layout: widget.layout,
          multi: true,
          title: it.label,
          subtitle: it.subtitle,
          icon: it.icon,
          color: it.color,
          softColor: it.soft,
          selected: widget.selected.contains(it.id),
          shakeSignal: _shake[it.id] ?? 0,
          onTap: () => _tap(it.id),
        ),
    ];

    return OnboardingShell(
      step: widget.step,
      steps: OnboardingSteps.total,
      onBack: widget.onBack,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: MiroSpace.x2),
          MascotSays(text: widget.question),
          const SizedBox(height: MiroSpace.x3),
          Row(
            children: [
              Expanded(
                child: Text(
                  widget.hint,
                  style: MiroText.label.copyWith(color: MiroColors.ink2),
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  widget.counter,
                  style: MiroText.label.copyWith(
                    color: MiroColors.navy700,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: MiroSpace.x2),
          if (grid)
            LayoutBuilder(
              builder: (context, c) {
                // 2 kolom; di lebar sempit tetap 2 kolom karena kartu kecil.
                final w = (c.maxWidth - 10) / 2;
                return Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final card in cards) SizedBox(width: w, child: card),
                  ],
                );
              },
            )
          else
            for (final card in cards) ...[card, const SizedBox(height: 10)],
          if (widget.note != null) ...[
            const SizedBox(height: MiroSpace.x3),
            widget.note!,
          ],
          const SizedBox(height: MiroSpace.x4),
        ],
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('common.next'),
          onPressed: widget.nextEnabled ? widget.onNext : null,
        ),
      ),
    );
  }
}
