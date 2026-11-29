import 'dart:typed_data';

import '../../core/game/level.dart';
import '../../core/game/mission_run.dart';
import '../../core/game/streak.dart';
import '../models/models.dart';
import 'repositories.dart';
import 'run_math.dart';

/// Repository palsu untuk tes, golden, dan galeri (ARCHITECTURE §5). Data
/// contoh meniru mockup: akun Bunda Dinda, anak Rafi (6, level 6), Nara
/// (5, level 3), Dimas (4, level 8), streak 12, 340 ikan.
class FakeData {
  FakeData({
    DateTime? now,
    this.withChildren = true,
    this.teacher = false,
    this.newUser = false,
  }) : now = now ?? DateTime.utc(2026, 11, 27, 5); // Jumat 12.00 WIB

  final DateTime now;
  final bool withChildren;
  final bool teacher;

  /// Pengguna baru (48): belum ada misi selesai, streak 0, ikan 0.
  final bool newUser;

  late Account account = Account(
    id: 'acc-dinda',
    name: teacher ? 'Sari' : 'Dinda',
    email: 'demo@miro.test',
    type: teacher ? AccountType.teacher : AccountType.parent,
    plan: Plan.family,
    dailyGoalMinutes: 15,
    fish: newUser ? 0 : 340,
    streakFreezes: 1,
    honorific: teacher ? 'Bu' : 'Bunda',
    languageCode: 'id',
  );

  late List<ChildProfile> children = withChildren
      ? [
          ChildProfile(
            id: 'child-rafi',
            name: 'Rafi',
            age: 6,
            totalXp: totalXpForLevel(6) + 70,
            focusSkills: const ['motoric', 'cognitive'],
            interests: const ['memasak', 'menggambar'],
            colorIndex: 0,
          ),
          ChildProfile(
            id: 'child-nara',
            name: 'Nara',
            age: 5,
            totalXp: totalXpForLevel(3) + 55,
            colorIndex: 1,
          ),
          ChildProfile(
            id: 'child-dimas',
            name: 'Dimas',
            age: 4,
            totalXp: totalXpForLevel(8) + 30,
            colorIndex: 2,
          ),
        ]
      : [];

  /// Misi selesai per anak (Rafi sudah 2 misi Koki).
  late Map<String, Set<String>> completed = newUser
      ? {}
      : {
          'child-rafi': {'chef_1', 'chef_2'},
          'child-nara': {'chef_1'},
        };

  /// Misi Sempurna (foto + refleksi): Roti Isi Wajah Lucu (mockup 02).
  late Map<String, Set<String>> perfect = newUser
      ? {}
      : {
          'child-rafi': {'chef_2'},
        };

  /// 12 hari beruntun sampai kemarin, hari ini baru 10 dari 15 menit.
  late List<StreakActivity> activities = newUser
      ? []
      : [
          for (var i = 1; i <= 12; i++)
            ChildStreakActivity(
              sessionKey: 'demo-$i',
              completedAt: now.subtract(Duration(days: i)),
              minutes: i == 3 ? 30 : 15,
              roleId: i.isEven ? 'chef' : 'doctor',
              childIds: const ['child-rafi'],
            ),
          ChildStreakActivity(
            sessionKey: 'demo-today',
            completedAt: now.subtract(const Duration(hours: 2)),
            minutes: 10,
            roleId: 'chef',
            childIds: const ['child-nara'],
          ),
        ];
}

class FakeAccountRepository implements AccountRepository {
  FakeAccountRepository(this.data);

  final FakeData data;

  @override
  Future<Account?> currentAccount() async => data.account;

  @override
  Future<void> setDailyGoal(int minutes) async {
    data.account = _copy(dailyGoalMinutes: minutes);
  }

  @override
  Future<void> setAccountType(AccountType type) async {
    data.account = _copy(type: type);
  }

  @override
  Future<void> setHonorific(String honorific) async {
    data.account = _copy(honorific: honorific);
  }

  Account _copy({int? dailyGoalMinutes, AccountType? type, String? honorific}) {
    final a = data.account;
    return Account(
      id: a.id,
      name: a.name,
      email: a.email,
      type: type ?? a.type,
      plan: a.plan,
      planSource: a.planSource,
      dailyGoalMinutes: dailyGoalMinutes ?? a.dailyGoalMinutes,
      fish: a.fish,
      streakFreezes: a.streakFreezes,
      honorific: honorific ?? a.honorific,
      languageCode: a.languageCode,
    );
  }
}

class FakeChildRepository implements ChildRepository {
  FakeChildRepository(this.data);

  final FakeData data;

  @override
  Future<List<ChildProfile>> children() async => data.children;

  /// Jumlah percobaan gagal sebelum berhasil (tes alur coba lagi).
  int failTimes = 0;

