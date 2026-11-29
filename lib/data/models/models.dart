import '../../core/constants/skills.dart';
import '../../core/game/level.dart';
import 'json_read.dart';

/// Model data v2 (ARCHITECTURE §5). Semua `fromJson` tahan data lama
/// (QA §3): kolom yang belum ada (sebelum migrasi Fase 2 diterapkan)
/// memakai default yang sama dengan migrasi.

/// Tipe akun (PRD §2). Tidak bisa diubah setelah dibuat.
enum AccountType { parent, teacher }

/// Paket (PRD F14). Pengguna uji coba lama = keluarga (DECISIONS H1).
enum Plan { free, family }

/// Akun = baris `parents` (`parents.id` = `auth.uid()`).
class Account {
  const Account({
    required this.id,
    required this.name,
    this.email,
    this.type = AccountType.parent,
    this.plan = Plan.free,
    this.planSource,
    this.planExpiresAt,
    this.trialEndsAt,
    this.dailyGoalMinutes = 15,
    this.fish = 0,
    this.streakFreezes = 0,
    this.honorific,
    this.languageCode,
  });

  final String id;
  final String name;
  final String? email;
  final AccountType type;
  final Plan plan;

  /// `legacy` untuk pengguna uji coba lama (H1).
  final String? planSource;

  /// Akhir periode langganan toko (null = tanpa batas, misalnya `legacy`).
  /// Hanya ditulis server (Edge Function `verify-purchase`, migrasi 0015).
  final DateTime? planExpiresAt;

  /// Akhir uji coba 7 hari, jika sedang uji coba.
  final DateTime? trialEndsAt;
  final int dailyGoalMinutes;
  final int fish;
  final int streakFreezes;

  /// Sapaan Mink: Bunda, Ayah, atau lainnya (layar 44).
  final String? honorific;
  final String? languageCode;

  bool get isTeacher => type == AccountType.teacher;

  /// H1: pengguna lama tidak boleh terkunci walau kolom `plan` belum ada.
  bool get hasFamilyFeatures => plan == Plan.family;

  factory Account.fromJson(Map<String, dynamic> j) => Account(
        id: readString(j['id']),
        name: readString(j['full_name'], fallback: readString(j['name'])),
        email: readStringOrNull(j['email']),
        type: readString(j['account_type']) == 'teacher'
            ? AccountType.teacher
            : AccountType.parent,
        // Sebelum migrasi 0001 kolom ini belum ada: semua akun yang sudah ada
        // adalah pengguna uji coba lama → keluarga (H1).
        plan: _planFrom(j),
        planSource: j.containsKey('plan')
            ? readStringOrNull(j['plan_source'])
            : 'legacy',
        planExpiresAt: readDate(j['plan_expires_at']),
        trialEndsAt: readDate(j['trial_ends_at']),
        dailyGoalMinutes:
            readInt(j['daily_goal_minutes'], fallback: 15).clamp(1, 240),
        fish: readInt(j['fish']).clamp(0, 1 << 30),
        streakFreezes: readInt(j['streak_freezes']).clamp(0, 2),
        honorific: readStringOrNull(j['honorific']),
        languageCode: readStringOrNull(j['language_code']),
      );

  /// Langganan yang sudah lewat masa berlakunya dibaca sebagai Gratis, juga
  /// dari cache offline, walau server belum sempat menurunkannya.
  /// `legacy` tidak pernah turun (H1).
  static Plan _planFrom(Map<String, dynamic> j) {
    if (!j.containsKey('plan')) return Plan.family;
    if (readString(j['plan']) != 'family') return Plan.free;
    final expires = readDate(j['plan_expires_at']);
    final legacy = readStringOrNull(j['plan_source']) == 'legacy';
    if (!legacy && expires != null && expires.isBefore(DateTime.now())) {
      return Plan.free;
    }
    return Plan.family;
  }
}

/// Profil anak = baris `children` (+ kuesioner).
class ChildProfile {
  const ChildProfile({
    required this.id,
    required this.name,
    required this.age,
    this.avatarUrl,
    this.totalXp = 0,
    this.interests = const [],
    this.learningStyles = const [],
    this.focusSkills = const [],
    this.colorIndex = 0,
  });

