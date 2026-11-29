import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/game/class_stats.dart';
import '../../core/game/level.dart';
import '../models/json_read.dart';
import '../models/models.dart';
import 'repositories.dart';

/// Kelas milik akun Guru (`classrooms`, migrasi 0007). Tanpa data siswa:
/// hanya perkiraan jumlah siswa.
class Classroom {
  const Classroom({
    required this.id,
    required this.name,
    required this.ageRange,
    required this.estStudents,
    this.colorIndex = 0,
    this.totalXp = 0,
  });

  final String id;
  final String name;

  /// "5-6" dan seterusnya.
  final String ageRange;
  final int estStudents;
  final int colorIndex;
  final int totalXp;

  LevelInfo get level => levelFromXp(totalXp);

  factory Classroom.fromJson(Map<String, dynamic> j) => Classroom(
        id: readString(j['id']),
        name: readString(j['name']),
        ageRange: readString(j['age_range'], fallback: '5-6'),
        estStudents: readInt(j['est_students'], fallback: 20).clamp(1, 60),
        colorIndex: readInt(j['color_index']).clamp(0, 5),
        totalXp: readInt(j['total_xp']).clamp(0, 1 << 30),
      );
}

class NewClassroom {
  const NewClassroom({
    required this.name,
    required this.ageRange,
    required this.estStudents,
    required this.colorIndex,
  });

  final String name;
  final String ageRange;
  final int estStudents;
  final int colorIndex;
}

class ClassState {
  const ClassState({this.classes = const [], this.serverReady = true});

  final List<Classroom> classes;

  /// `false` sebelum migrasi 0007 diterapkan.
  final bool serverReady;
}

/// Satu sesi kelas yang sudah selesai.
class ClassRunRecord {
  const ClassRunRecord({
    required this.missionId,
    required this.completedAt,
    required this.session,
  });

  final String missionId;
  final DateTime completedAt;
  final ClassSession session;
}

class ClassRunInput {
  const ClassRunInput({
    required this.runId,
    required this.classroomId,
    required this.mission,
    required this.startedAt,
    required this.completedAt,
    required this.attendees,
    this.groups,
    this.photoCount = 0,
    this.teacherFeeling,
  });

  final String runId;
  final String classroomId;
  final MissionData mission;
  final DateTime startedAt;
  final DateTime completedAt;
  final int attendees;
  final int? groups;
  final int photoCount;
  final int? teacherFeeling;

  bool get hasReflection => teacherFeeling != null;
}

class ClassRunResult {
  const ClassRunResult({
    required this.xp,
    required this.totalXpBefore,
    required this.totalXpAfter,
  });

  final int xp;
  final int totalXpBefore;
  final int totalXpAfter;

  bool get leveledUp =>
      levelFromXp(totalXpAfter).level > levelFromXp(totalXpBefore).level;
}

abstract interface class ClassRepository {
  Future<ClassState> classes();
  Future<String> create(NewClassroom c);

  /// Sesi selesai satu kelas, terbaru dulu.
  Future<List<ClassRunRecord>> runs(String classroomId);
  Future<ClassRunResult> completeRun(ClassRunInput input);
}

bool _missing(Object e) =>
    e is PostgrestException &&
    const {'42703', 'PGRST202', 'PGRST205', '42883', '42P01'}.contains(e.code);

class SupabaseClassRepository implements ClassRepository {
  SupabaseClient get _db => Supabase.instance.client;

  AppException _wrap(Object e) => e is AppException
      ? e
      : e is PostgrestException && e.code == '42501'
          ? const AppException(AppErrorCode.auth)
          : const AppException(AppErrorCode.offline);

  @override
  Future<ClassState> classes() async {
    try {
      final rows = await _db
          .from('classrooms')
          .select()
          .isFilter('archived_at', null)
          .order('created_at');
      return ClassState(classes: [for (final r in rows) Classroom.fromJson(r)]);
    } catch (e) {
      if (_missing(e)) return const ClassState(serverReady: false);
      throw _wrap(e);
    }
  }

