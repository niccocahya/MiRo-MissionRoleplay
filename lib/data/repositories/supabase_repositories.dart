import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/constants/skills.dart';
import '../../core/game/quests.dart';
import '../../core/game/streak.dart';
import '../../core/services/crash_reporting.dart';
import '../../core/utils/miro_date.dart';
import '../models/json_read.dart';
import 'supabase_repository.dart';
import '../models/models.dart';
import 'account_actions.dart';
import 'phase5_repositories.dart';
import 'repositories.dart';
import 'run_math.dart';
import 'supabase_errors.dart';

part 'supabase_phase5.dart';

/// Implementasi Supabase (ARCHITECTURE §5).
///
/// Bekerja **sebelum dan sesudah** migrasi Fase 2: kolom baru yang belum ada
/// disimpan di perangkat dulu (`_LocalOverrides`), dan `completeMissionRun`
/// memakai RPC jika sudah dipasang, selain itu jalur tulis lama yang sama
/// dengan `mission_journal_screen.dart` (plus bonus XP di `earned_xp`, H2).

SupabaseClient get _db => Supabase.instance.client;

/// Error PostgREST/Postgres yang berarti "kolom/fungsi belum ada" (migrasi
/// belum diterapkan).
bool _isMissingSchema(Object e) => isMissingSchemaError(e);

/// Ubah error teknis menjadi [AppException] (UI memilih pesan ramah).
/// Kegagalan jaringan: soket, batas waktu, atau `ClientException` dari
/// paket http yang dipakai klien Supabase.
bool isNetworkError(Object e) =>
    e is SocketException ||
    e is TimeoutException ||
    e.runtimeType.toString() == 'ClientException' ||
    (e is StorageException && e.message.contains('SocketException'));

/// Ambil data; jika gagal karena jaringan, pakai salinan terakhir di
/// perangkat (offline, PERFORMANCE §7). Kunci memuat uid agar akun lain di
/// HP yang sama tidak membaca data ini.
Future<T> _cachedJson<T>(String key, Future<T> Function() fetch) async {
  final prefs = await SharedPreferences.getInstance();
  final k = 'cache.${_uid ?? 'anon'}.$key';
  try {
    final v = await fetch();
    await prefs.setString(k, jsonEncode(v));
    return v;
  } catch (e) {
    final cached = prefs.getString(k);
    if (!isNetworkError(e) || cached == null) rethrow;
    return jsonDecode(cached) as T;
  }
}