  @override
  Future<String> createChild(NewChild child, {String? existingId}) async {
    if (failTimes > 0) {
      failTimes--;
      throw const AppException(AppErrorCode.offline);
    }
    final id = existingId ?? 'child-${data.children.length + 1}';
    data.children = [
      ...data.children,
      ChildProfile(
        id: id,
        name: child.name,
        age: child.age,
        colorIndex: child.colorIndex,
        interests: child.interests,
        learningStyles: child.learningStyles,
        focusSkills: child.focusSkills,
      ),
    ];
    return id;
  }
}

class FakeMissionRepository implements MissionRepository {
  FakeMissionRepository(this.data);

  final FakeData data;
  final Map<String, MissionRunResult> _saved = {};

  /// Jumlah sesi yang benar-benar tersimpan (untuk tes idempotensi).
  int get savedRuns => _saved.length;

  @override
  Future<List<RoleData>> roles() async => kDemoRoles;

  @override
  Future<List<MissionData>> missionsForRole(String roleId) async =>
      kDemoMissions.where((m) => m.roleId == roleId).toList();

  @override
  Future<Map<String, Set<String>>> completedMissionIds(
    List<String> childIds,
  ) async =>
      {for (final id in childIds) id: data.completed[id] ?? {}};

  @override
  Future<Map<String, Set<String>>> perfectMissionIds(
    List<String> childIds,
  ) async =>
      {for (final id in childIds) id: data.perfect[id] ?? {}};

  @override
  Future<List<StreakActivity>> streakActivities() async => data.activities;

  @override
  Future<MissionRunResult> previewMissionRun(MissionRunInput input) async =>
      _compute(input);

  @override
  Future<MissionRunResult> completeMissionRun(MissionRunInput input) async {
    final existing = _saved[input.runId];
    if (existing != null) return existing; // idempoten (QA §5)
    final result = _compute(input).withLogIds({
      for (final id in input.childIds) id: 'log-${input.runId}-$id',
    });
    _saved[input.runId] = result;
    if (input.photoCount > 0 && input.hasReflection) {
      for (final id in input.childIds) {
        data.perfect.putIfAbsent(id, () => {}).add(input.mission.id);
      }
    }
    data.activities = [
      ...data.activities,
      ChildStreakActivity(
        sessionKey: input.runId,
        completedAt: input.completedAt,
        minutes: input.mission.durationMinutes,
        roleId: input.mission.roleId,
        childIds: input.childIds,
      ),
    ];
    for (final p in result.participants) {
      data.completed.putIfAbsent(p.childId, () => {}).add(input.mission.id);
    }
    data.children = [
      for (final c in data.children)
        _withXp(c, result.participants.where((p) => p.childId == c.id)),
    ];
    return result;
  }

  MissionRunResult _compute(MissionRunInput input) => computeRunResult(
        input: input,
        account: data.account,
        children: data.children,
        completedByChild: data.completed,
        activitiesBefore: data.activities,
        frozenDays: const {},
        missionRoles: {for (final m in kDemoMissions) m.id: m.roleId},
      );

  ChildProfile _withXp(ChildProfile c, Iterable<ParticipantResult> results) {
    if (results.isEmpty) return c;
    final gained = results.fold<int>(0, (s, r) => s + r.xp.total);
    return ChildProfile(
      id: c.id,
      name: c.name,
      age: c.age,
      avatarUrl: c.avatarUrl,
      totalXp: c.totalXp + gained,
      interests: c.interests,
      learningStyles: c.learningStyles,
      focusSkills: c.focusSkills,
      colorIndex: c.colorIndex,
    );
  }
}

/// Peran contoh (id sama dengan `roles_master.id`).
const kDemoRoles = [
  RoleData(id: 'doctor', nameId: 'Dokter Kecil', nameEn: 'Little Doctor'),
  RoleData(id: 'chef', nameId: 'Koki Kecil', nameEn: 'Little Chef'),
  RoleData(id: 'artist', nameId: 'Seniman Kecil', nameEn: 'Little Artist'),
  RoleData(id: 'teacher', nameId: 'Guru Kecil', nameEn: 'Little Teacher'),
  RoleData(id: 'athlete', nameId: 'Atlet Kecil', nameEn: 'Little Athlete'),
];

MissionData _m(
  String id,
  String role,
  String title, {
  int minutes = 15,
  Map<String, int> skills = const {'cognitive': 2},
  bool capstone = false,
  List<String> steps = const [],
  List<String> tools = const [],
}) =>
    MissionData(
      id: id,
      roleId: role,
      titleId: title,
      titleEn: title,
      durationMinutes: minutes,
      xpReward: capstone ? 60 : 20,
      isCapstone: capstone,
      skillsReward: skills,
      stepsId: [
        for (final t in steps) MissionStep(instructions: [t]),
      ],
      stepsEn: [
        for (final t in steps) MissionStep(instructions: [t]),
      ],
      toolsId: tools,
      toolsEn: tools,
      tipId: 'Libatkan indra: "Coba rasakan, remahannya kasar atau halus?"',
    );

