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
        plan: !j.containsKey('plan') || readString(j['plan']) == 'family'
            ? Plan.family
            : Plan.free,
        planSource: j.containsKey('plan')
            ? readStringOrNull(j['plan_source'])
            : 'legacy',
        dailyGoalMinutes:
            readInt(j['daily_goal_minutes'], fallback: 15).clamp(1, 240),
        fish: readInt(j['fish']).clamp(0, 1 << 30),
        streakFreezes: readInt(j['streak_freezes']).clamp(0, 2),
        honorific: readStringOrNull(j['honorific']),
        languageCode: readStringOrNull(j['language_code']),
      );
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
  const RoleData(
      {required this.id, required this.nameId, required this.nameEn,});

  final String id;
  final String nameId;
  final String nameEn;

  String name(String lang) => lang == 'id' ? nameId : nameEn;

  factory RoleData.fromJson(Map<String, dynamic> j) => RoleData(
        id: readString(j['id']),
        nameId: readString(j['role_name_id']),
        nameEn: readString(j['role_name_en'],
            fallback: readString(j['role_name_id']),),
      );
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
  final List<String> stepsId;
  final List<String> stepsEn;
  final List<String> toolsId;
  final List<String> toolsEn;
  final String? tipId;
  final String? tipEn;
  final String? achievementRewardId;

  String title(String lang) => lang == 'id' ? titleId : titleEn;
  List<String> steps(String lang) => lang == 'id' ? stepsId : stepsEn;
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
      );

  factory MissionData.fromJson(Map<String, dynamic> j) {
    final capstone = readBool(j['is_capstone']);
    final rawXp = readIntOrNull(j['xp_reward']);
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
      stepsId: readStringList(j['steps_id']),
      stepsEn: readStringList(j['steps_en']),
      toolsId: readStringList(j['tools_id']),
      toolsEn: readStringList(j['tools_en']),
      tipId: readStringOrNull(j['parent_material_id']),
      tipEn: readStringOrNull(j['parent_material_en']),
      achievementRewardId: readStringOrNull(j['achievement_reward_id']),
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
      );
}