Never _rethrow(Object e, StackTrace st) {
  if (e is AppException) throw e;
  if (isNetworkError(e)) {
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

  static Future<void> remove(String uid, String field) async =>
      (await SharedPreferences.getInstance()).remove(_key(uid, field));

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
      final Map<String, dynamic>? row = await _cachedJson(
        'parent',
        () => _db.from('parents').select().eq('id', uid).maybeSingle(),
      );
      if (row == null) return null;
      final local = await _LocalOverrides.read(uid);
      if (local.isEmpty) return Account.fromJson(row);
      // Nilai yang disimpan di HP sebelum migrasi 0001 adalah pilihan
      // pengguna; kolom server masih berisi nilai bawaan. Kirim sekali ke
      // server lalu hapus dari HP. Sebelum migrasi: tetap dipakai dari HP.
      final merged = {...row, ...local};
      for (final e in local.entries) {
        if (!row.containsKey(e.key)) continue;
        try {
          if (row[e.key] != e.value) {
            await _db.from('parents').update({e.key: e.value}).eq('id', uid);
          }
          await _LocalOverrides.remove(uid, e.key);
        } catch (_) {
          // Coba lagi saat akun dimuat berikutnya; nilai HP tetap dipakai.
        }
      }
      return Account.fromJson(merged);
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
      final id = await SupabaseRepository().submitOnboardingData(
        name: child.name,
        age: child.age,
        interests: child.interests,
        learningStyles: child.learningStyles,
        parentGoals: child.focusSkills,
        timePreference: '${child.dailyGoalMinutes}',
        existingChildId: existingId,
      );
      await saveChildColor(id, child.colorIndex);
      return id;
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
      final Map data = await _cachedJson('children', () async {
        final rows = await _db
            .from('children')
            .select()
            .eq('parent_id', uid)
            .order('created_at');
        final ids = [for (final r in rows) readString(r['id'])];
        final qs = ids.isEmpty
            ? const <Map<String, dynamic>>[]
            : await _db
                .from('questionnaires')
                .select('child_id, interests, learning_styles, parent_goals')
                .inFilter('child_id', ids);
        return {'rows': rows, 'qs': qs};
      });
      final rows = (data['rows'] as List).cast<Map<String, dynamic>>();
      final qs = (data['qs'] as List).cast<Map<String, dynamic>>();
      if (rows.isEmpty) return const [];
      final byChild = {for (final q in qs) readString(q['child_id']): q};
      CrashReporting.registerSensitive(rows.map((r) => readString(r['name'])));
      final prefs = await SharedPreferences.getInstance();
      // Warna yang tersimpan di HP sebelum migrasi 0012: kirim sekali.
      for (final r in rows) {
        final id = readString(r['id']);
        final local = prefs.getInt('child_color.$id');
        if (local == null || !r.containsKey('avatar_color')) continue;
        try {
          if (r['avatar_color'] == null) {
            await _db
                .from('children')
                .update({'avatar_color': local}).eq('id', id);
            r['avatar_color'] = local;
          }
          await prefs.remove('child_color.$id');
        } catch (_) {
          // Coba lagi lain kali; warna HP tetap dipakai di bawah.
        }
      }
      return [
        for (final r in rows)
          ChildProfile.fromJson(
            {
              ...r,
              // Warna pilihan tersimpan di perangkat sebelum migrasi 0012.
              if (r['avatar_color'] == null &&
                  prefs.getInt('child_color.${readString(r['id'])}') != null)
                'avatar_color':
                    prefs.getInt('child_color.${readString(r['id'])}'),
            },
            questionnaire: byChild[readString(r['id'])],
          ),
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
  final sorted = [
    for (final m in missions)
      if (m.isActive) m,
  ]..sort((a, b) {
      final ka = a.orderKey, kb = b.orderKey;
      if (ka != null && kb != null && ka != kb) return ka.compareTo(kb);
      if ((ka == null) != (kb == null)) return ka == null ? 1 : -1;
      return _naturalCompare(a.id, b.id);
    });
  // Misi Puncak hanya dari data (`is_capstone`), tidak ditebak dari urutan:
  // konten Puncak belum ditulis (K36).
  return sorted;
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
    // Cache konten misi agar bisa dimainkan tanpa jaringan (PERFORMANCE §7).
    final prefs = await SharedPreferences.getInstance();
    List<Map<String, dynamic>> rows;
    try {
      rows = await _db.from('missions_master').select();
      await prefs.setString('missions_cache', jsonEncode(rows));
    } catch (e) {
      final cached = prefs.getString('missions_cache');
      if (!isNetworkError(e) || cached == null) rethrow;
      rows = (jsonDecode(cached) as List).cast<Map<String, dynamic>>();
    }
    final parsed = [
      for (final r in rows) _withImageUrls(MissionData.fromJson(r)),
    ];
    final byRole = <String, List<MissionData>>{};
    for (final m in parsed) {
      byRole.putIfAbsent(m.roleId, () => []).add(m);
    }
    return _allMissions = [for (final l in byRole.values) ...orderMissions(l)];
  }

  @override
  Future<List<RoleData>> roles() async {
    try {
      final List rows = await _cachedJson(
        'roles',
        () => _db.from('roles_master').select(),
      );
      return [
        for (final r in rows) RoleData.fromJson(r as Map<String, dynamic>),
      ];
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
      final List rows = await _cachedJson(
        'done.${childIds.join(',')}',
        () => _db
            .from('mission_logs')
            .select('child_id, mission_id')
            .inFilter('child_id', childIds)
            .eq('status', 'completed'),
      );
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
      final minutes = {
        for (final m in await _missions()) m.id: m.durationMinutes,
      };
      if (kids.isEmpty) return _classActivities(minutes);
      final List rows = await _cachedJson(
        'logs',
        () => _db.from('mission_logs').select().inFilter(
          'child_id',
          [for (final k in kids) k.id],
        ).eq('status', 'completed'),
      );
      final bySession = <String, ChildStreakActivity>{};
      for (final r in rows) {
        final log = MissionLog.fromJson(r);
        final at = log.completedAt;
        if (at == null) continue;
        // Data lama: satu baris per anak; sesi yang sama = misi + menit.
        final key = log.runId ??
            '${log.missionId}|${at.toUtc().toIso8601String().substring(0, 16)}';
        final prev = bySession[key];
        bySession[key] = ChildStreakActivity(
          sessionKey: key,
          completedAt: at,
          minutes: minutes[log.missionId] ?? 10,
          roleId: log.roleId,
          childIds: [...?prev?.childIds, log.childId],
        );
      }
      return bySession.values.toList();
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  /// Akun Guru: streak dari sesi kelas (0004/0007). Sebelum migrasi: kosong.
  Future<List<StreakActivity>> _classActivities(
    Map<String, int> minutes,
  ) async {
    try {
      final rows = await _db
          .from('mission_runs')
          .select('id, mission_id, completed_at')
          .not('classroom_id', 'is', null);
      return [
        for (final r in rows)
          if (readDate(r['completed_at']) case final at?)
            ChildStreakActivity(
              sessionKey: readString(r['id']),
              completedAt: at,
              minutes: minutes[readString(r['mission_id'])] ?? 10,
            ),
      ];
    } catch (e) {
      if (_isMissingSchema(e)) return const [];
      rethrow;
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
      missionRoles: {for (final m in await _missions()) m.id: m.roleId},
    );
  }

  @override
  Future<Map<String, Set<String>>> perfectMissionIds(
    List<String> childIds,
  ) async {
    if (childIds.isEmpty) return const {};
    try {
      final rows = await _db
          .from('mission_run_participants')
          .select('child_id, mission_runs!inner(mission_id, photo_count, '
              'has_reflection)')
          .inFilter('child_id', childIds);
      final out = {for (final id in childIds) id: <String>{}};
      for (final r in rows) {
        final run = r['mission_runs'];
        if (run is! Map) continue;
        if (readInt(run['photo_count']) > 0 &&
            readBool(run['has_reflection'])) {
          out[readString(r['child_id'])]?.add(readString(run['mission_id']));
        }
      }
      return out;
    } catch (e, st) {
      // Sebelum migrasi 0004 belum ada data sesi: tidak ada yang Sempurna.
      if (_isMissingSchema(e)) return const {};
      _rethrow(e, st);
    }
  }

  @override
  Future<MissionRunResult> previewMissionRun(MissionRunInput input) =>
      _compute(input);

  @override
  Future<MissionRunResult> completeMissionRun(MissionRunInput input) async {
    try {
      final result = await _compute(input);
      var ids = <String, String>{};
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
        final logs = await _db
            .from('mission_logs')
            .select('id, child_id')
            .eq('run_id', input.runId);
        ids = {
          for (final r in logs) readString(r['child_id']): readString(r['id']),
        };
      } catch (e) {
        if (!_isMissingSchema(e)) rethrow;
        // RPC belum dipasang (migrasi belum diterapkan): jalur lama.
        ids = await _legacyWrite(input, result);
      }
      return result.withLogIds(ids);
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  /// Penulisan lama per anak (sama dengan `mission_journal_screen.dart`),
  /// dengan bonus XP ditulis ke `earned_xp` (H2). Tidak atomik; RPC
  /// menggantikannya begitu migrasi diterapkan (H10).
  Future<Map<String, String>> _legacyWrite(
    MissionRunInput input,
    MissionRunResult r,
  ) async {
    final at = input.completedAt.toUtc().toIso8601String();
    final ids = <String, String>{};
    for (final p in r.participants) {
      final earnedSkills = {
        for (final e in p.skillGains.entries) e.key: e.value,
      };
      final log = await _db
          .from('mission_logs')
          .insert({
            'child_id': p.childId,
            'role_id': input.mission.roleId,
            'mission_id': input.mission.id,
            'status': p.isReplay ? 'replayed' : 'completed',
            'earned_xp': p.xp.total,
            'earned_skills': earnedSkills,
            'completed_at': at,
          })
          .select('id')
          .single();
      ids[p.childId] = readString(log['id']);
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
    return ids;
  }
}

/// Foto momen dan refleksi (07, 08).
///
/// Foto: bucket privat `memories` + tabel `memories` (migrasi 0005, H3).
/// Sebelum migrasi diterapkan, jalur lama dipakai apa adanya (bucket
/// `mission-assets` + `journals`) supaya fitur tidak hilang; foto itu ikut
/// disalin ke bucket privat oleh skrip H3. Refleksi: tabel `reflections`
/// lama, satu baris per log anak.
class SupabaseMomentRepository implements MomentRepository {
  @override
  Future<int> savePhotos({
    required String runId,
    required Map<String, String> logIds,
    required List<Uint8List> photos,
  }) async {
    final uid = _uid;
    if (uid == null) throw const AppException(AppErrorCode.auth);
    if (photos.isEmpty) return 0;
    try {
      try {
        return await _savePrivate(uid, runId, photos);
      } catch (e) {
        if (!_isMissingSchema(e) && !_isMissingBucket(e)) rethrow;
        return await _saveLegacy(uid, runId, logIds, photos);
      }
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  static bool _isMissingBucket(Object e) =>
      e is StorageException &&
      (e.statusCode == '404' || e.message.toLowerCase().contains('bucket'));

  Future<int> _savePrivate(
    String uid,
    String runId,
    List<Uint8List> photos,
  ) async {
    final bucket = _db.storage.from('memories');
    final existing =
        await _db.from('memories').select('storage_path').eq('run_id', runId);
    final have = {for (final r in existing) readString(r['storage_path'])};
    for (var i = 0; i < photos.length; i++) {
      final path = '$uid/$runId/$i.jpg';
      if (have.contains(path)) continue; // coba lagi: tidak dobel (QA §5)
      await bucket.uploadBinary(
        path,
        photos[i],
        fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
      );
      await _db.from('memories').insert({
        'account_id': uid,
        'run_id': runId,
        'storage_path': path,
      });
    }
    return photos.length;
  }

  Future<int> _saveLegacy(
    String uid,
    String runId,
    Map<String, String> logIds,
    List<Uint8List> photos,
  ) async {
    final bucket = _db.storage.from('mission-assets');
    final urls = <String>[];
    for (var i = 0; i < photos.length; i++) {
      final path = '$uid/run_${runId}_$i.jpg';
      await bucket.uploadBinary(
        path,
        photos[i],
        fileOptions: const FileOptions(contentType: 'image/jpeg', upsert: true),
      );
      urls.add(bucket.getPublicUrl(path));
    }
    for (final logId in logIds.values) {
      final existing =
          await _db.from('journals').select('id').eq('mission_log_id', logId);
      if (existing.isNotEmpty) continue;
      await _db.from('journals').insert([
        for (var i = 0; i < urls.length; i++)
          {'mission_log_id': logId, 'step_index': i, 'image_url': urls[i]},
      ]);
    }
    return photos.length;
  }

  @override
  Future<void> saveReflection({
    required String runId,
    required Map<String, String> logIds,
    required RunReflection reflection,
  }) async {
    if (reflection.isEmpty) return;
    try {
      for (final e in logIds.entries) {
        final existing = await _db
            .from('reflections')
            .select('id')
            .eq('mission_log_id', e.value);
        if (existing.isNotEmpty) continue;
        final child = reflection.childFeelings[e.key];
        await _db.from('reflections').insert({
          'mission_log_id': e.value,
          // Kolom lama menyimpan indeks 0 sampai 4.
          'parent_feeling': reflection.parentFeeling == null
              ? null
              : reflection.parentFeeling! - 1,
          'child_feeling': child == null ? null : child - 1,
          'notes': reflection.note.trim(),
          'created_at': DateTime.now().toUtc().toIso8601String(),
        });
      }
    } catch (e, st) {
      _rethrow(e, st);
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

/// Gambar langkah lama berupa path relatif di bucket publik `mission-assets`
/// dengan nama file tidak konsisten; layar mencoba kandidat berurutan
/// (sama seperti `SmartSupabaseImage` lama, plus `.PNG.jpg`).
MissionData _withImageUrls(MissionData m) {
  List<MissionStep> resolve(List<MissionStep> steps) => [
        for (final s in steps)
          s.withImages(missionImageCandidates(s.imageUrl, _publicAsset)),
      ];
  return m.withSteps(resolve(m.stepsId), resolve(m.stepsEn));
}

String _publicAsset(String path) =>
    _db.storage.from('mission-assets').getPublicUrl(path);

/// Kandidat URL untuk satu path gambar langkah.
List<String> missionImageCandidates(
  String? raw,
  String Function(String path) publicUrl,
) {
  if (raw == null || raw.trim().isEmpty) return const [];
  final p = raw.trim();
  if (p.startsWith('http')) return [p];
  final noExt =
      p.replaceAll(RegExp(r'\.(png|jpe?g)$', caseSensitive: false), '');
  return {
    p,
    '$noExt.jpg',
    '$p.jpg',
  }.map(publicUrl).toList();
}
