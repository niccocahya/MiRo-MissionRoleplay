import 'package:flutter/widgets.dart';

import '../../core/constants/skills.dart';
import '../../core/l10n/tr.dart';
import '../../core/theme/miro_tokens.dart';
import '../../data/models/models.dart';

/// Label tampilan yang dipakai bersama layar loop misi (Fase 4).
extension MissionLabels on BuildContext {
  /// Nama pendek peran di tab ("Koki"). Peran baru di data memakai nama
  /// dari `roles_master`.
  String roleShort(RoleData r) {
    final key = 'role.short.${r.id}';
    final v = tr(key);
    return v == key ? r.name(MiroLocaleScope.langOf(this)) : v;
  }

  /// Nama lengkap peran ("Koki Kecil").
  String roleFull(String roleId, {RoleData? fallback}) {
    final key = 'role.full.$roleId';
    final v = tr(key);
    if (v != key) return v;
    return fallback?.name(MiroLocaleScope.langOf(this)) ?? roleId;
  }

  String roleNoun(String roleId) {
    final key = 'role.noun.$roleId';
    final v = tr(key);
    return v == key ? roleId : v;
  }

  String skillLabel(String key) {
    final k = 'skill.${skillByKey(key)?.key ?? key}';
    final v = tr(k);
    return v == k ? key : v;
  }

  /// "Rafi", "Rafi dan Nara", "Rafi, Nara, dan Dimas".
  String joinNames(List<String> names) {
    if (names.isEmpty) return '';
    if (names.length == 1) return names.first;
    final and = tr('common.and');
    if (names.length == 2) return '${names[0]} $and ${names[1]}';
    return '${names.sublist(0, names.length - 1).join(', ')}, $and '
        '${names.last}';
  }
}

/// Warna peran; peran tak dikenal memakai warna Koki.
MiroRole roleColor(String roleId) => MiroRole.fromId(roleId) ?? MiroRole.chef;
