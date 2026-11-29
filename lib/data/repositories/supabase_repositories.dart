import 'dart:async';
import 'dart:io';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/skills.dart';
import '../../core/game/streak.dart';
import '../../core/services/crash_reporting.dart';
import '../models/json_read.dart';
import 'supabase_repository.dart';
import '../models/models.dart';
import 'repositories.dart';
import 'run_math.dart';

/// Implementasi Supabase (ARCHITECTURE §5).
///
/// Bekerja **sebelum dan sesudah** migrasi Fase 2: kolom baru yang belum ada
/// disimpan di perangkat dulu (`_LocalOverrides`), dan `completeMissionRun`
/// memakai RPC jika sudah dipasang, selain itu jalur tulis lama yang sama
/// dengan `mission_journal_screen.dart` (plus bonus XP di `earned_xp`, H2).

SupabaseClient get _db => Supabase.instance.client;

/// Error PostgREST/Postgres yang berarti "kolom/fungsi belum ada" (migrasi
/// belum diterapkan).
bool _isMissingSchema(Object e) =>
    e is PostgrestException &&
    const {'42703', 'PGRST204', 'PGRST202', '42883', '42P01'}.contains(e.code);

/// Ubah error teknis menjadi [AppException] (UI memilih pesan ramah).
Never _rethrow(Object e, StackTrace st) {
  if (e is AppException) throw e;
  if (e is SocketException || e is TimeoutException) {
    throw const AppException(AppErrorCode.offline);
  }
  if (e is AuthException) throw const AppException(AppErrorCode.auth);
  unawaited(CrashReporting.report(e, st));
  throw AppException(AppErrorCode.unknown, e.runtimeType.toString());
}

String? get _uid => _db.auth.currentUser?.id;

/// Nilai akun yang belum punya kolom di database (sebelum migrasi 0001).
class _LocalOverrides {
  static String _key(String uid, String field) => 'account.$uid.$field';

  static Future<Map<String, Object>> read(String uid) async {
    final p = await SharedPreferences.getInstance();
    final out = <String, Object>{};
    for (final f in const ['daily_goal_minutes', 'account_type', 'honorific']) {
      final v = p.get(_key(uid, f));
      if (v != null) out[f] = v;
    }
    return out;
  }

  static Future<void> write(String uid, String field, Object value) async {
    final p = await SharedPreferences.getInstance();
    if (value is int) {
      await p.setInt(_key(uid, field), value);
    } else {
      await p.setString(_key(uid, field), value.toString());
    }
  }
}