  final String id;
  final String name;
  final int age;
  final String? avatarUrl;

  /// `children.total_xp` (DECISIONS H6).
  final int totalXp;
  final List<String> interests;
  final List<String> learningStyles;

  /// `questionnaires.parent_goals` (DECISIONS B15), dinormalkan ke kunci
  /// skill (`cognitive`, …); nilai yang tidak dikenal dibuang.
  final List<String> focusSkills;

  /// Warna lingkaran avatar pinguin (0..5).
  final int colorIndex;

  LevelInfo get level => levelFromXp(totalXp);

  factory ChildProfile.fromJson(
    Map<String, dynamic> j, {
    Map<String, dynamic>? questionnaire,
  }) {
    final q = questionnaire ?? const <String, dynamic>{};
    final id = readString(j['id']);
    return ChildProfile(
      id: id,
      name: readString(j['name'], fallback: readString(j['nickname'])),
      age: readInt(j['age'], fallback: 5).clamp(2, 10),
      avatarUrl: readStringOrNull(j['avatar_url']),
      totalXp: readInt(j['total_xp']).clamp(0, 1 << 30),
      interests: readStringList(q['interests']),
      learningStyles: readStringList(q['learning_styles']),
      focusSkills: readStringList(q['parent_goals'])
          .map(skillByKey)
          .whereType<SkillDef>()
          .map((s) => s.key)
          .toList(),
      colorIndex: readIntOrNull(j['avatar_color']) ?? id.hashCode.abs() % 6,
    );
  }
}

/// Peran = baris `roles_master`.
class RoleData {
  const RoleData({
    required this.id,
    required this.nameId,
    required this.nameEn,
  });

  final String id;
  final String nameId;
  final String nameEn;

  String name(String lang) => lang == 'id' ? nameId : nameEn;

  factory RoleData.fromJson(Map<String, dynamic> j) => RoleData(
        id: readString(j['id']),
        nameId: readString(j['role_name_id']),
        nameEn: readString(
          j['role_name_en'],
          fallback: readString(j['role_name_id']),
        ),
      );
}

/// Satu langkah misi. Data lama (`steps_id`) berisi objek
/// `{instructions: [...], step_tips|tips: [...], image_url}`; data contoh
/// boleh berupa teks biasa. Bentuk lain diabaikan tanpa crash (QA §4).
class MissionStep {
  const MissionStep({
    this.title,
    this.instructions = const [],
    this.tips = const [],
    this.imageUrl,
    this.imageCandidates = const [],
  });

  final String? title;
  final List<String> instructions;
  final List<String> tips;
  final String? imageUrl;

  /// URL gambar yang dicoba berurutan (nama file di storage lama tidak
  /// konsisten: `.PNG`, `.jpg`, `.PNG.jpg`). Diisi repository.
  final List<String> imageCandidates;

  MissionStep withImages(List<String> urls) => MissionStep(
        title: title,
        instructions: instructions,
        tips: tips,
        imageUrl: imageUrl,
        imageCandidates: urls,
      );

  /// Nomor misi dari path gambar langkah lama (`CHEF/M3_1.PNG` → 3).
  int? get missionNumber {
    final m =
        RegExp(r'M(\d+)_', caseSensitive: false).firstMatch(imageUrl ?? '');
    return m == null ? null : int.tryParse(m.group(1)!);
  }

  /// Teks untuk dibacakan (TTS) dan untuk ringkasan.
  String get text => instructions.join(' ');

  static MissionStep? from(Object? v) {
    if (v is String) {
      final t = v.trim();
      return t.isEmpty ? null : MissionStep(instructions: [t]);
    }
    if (v is Map) {
      final m = v.cast<Object?, Object?>();
      final instructions = m['instructions'] is List
          ? readStringList(m['instructions'])
          : [
              if (readStringOrNull(m['instruction'] ?? m['text']) != null)
                readString(m['instruction'] ?? m['text']),
            ];
      final step = MissionStep(
        title: readStringOrNull(m['title'] ?? m['name']),
        instructions: instructions,
        tips: m['step_tips'] is List || m['tips'] is List
            ? readStringList(m['step_tips'] ?? m['tips'])
            : [
                if (readStringOrNull(m['step_tips'] ?? m['tips']) != null)
                  readString(m['step_tips'] ?? m['tips']),
              ],
        imageUrl: readStringOrNull(m['image_url']),
      );
      return step.instructions.isEmpty && step.title == null ? null : step;
    }
    return null;
  }

