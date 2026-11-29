import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/theme/miro_tokens.dart';

/// Bagian Detail misi (18, 47): alat, langkah, syarat, hadiah.
class DetailNeeds extends StatelessWidget {
  const DetailNeeds({super.key, required this.tools});

  final List<String> tools;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: MiroSpace.x3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.tr('detail.needs'), style: MiroText.cardTitle),
          const SizedBox(height: MiroSpace.x2),
          LayoutBuilder(
            builder: (context, c) => Wrap(
              runSpacing: 6,
              children: [
                for (final t in tools)
                  SizedBox(
                    width: c.maxWidth / 2,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 6, right: 8),
                          width: 7,
                          height: 7,
                          decoration: const BoxDecoration(
                            color: MiroColors.sky500,
                            shape: BoxShape.circle,
                          ),
                        ),
                        Expanded(
                          child: Text(
                            t,
                            style: MiroText.label,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class DetailStepLine extends StatelessWidget {
  const DetailStepLine({
    super.key,
    required this.n,
    required this.text,
    required this.role,
  });

  final int n;
  final String text;
  final MiroRole role;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: MiroSpace.x2),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: role.soft,
              borderRadius: BorderRadius.circular(MiroRadius.sm),
            ),
            child: Text(
              '$n',
              style: MiroText.label.copyWith(
                color: role.lip,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: MiroSpace.x3),
          Expanded(
            child: Text(
              text,
              style: MiroText.bodyStrong.copyWith(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }
}

class DetailRequirements extends StatelessWidget {
  const DetailRequirements({super.key, required this.items});

  final List<(String, bool)> items;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(MiroSpace.x4),
      decoration: BoxDecoration(
        color: MiroColors.cream100,
        borderRadius: BorderRadius.circular(MiroRadius.lg),
        border: Border.all(color: MiroColors.amber200, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('capstone.requirements'),
            style: MiroText.title.copyWith(color: MiroColors.amber800),
          ),
          const SizedBox(height: MiroSpace.x2),
          for (final (text, met) in items)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      color: met ? MiroColors.green600 : MiroColors.white,
                      shape: BoxShape.circle,
                      border: met
                          ? null
                          : Border.all(color: MiroColors.navy200, width: 2),
                    ),
                    child: met
                        ? Icon(
                            PhosphorIcons.check(PhosphorIconsStyle.bold),
                            size: 14,
                            color: MiroColors.white,
                          )
                        : null,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      style: MiroText.bodyStrong.copyWith(
                        fontWeight: FontWeight.w800,
                        color: met ? MiroColors.ink : MiroColors.navy500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class DetailRewards extends StatelessWidget {
  const DetailRewards({super.key, required this.title, required this.xp});

  final String title;
  final int xp;

  @override
  Widget build(BuildContext context) {
    Widget tile(String label, String value, {required bool dark}) => Container(
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            color: dark ? MiroColors.navy900 : MiroColors.amber75,
            borderRadius: BorderRadius.circular(MiroRadius.lg),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: MiroText.label.copyWith(
                  color: dark ? MiroColors.amber500 : MiroColors.amber800,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                value,
                style: dark
                    ? MiroText.bodyStrong.copyWith(
                        color: MiroColors.white,
                        fontWeight: FontWeight.w900,
                      )
                    : MiroText.h2,
              ),
            ],
          ),
        );
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: tile(context.tr('capstone.reward'), title, dark: true),
          ),
          const SizedBox(width: 10),
          Expanded(child: tile('XP', '+$xp', dark: false)),
        ],
      ),
    );
  }
}