  @override
  Future<String> create(NewClassroom c) async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw const AppException(AppErrorCode.auth);
    try {
      final row = await _db
          .from('classrooms')
          .insert({
            'account_id': uid,
            'name': c.name,
            'age_range': c.ageRange,
            'est_students': c.estStudents,
            'color_index': c.colorIndex,
          })
          .select('id')
          .single();
      return readString(row['id']);
    } catch (e) {
      throw _wrap(e);
    }
  }

  @override
  Future<List<ClassRunRecord>> runs(String classroomId) async {
    try {
      final rows = await _db
          .from('mission_runs')
          .select('mission_id, completed_at, attendee_count, teacher_feeling, '
              'missions_master(role_id, duration_minutes, skills_reward)')
          .eq('classroom_id', classroomId)
          .order('completed_at', ascending: false);
      return [
        for (final r in rows)
          if (readDate(r['completed_at']) case final at?)
            ClassRunRecord(
              missionId: readString(r['mission_id']),
              completedAt: at,
              session: ClassSession(
                roleId: readString((r['missions_master'] as Map?)?['role_id']),
                minutes: readInt(
                  (r['missions_master'] as Map?)?['duration_minutes'],
                  fallback: 10,
                ),
                attendees: readInt(r['attendee_count'], fallback: 1),
                skillPoints: readIntMap(
                    (r['missions_master'] as Map?)?['skills_reward'],),
                mood: readIntOrNull(r['teacher_feeling']),
              ),
            ),
      ];
    } catch (e) {
      if (_missing(e)) return const [];
      throw _wrap(e);
    }
  }

  @override
  Future<ClassRunResult> completeRun(ClassRunInput i) async {
    try {
      final r = await _db.rpc(
        'complete_class_run',
        params: {
          'p_run_id': i.runId,
          'p_classroom_id': i.classroomId,
          'p_mission_id': i.mission.id,
          'p_started_at': i.startedAt.toUtc().toIso8601String(),
          'p_completed_at': i.completedAt.toUtc().toIso8601String(),
          'p_attendees': i.attendees,
          'p_groups': i.groups,
          'p_photo_count': i.photoCount,
          'p_has_reflection': i.hasReflection,
          'p_teacher_feeling': i.teacherFeeling,
        },
      ) as Map;
      return ClassRunResult(
        xp: readInt(r['xp']),
        totalXpBefore: readInt(r['total_xp_before']),
        totalXpAfter: readInt(r['total_xp_after']),
      );
    } catch (e) {
      throw _wrap(e);
    }
  }
}

/// Fake: kelas contoh mockup (TK B Melati, 24 siswa, level 7).
class FakeClassRepository implements ClassRepository {
  FakeClassRepository({this.serverReady = true, int sessions = 4})
      : _runs = [
          for (var i = 0; i < sessions; i++)
            ClassRunRecord(
              missionId: const [
                'chef_1',
                'chef_2',
                'athlete_1',
                'doctor_1',
              ][i % 4],
              completedAt: DateTime.utc(2026, 11, 26 - i, 3),
              session: ClassSession(
                roleId: const ['chef', 'chef', 'athlete', 'doctor'][i % 4],
                minutes: 15,
                attendees: 20 + i,
                skillPoints: const {'motoric': 3, 'cognitive': 2},
                mood: 4,
              ),
            ),
        ];

  final bool serverReady;
  final List<ClassRunRecord> _runs;
  final List<Classroom> list = [
    Classroom(
      id: 'class-melati',
      name: 'TK B Melati',
      ageRange: '5-6',
      estStudents: 24,
      colorIndex: 3,
      totalXp: totalXpForLevel(7),
    ),
    const Classroom(
      id: 'class-mawar',
      name: 'TK A Mawar',
      ageRange: '4-5',
      estStudents: 18,
      colorIndex: 1,
      totalXp: 120,
    ),
  ];
  final completed = <ClassRunInput>[];

  @override
  Future<ClassState> classes() async => ClassState(
      classes: serverReady ? list : const [], serverReady: serverReady,);

  @override
  Future<String> create(NewClassroom c) async {
    final id = 'class-${list.length + 1}';
    list.add(
      Classroom(
        id: id,
        name: c.name,
        ageRange: c.ageRange,
        estStudents: c.estStudents,
        colorIndex: c.colorIndex,
      ),
    );
    return id;
  }

  @override
  Future<List<ClassRunRecord>> runs(String classroomId) async =>
      classroomId == 'class-melati' ? _runs : const [];

  @override
  Future<ClassRunResult> completeRun(ClassRunInput input) async {
    completed.add(input);
    final xp = input.mission.xpReward +
        (input.photoCount > 0 ? 5 : 0) +
        (input.hasReflection ? 5 : 0);
    final c = list.firstWhere((c) => c.id == input.classroomId);
    return ClassRunResult(
      xp: xp,
      totalXpBefore: c.totalXp,
      totalXpAfter: c.totalXp + xp,
    );
  }
}