  static List<MissionStep> listFrom(Object? v) {
    if (v is! List) return const [];
    return [
      for (final e in v)
        if (MissionStep.from(e) case final step?) step,
    ];
  }
}

/// Misi = baris `missions_master`.
class MissionData {
  const MissionData({
    required this.id,
    required this.roleId,
    required this.titleId,
    required this.titleEn,
    this.descriptionId = '',
    this.descriptionEn = '',
    this.durationMinutes = 10,
    this.xpReward = 20,
    this.isCapstone = false,
    this.skillsReward = const {},
    this.stepsId = const [],
    this.stepsEn = const [],
    this.toolsId = const [],
    this.toolsEn = const [],
    this.tipId,
    this.tipEn,
    this.achievementRewardId,
    this.ageMin,
    this.ageMax,
    this.orderKey,
    this.isActive = true,
  });

  final String id;
  final String roleId;
  final String titleId;
  final String titleEn;
  final String descriptionId;
  final String descriptionEn;

  /// H7: `duration_minutes`, atau hasil parse kolom teks `duration`; 10 jika
  /// gagal.
  final int durationMinutes;
  final int xpReward;

  /// H8: `is_capstone`. Sebelum migrasi, ditetapkan oleh repository untuk
  /// misi terakhir di tiap peran.
  final bool isCapstone;
  final Map<String, int> skillsReward;
  final List<MissionStep> stepsId;
  final List<MissionStep> stepsEn;
  final List<String> toolsId;
  final List<String> toolsEn;
  final String? tipId;
  final String? tipEn;
  final String? achievementRewardId;

  /// Rentang usia (`age_min`/`age_max`), jika data punya. Hanya informasi,
  /// tidak memblokir (HANDOFF 3).
  final int? ageMin;
  final int? ageMax;

  /// Urutan dalam peran: `sort_order` jika ada, selain itu nomor `M{n}` dari
  /// gambar langkah pertama (id produksi berupa uuid, `created_at` sama).
  final int? orderKey;

  /// `is_active = false` tidak ditampilkan.
  final bool isActive;

  MissionData withSteps(List<MissionStep> id, List<MissionStep> en) =>
      MissionData(
        id: this.id,
        roleId: roleId,
        titleId: titleId,
        titleEn: titleEn,
        descriptionId: descriptionId,
        descriptionEn: descriptionEn,
        durationMinutes: durationMinutes,
        xpReward: xpReward,
        isCapstone: isCapstone,
        skillsReward: skillsReward,
        stepsId: id,
        stepsEn: en,
        toolsId: toolsId,
        toolsEn: toolsEn,
        tipId: tipId,
        tipEn: tipEn,
        achievementRewardId: achievementRewardId,
        ageMin: ageMin,
        ageMax: ageMax,
        orderKey: orderKey,
        isActive: isActive,
      );

  String title(String lang) => lang == 'id' ? titleId : titleEn;
  String description(String lang) =>
      lang == 'id' || descriptionEn.isEmpty ? descriptionId : descriptionEn;
  String? tip(String lang) => lang == 'id' ? tipId : (tipEn ?? tipId);

  /// Langkah dalam bahasa [lang]; jika kosong, bahasa lain (data lama kadang
  /// hanya terisi satu bahasa).
  List<MissionStep> steps(String lang) {
    final own = lang == 'id' ? stepsId : stepsEn;
    return own.isNotEmpty ? own : (lang == 'id' ? stepsEn : stepsId);
  }

  List<String> tools(String lang) => lang == 'id' ? toolsId : toolsEn;