class SupabaseAccountRepository implements AccountRepository {
  @override
  Future<Account?> currentAccount() async {
    final uid = _uid;
    if (uid == null) return null;
    try {
      final row =
          await _db.from('parents').select().eq('id', uid).maybeSingle();
      if (row == null) return null;
      final local = await _LocalOverrides.read(uid);
      // Kolom di database menang; nilai lokal hanya mengisi yang belum ada.
      return Account.fromJson({
        for (final e in local.entries)
          if (!row.containsKey(e.key)) e.key: e.value,
        ...row,
      });
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  Future<void> _set(String field, Object value) async {
    final uid = _uid;
    if (uid == null) throw const AppException(AppErrorCode.auth);
    try {
      await _db.from('parents').update({field: value}).eq('id', uid);
    } catch (e, st) {
      if (_isMissingSchema(e)) {
        await _LocalOverrides.write(uid, field, value);
        return;
      }
      _rethrow(e, st);
    }
  }

  @override
  Future<void> setDailyGoal(int minutes) => _set('daily_goal_minutes', minutes);

  @override
  Future<void> setAccountType(AccountType type) =>
      _set('account_type', type.name);

  @override
  Future<void> setHonorific(String honorific) => _set('honorific', honorific);
}

class SupabaseChildRepository implements ChildRepository {
  /// Memakai jalur simpan yang sama dengan layar lama (`identify_page`), agar
  /// tabel dan isinya tidak berubah (DECISIONS B15).
  @override
  Future<String> createChild(NewChild child, {String? existingId}) async {
    try {
      return await SupabaseRepository().submitOnboardingData(
        name: child.name,
        age: child.age,
        interests: child.interests,
        learningStyles: child.learningStyles,
        parentGoals: child.focusSkills,
        timePreference: '${child.dailyGoalMinutes}',
        existingChildId: existingId,
      );
    } on OnboardingSubmitException catch (e, st) {
      if (e.childId != null) throw _PartialChild(e.childId!);
      _rethrow(e.cause, st);
    }
  }

  @override
  Future<List<ChildProfile>> children() async {
    final uid = _uid;
    if (uid == null) return const [];
    try {
      final rows = await _db
          .from('children')
          .select()
          .eq('parent_id', uid)
          .order('created_at');
      if (rows.isEmpty) return const [];
      final ids = [for (final r in rows) readString(r['id'])];
      final qs = await _db
          .from('questionnaires')
          .select('child_id, interests, learning_styles, parent_goals')
          .inFilter('child_id', ids);
      final byChild = {for (final q in qs) readString(q['child_id']): q};
      CrashReporting.registerSensitive(rows.map((r) => readString(r['name'])));
      return [
        for (final r in rows)
          ChildProfile.fromJson(r, questionnaire: byChild[readString(r['id'])]),
      ];
    } catch (e, st) {
      _rethrow(e, st);
    }
  }
}

/// Urutan alami id misi ("chef_2" < "chef_10").
int _naturalCompare(String a, String b) {
  final re = RegExp(r'(\d+)|(\D+)');
  final pa = re.allMatches(a).map((m) => m.group(0)!).toList();
  final pb = re.allMatches(b).map((m) => m.group(0)!).toList();
  for (var i = 0; i < pa.length && i < pb.length; i++) {
    final na = int.tryParse(pa[i]);
    final nb = int.tryParse(pb[i]);
    final c =
        (na != null && nb != null) ? na.compareTo(nb) : pa[i].compareTo(pb[i]);
    if (c != 0) return c;
  }
  return pa.length.compareTo(pb.length);
}

/// Urutan misi dalam peran + penetapan Misi Puncak (H8): jika data belum
/// punya `is_capstone`, misi terakhir di peran itu adalah Puncak.
List<MissionData> orderMissions(List<MissionData> missions) {
  final sorted = [...missions]..sort((a, b) => _naturalCompare(a.id, b.id));
  if (sorted.isEmpty || sorted.any((m) => m.isCapstone)) return sorted;
  return [...sorted.take(sorted.length - 1), sorted.last.asCapstone()];
}

class SupabaseMissionRepository implements MissionRepository {
  SupabaseMissionRepository({
    AccountRepository? accounts,
    ChildRepository? children,
  })  : _accounts = accounts ?? SupabaseAccountRepository(),
        _children = children ?? SupabaseChildRepository();

  final AccountRepository _accounts;
  final ChildRepository _children;
  List<MissionData>? _allMissions;

  Future<List<MissionData>> _missions() async {
    final cached = _allMissions;
    if (cached != null) return cached;
    final rows = await _db.from('missions_master').select();
    final parsed = rows.map(MissionData.fromJson).toList();
    final byRole = <String, List<MissionData>>{};
    for (final m in parsed) {
      byRole.putIfAbsent(m.roleId, () => []).add(m);
    }
    return _allMissions = [for (final l in byRole.values) ...orderMissions(l)];
  }

  @override
  Future<List<RoleData>> roles() async {
    try {
      final rows = await _db.from('roles_master').select();
      return rows.map(RoleData.fromJson).toList();
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  @override
  Future<List<MissionData>> missionsForRole(String roleId) async {
    try {
      return (await _missions()).where((m) => m.roleId == roleId).toList();
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  @override
  Future<Map<String, Set<String>>> completedMissionIds(
    List<String> childIds,
  ) async {
    if (childIds.isEmpty) return const {};
    try {
      final rows = await _db
          .from('mission_logs')
          .select('child_id, mission_id')
          .inFilter('child_id', childIds)
          .eq('status', 'completed');
      final out = {for (final id in childIds) id: <String>{}};
      for (final r in rows) {
        out[readString(r['child_id'])]?.add(readString(r['mission_id']));
      }
      return out;
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  @override
  Future<List<StreakActivity>> streakActivities() async {
    try {
      final kids = await _children.children();
      if (kids.isEmpty) return const [];
      final minutes = {
        for (final m in await _missions()) m.id: m.durationMinutes,
      };
      final rows = await _db.from('mission_logs').select().inFilter(
        'child_id',
        [for (final k in kids) k.id],
      ).eq('status', 'completed');
      final bySession = <String, ChildStreakActivity>{};
      for (final r in rows) {
        final log = MissionLog.fromJson(r);
        final at = log.completedAt;
        if (at == null) continue;
        final key = log.runId ?? log.id;
        final prev = bySession[key];
        bySession[key] = ChildStreakActivity(
          sessionKey: key,
          completedAt: at,
          minutes: minutes[log.missionId] ?? 10,
          childIds: [...?prev?.childIds, log.childId],
        );
      }
      return bySession.values.toList();
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  Future<MissionRunResult> _compute(MissionRunInput input) async {
    final account = await _accounts.currentAccount();
    if (account == null) throw const AppException(AppErrorCode.auth);
    return computeRunResult(
      input: input,
      account: account,
      children: await _children.children(),
      completedByChild: await completedMissionIds(input.childIds),
      activitiesBefore: await streakActivities(),
      frozenDays: const {},
    );
  }

  @override
  Future<MissionRunResult> previewMissionRun(MissionRunInput input) =>
      _compute(input);

  @override
  Future<MissionRunResult> completeMissionRun(MissionRunInput input) async {
    try {
      final result = await _compute(input);
      try {
        await _db.rpc(
          'complete_mission_run',
          params: {
            'p_run_id': input.runId,
            'p_mission_id': input.mission.id,
            'p_child_ids': input.childIds,
            'p_started_at': input.startedAt.toUtc().toIso8601String(),
            'p_completed_at': input.completedAt.toUtc().toIso8601String(),
            'p_photo_count': input.photoCount,
            'p_has_reflection': input.hasReflection,
          },
        );
      } catch (e) {
        if (!_isMissingSchema(e)) rethrow;
        // RPC belum dipasang (migrasi belum diterapkan): jalur lama.
        await _legacyWrite(input, result);
      }
      return result;
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  /// Penulisan lama per anak (sama dengan `mission_journal_screen.dart`),
  /// dengan bonus XP ditulis ke `earned_xp` (H2). Tidak atomik; RPC
  /// menggantikannya begitu migrasi diterapkan (H10).
  Future<void> _legacyWrite(MissionRunInput input, MissionRunResult r) async {
    final at = input.completedAt.toUtc().toIso8601String();
    for (final p in r.participants) {
      final earnedSkills = {
        for (final e in p.skillGains.entries) e.key: e.value,
      };
      await _db.from('mission_logs').insert({
        'child_id': p.childId,
        'role_id': input.mission.roleId,
        'mission_id': input.mission.id,
        'status': p.isReplay ? 'replayed' : 'completed',
        'earned_xp': p.xp.total,
        'earned_skills': earnedSkills,
        'completed_at': at,
      });
      if (p.isReplay) continue;

      final fresh = await _db
          .from('children')
          .select('total_xp')
          .eq('id', p.childId)
          .single();
      await _db
          .from('children')
          .update({'total_xp': readInt(fresh['total_xp']) + p.xp.total}).eq(
        'id',
        p.childId,
      );

      final progress = await _db
          .from('child_role_progress')
          .select('unlocked_level')
          .eq('child_id', p.childId)
          .eq('role_id', input.mission.roleId)
          .maybeSingle();
      if (progress == null) {
        await _db.from('child_role_progress').insert({
          'child_id': p.childId,
          'role_id': input.mission.roleId,
          'unlocked_level': 2,
        });
      } else {
        await _db
            .from('child_role_progress')
            .update({
              'unlocked_level':
                  readInt(progress['unlocked_level'], fallback: 1) + 1,
            })
            .eq('child_id', p.childId)
            .eq('role_id', input.mission.roleId);
      }

      if (earnedSkills.isNotEmpty) {
        final stats = await _db
            .from('child_stats')
            .select()
            .eq('child_id', p.childId)
            .maybeSingle();
        final update = {
          for (final e in earnedSkills.entries)
            skillStatColumn(e.key):
                readInt(stats?[skillStatColumn(e.key)]) + e.value,
        };
        if (stats == null) {
          await _db
              .from('child_stats')
              .insert({'child_id': p.childId, ...update});
        } else {
          await _db
              .from('child_stats')
              .update(update)
              .eq('child_id', p.childId);
        }
      }

      final badge = input.mission.achievementRewardId;
      if (badge != null) {
        try {
          await _db.from('child_achievements').insert({
            'child_id': p.childId,
            'achievement_id': badge,
            'unlocked_at': at,
          });
        } on PostgrestException catch (e) {
          if (e.code != '23505') rethrow; // sudah punya lencana ini
        }
      }
    }
  }
}

/// Anak sudah dibuat tetapi kuesioner gagal: UI mengulang dengan
/// `existingId` agar tidak ada anak dobel.
class _PartialChild extends AppException {
  _PartialChild(this.childId) : super(AppErrorCode.offline);
  final String childId;
}

/// Id anak yang sudah tersimpan sebagian dari [e], jika ada.
String? partialChildId(Object e) => e is _PartialChild ? e.childId : null;