/// Misi contoh dari HANDOFF 02 (judul selain yang sudah ada di data asli
/// adalah contoh, bukan konten final).
final kDemoMissions = <MissionData>[
  _m(
    'doctor_1',
    'doctor',
    'Kuman Takut Sabun',
    skills: const {'cognitive': 3, 'empathy': 2, 'motoric': 1},
  ),
  _m(
    'doctor_2',
    'doctor',
    'Detak Jantung Boneka',
    skills: const {'empathy': 3},
  ),
  _m(
    'doctor_3',
    'doctor',
    'Klinik Boneka',
    skills: const {'empathy': 2, 'literacy': 1},
  ),
  _m('doctor_4', 'doctor', 'Perban Pahlawan', skills: const {'motoric': 3}),
  _m('doctor_5', 'doctor', 'Hari Dokter', capstone: true, minutes: 30),
  _m('chef_1', 'chef', 'Salad Pelangi', skills: const {'cognitive': 2}),
  _m('chef_2', 'chef', 'Roti Isi Wajah Lucu', skills: const {'creativity': 3}),
  _m(
    'chef_3',
    'chef',
    'Membuat Bola Biskuit',
    skills: const {'motoric': 3, 'cognitive': 2},
    steps: const [
      'Cuci tangan dulu. Masukkan biskuit ke plastik bersih, lalu pukul dan tekan sampai jadi remahan halus.',
      'Tuang susu kental manis sedikit demi sedikit, aduk, lalu bentuk bola kecil.',
      'Gulingkan bola ke topping dan susun di piring.',
    ],
    tools: const [
      'Biskuit kering',
      'Plastik bersih',
      'Susu kental manis',
      'Topping',
    ],
  ),
  _m(
    'chef_4',
    'chef',
    'Jus Tiga Warna',
    skills: const {'cognitive': 2, 'motoric': 1},
  ),
  _m('chef_5', 'chef', 'Piknik Koki', capstone: true, minutes: 30),
  _m(
    'artist_1',
    'artist',
    'Cap Jari Warna-warni',
    skills: const {'creativity': 3},
  ),
  _m(
    'artist_2',
    'artist',
    'Jalan-jalan Kolase Alam',
    skills: const {'creativity': 2, 'motoric': 1},
  ),
  _m('artist_3', 'artist', 'Topeng Kertas', skills: const {'creativity': 3}),
  _m('artist_4', 'artist', 'Lukis Batu', skills: const {'creativity': 2}),
  _m('artist_5', 'artist', 'Pameran Mini', capstone: true, minutes: 30),
  _m(
    'teacher_1',
    'teacher',
    'Mengajari Mainan',
    skills: const {'literacy': 2, 'empathy': 1},
  ),
  _m('teacher_2', 'teacher', 'Kelas Huruf', skills: const {'literacy': 3}),
  _m(
    'teacher_3',
    'teacher',
    'Dongeng Boneka',
    skills: const {'literacy': 2, 'empathy': 2},
  ),
  _m('teacher_4', 'teacher', 'Kuis Hewan', skills: const {'cognitive': 2}),
  _m('teacher_5', 'teacher', 'Hari Guru Kecil', capstone: true, minutes: 30),
  _m(
    'athlete_1',
    'athlete',
    'Lari Estafet Bantal',
    skills: const {'motoric': 3},
  ),
  _m('athlete_2', 'athlete', 'Yoga Hewan', skills: const {'motoric': 2}),
  _m('athlete_3', 'athlete', 'Lempar Tangkap', skills: const {'motoric': 3}),
  _m(
    'athlete_4',
    'athlete',
    'Lompat Melewati Warna',
    skills: const {'motoric': 2, 'cognitive': 1},
  ),
  _m('athlete_5', 'athlete', 'Olimpiade Rumah', capstone: true, minutes: 30),
];

/// Repository momen palsu: mencatat foto dan refleksi yang disimpan.
class FakeMomentRepository implements MomentRepository {
  FakeMomentRepository([this.data]);

  final FakeData? data;
  final Map<String, int> photosByRun = {};
  final Map<String, RunReflection> reflections = {};

  /// Jika diisi, setiap panggilan gagal dengan error ini (uji error).
  AppException? failWith;

  @override
  Future<int> savePhotos({
    required String runId,
    required Map<String, String> logIds,
    required List<Uint8List> photos,
  }) async {
    final f = failWith;
    if (f != null) throw f;
    photosByRun[runId] = photos.length;
    return photos.length;
  }

  @override
  Future<void> saveReflection({
    required String runId,
    required Map<String, String> logIds,
    required RunReflection reflection,
  }) async {
    final f = failWith;
    if (f != null) throw f;
    reflections[runId] = reflection;
  }
}
