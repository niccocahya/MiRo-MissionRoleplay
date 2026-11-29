import 'package:flutter/widgets.dart';

import '../l10n/tr.dart';

/// Copy yang berganti otomatis untuk akun Guru (CLAUDE.md aturan 11,
/// HANDOFF 3/4/5): jika kunci `<key>.teacher` ada di kamus, kunci itu
/// dipakai untuk Guru. Contoh: `play.tips` vs `play.tips.teacher`.
extension AudienceCopy on BuildContext {
  String trFor(
    String key, {
    required bool teacher,
    Map<String, Object?> args = const {},
  }) {
    if (teacher) {
      final k = '$key.teacher';
      final v = tr(k, args: args);
      if (v != k) return v;
    }
    return tr(key, args: args);
  }
}
