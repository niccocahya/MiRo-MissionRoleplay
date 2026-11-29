import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/theme/miro_tokens.dart';
import '../widgets/miro_button.dart';
import '../widgets/miro_sheet.dart';
import '../widgets/miro_text_field.dart';

/// Konfirmasi hapus dua langkah (HANDOFF 40, 42): ikon tempat sampah,
/// ringkasan, lalu ketik [word]. Tombol hapus nonaktif sampai cocok
/// (tidak peka huruf besar). Mengembalikan `true` jika dikonfirmasi.
Future<bool> showTypeConfirmSheet(
  BuildContext context, {
  required String title,
  required String body,
  required String word,
  required String confirmLabel,
  Widget? extra,
}) async {
  final ok = await showMiroSheet<bool>(
    context,
    child: _TypeConfirm(
      title: title,
      body: body,
      word: word,
      confirmLabel: confirmLabel,
      extra: extra,
    ),
  );
  return ok ?? false;
}

class _TypeConfirm extends StatefulWidget {
  const _TypeConfirm({
    required this.title,
    required this.body,
    required this.word,
    required this.confirmLabel,
    this.extra,
  });

  final String title;
  final String body;
  final String word;
  final String confirmLabel;
  final Widget? extra;

  @override
  State<_TypeConfirm> createState() => _TypeConfirmState();
}

class _TypeConfirmState extends State<_TypeConfirm> {
  final _c = TextEditingController();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  bool get _match =>
      _c.text.trim().toUpperCase() == widget.word.trim().toUpperCase();

  @override
  Widget build(BuildContext context) {
    return MiroSheet(
      footer: Row(
        children: [
          Expanded(
            child: MiroButton(
              label: context.tr('common.cancel'),
              variant: MiroButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pop(false),
            ),
          ),
          const SizedBox(width: MiroSpace.x3),
          Expanded(
            child: MiroButton(
              label: widget.confirmLabel,
              variant: MiroButtonVariant.danger,
              onPressed: _match ? () => Navigator.of(context).pop(true) : null,
            ),
          ),
        ],
      ),
      child: Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        namesRoute: true,
        label: widget.title,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Desain 40: ikon kecil, judul, dan isi di tengah.
            Center(
              child: Container(
                width: 56,
                height: 56,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: MiroColors.red50,
                  borderRadius: BorderRadius.circular(MiroRadius.lg),
                ),
                child: Icon(
                  PhosphorIcons.trash(PhosphorIconsStyle.bold),
                  color: MiroColors.red700,
                  size: 28,
                ),
              ),
            ),
            const SizedBox(height: MiroSpace.x3),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: MiroText.h2,
            ),
            const SizedBox(height: 6),
            Text(
              widget.body,
              textAlign: TextAlign.center,
              style: MiroText.body.copyWith(color: MiroColors.ink2),
            ),
            if (widget.extra != null) ...[
              const SizedBox(height: MiroSpace.x4),
              widget.extra!,
            ],
            const SizedBox(height: MiroSpace.x4),
            MiroTextField(
              label: context
                  .tr('privacy.typeToConfirm', args: {'word': widget.word}),
              controller: _c,
              onChanged: (_) => setState(() {}),
            ),
          ],
        ),
      ),
    );
  }
}