  MissionData asCapstone() => MissionData(
        id: id,
        roleId: roleId,
        titleId: titleId,
        titleEn: titleEn,
        descriptionId: descriptionId,
        descriptionEn: descriptionEn,
        durationMinutes: durationMinutes,
        xpReward: xpReward,
        isCapstone: true,
        skillsReward: skillsReward,
        stepsId: stepsId,
        stepsEn: stepsEn,
        toolsId: toolsId,
        toolsEn: toolsEn,
        tipId: tipId,
        tipEn: tipEn,
        achievementRewardId: achievementRewardId,
        ageMin: ageMin,
        ageMax: ageMax,
        orderKey: orderKey,
        isActive: isActive,
      );

  factory MissionData.fromJson(Map<String, dynamic> j) {
    final capstone = readBool(j['is_capstone']);
    final rawXp = readIntOrNull(j['xp_reward']);
    final stepsId = MissionStep.listFrom(j['steps_id']);
    String? tips(Object? general, Object? material) {
      final list = readStringList(general);
      return list.isNotEmpty ? list.join(' ') : readStringOrNull(material);
    }

    return MissionData(
      id: readString(j['id']),
      roleId: readString(j['role_id']),
      titleId: readString(j['title_id']),
      titleEn: readString(j['title_en'], fallback: readString(j['title_id'])),
      descriptionId: readString(j['description_id']),
      descriptionEn: readString(j['description_en']),
      durationMinutes: readIntOrNull(j['duration_minutes']) ??
          firstIntIn(j['duration']) ??
          10,
      // Data lama memakai 10 sebagai default; v2 menaikkannya (H2).
      xpReward: (rawXp == null || rawXp <= 0) ? (capstone ? 60 : 20) : rawXp,
      isCapstone: capstone,
      skillsReward: {
        for (final e in readIntMap(j['skills_reward']).entries)
          (skillByKey(e.key)?.key ?? e.key): e.value,
      },
      stepsId: stepsId,
      stepsEn: MissionStep.listFrom(j['steps_en']),
      toolsId: readStringList(j['tools_id']),
      toolsEn: readStringList(j['tools_en']),
      tipId: tips(j['general_tips_id'], j['parent_material_id']),
      tipEn: tips(j['general_tips_en'], j['parent_material_en']),
      achievementRewardId: readStringOrNull(j['achievement_reward_id']),
      ageMin: readIntOrNull(j['age_min'] ?? j['min_age']),
      ageMax: readIntOrNull(j['age_max'] ?? j['max_age']),
      orderKey: readIntOrNull(j['sort_order']) ??
          stepsId.map((s) => s.missionNumber).whereType<int>().firstOrNull,
      isActive: readBool(j['is_active'], fallback: true),
    );
  }
}

/// Baris `mission_logs` (per anak).
class MissionLog {
  const MissionLog({
    required this.id,
    required this.childId,
    required this.missionId,
    required this.roleId,
    required this.completed,
    this.completedAt,
    this.earnedXp = 0,
    this.runId,
    this.earnedSkills = const {},
  });

  final String id;
  final String childId;
  final String missionId;
  final String roleId;

  /// `status = 'completed'` (bukan `replayed`).
  final bool completed;
  final DateTime? completedAt;
  final int earnedXp;

  /// `mission_logs.run_id` (baru, migrasi 0003); `null` untuk data lama.
  final String? runId;

  /// Poin skill sesi ini (`earned_skills`), kunci skill baku.
  final Map<String, int> earnedSkills;

  factory MissionLog.fromJson(Map<String, dynamic> j) => MissionLog(
        id: readString(j['id']),
        childId: readString(j['child_id']),
        missionId: readString(j['mission_id']),
        roleId: readString(j['role_id']),
        completed:
            readString(j['status'], fallback: 'completed') == 'completed',
        completedAt: readDate(j['completed_at']),
        earnedXp: readInt(j['earned_xp']),
        runId: readStringOrNull(j['run_id']),
        earnedSkills: {
          for (final e in readIntMap(j['earned_skills']).entries)
            (skillByKey(e.key)?.key ?? e.key): e.value,
        },
      );
}
