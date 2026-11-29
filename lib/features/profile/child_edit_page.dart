import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../core/l10n/tr.dart';
import '../../core/providers/data_providers.dart';
import '../../core/services/image_service.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';
import '../../data/repositories/account_actions.dart';
import '../../data/repositories/repositories.dart';
import '../../shared/widgets/layout/miro_layout.dart';
import '../../shared/widgets/miro_button.dart';
import '../../shared/widgets/miro_chip.dart';
import '../../shared/widgets/miro_controls.dart';
import '../../shared/widgets/miro_feedback.dart';
import '../../shared/widgets/miro_text_field.dart';
import '../../shared/widgets/miro_text_link.dart';
import 'children_page.dart';
import 'delete_child.dart';
import 'widgets/avatar_picker.dart';

/// Kesukaan yang bisa dipilih (sama dengan setup 24).
const kInterestIds = ['gambar', 'baca', 'bicara', 'musik', 'olahraga', 'masak'];

/// Ubah data anak (HANDOFF 39): avatar + foto, nama, usia, kesukaan maks 3,
/// hapus profil. Menggantikan `edit_questionnaire_page` untuk data dasar.
class ChildEditPage extends ConsumerStatefulWidget {
  const ChildEditPage({super.key, required this.child});

  final ChildProfile child;

  @override
  ConsumerState<ChildEditPage> createState() => _ChildEditPageState();
}

class _ChildEditPageState extends ConsumerState<ChildEditPage> {
  late final _name = TextEditingController(text: widget.child.name);
  late int _age = widget.child.age;
  late int _color = widget.child.colorIndex;
  late final List<String> _likes = [...widget.child.interests];
  Uint8List? _photo;
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final r = await ref.read(imageServiceProvider).pick(camera: false);
    if (!mounted) return;
    switch (r) {
      case PhotoReady(:final bytes):
        setState(() => _photo = bytes);
      case PhotoFailed(:final error):
        showMiroToast(
          context,
          context.tr(
            error == PhotoError.tooBig ? 'capture.tooBig' : 'capture.failed',
          ),
        );
      case null:
        break;
    }
  }

  Future<void> _save() async {
    final name = _name.text.trim();
    if (name.isEmpty) {
      setState(() => _error = context.tr('childEdit.nameError'));
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref.read(accountActionsProvider).updateChild(
            widget.child,
            ChildUpdate(
              name: name,
              age: _age,
              colorIndex: _color,
              interests: _likes,
              photo: _photo,
            ),
          );
      ref.invalidate(childrenProvider);
      if (!mounted) return;
      showMiroToast(
        context,
        context.tr('childEdit.saved', args: {'name': name}),
      );
      context.pop();
    } on AppException {
      if (mounted) showMiroToast(context, context.tr('common.failed'));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final k = widget.child;
    final options = {...kInterestIds, ...k.interests}.toList();
    return MiroScaffold(
      header: MiroPageHeader(
        title: context.tr('childEdit.title', args: {'name': k.name}),
        onBack: () => context.pop(),
      ),
      footer: MiroStickyFooter(
        primary: MiroButton(
          label: context.tr('childEdit.save'),
          loading: _saving,
          onPressed: _save,
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AvatarPicker(
            child: k,
            colorIndex: _color,
            photo: _photo,
            onColor: (i) => setState(() => _color = i),
            onPhoto: _pickPhoto,
          ),
          const SizedBox(height: MiroSpace.x5),
          MiroTextField(
            label: context.tr('childEdit.name'),
            controller: _name,
            error: _error,
          ),
          const SizedBox(height: MiroSpace.x4),
          Text(context.tr('childEdit.age'), style: MiroText.title),
          const SizedBox(height: MiroSpace.x2),
          MiroStepper(
            value: _age,
            min: 2,
            max: 10,
            caption: context.tr('childEdit.years', args: {'n': _age}),
            onChanged: (v) => setState(() => _age = v),
          ),
          const SizedBox(height: MiroSpace.x4),
          Text(context.tr('childEdit.likes'), style: MiroText.title),
          const SizedBox(height: MiroSpace.x2),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final id in options)
                MiroChip(
                  label: interestLabel(context, id),
                  selected: _likes.contains(id),
                  onTap: () => setState(() {
                    if (!_likes.remove(id) && _likes.length < 3) _likes.add(id);
                  }),
                ),
            ],
          ),
          const SizedBox(height: MiroSpace.x6),
          MiroTextLink(
            label: context.tr('childEdit.delete', args: {'name': k.name}),
            tone: MiroTextLinkTone.danger,
            icon: PhosphorIcons.trash(PhosphorIconsStyle.bold),
            onPressed: () => deleteChildFlow(context, ref, k),
          ),
        ],
      ),
    );
  }
}
