part of 'supabase_repositories.dart';

/// Memori dari dua sumber (DECISIONS B6, H3):
/// - foto jurnal lama: `mission_logs` → `journals.image_url` (publik);
/// - foto v2: tabel `memories` (bucket privat, signed URL 1 jam).
/// Log beberapa anak dari sesi yang sama digabung jadi satu momen.
class SupabaseMemoryRepository implements MemoryRepository {
  static const _signedSeconds = 3600;

  @override
  Future<List<Moment>> moments(List<String> childIds) async {
    if (childIds.isEmpty) return const [];
    try {
      final logs = [
        for (final r in await _db
            .from('mission_logs')
            .select()
            .inFilter('child_id', childIds)
            // Anak yang mengulang misi tercatat 'replayed'; tetap bagian dari
            // momen yang sama (main berdua, satu sudah pernah).
            .inFilter('status', const ['completed', 'replayed']))
          MissionLog.fromJson(r),
      ];
      if (logs.isEmpty) return const [];
      final logIds = [for (final l in logs) l.id];

      final photosByLog = <String, List<String>>{};
      for (final j in await _db
          .from('journals')
          .select('mission_log_id, image_url, step_index')
          .inFilter('mission_log_id', logIds)
          .order('step_index')) {
        final url = readStringOrNull(j['image_url']);
        if (url == null) continue;
        photosByLog
            .putIfAbsent(readString(j['mission_log_id']), () => [])
            .add(url);
      }

      final notes = <String, String>{};
      try {
        for (final r in await _db
            .from('reflections')
            .select('mission_log_id, notes')
            .inFilter('mission_log_id', logIds)) {
          final n = readStringOrNull(r['notes']);
          if (n != null) notes[readString(r['mission_log_id'])] = n;
        }
      } catch (e) {
        if (!_isMissingSchema(e)) rethrow;
      }

      final runPhotos = await _privatePhotos({
        for (final l in logs)
          if (l.runId != null) l.runId!,
      });

      // Satu momen per sesi: run_id, atau misi + menit selesai (data lama).
      final groups = <String, List<MissionLog>>{};
      for (final l in logs) {
        final at = l.completedAt;
        if (at == null) continue;
        final key = l.runId ??
            '${l.missionId}|${at.toUtc().toIso8601String().substring(0, 16)}';
        groups.putIfAbsent(key, () => []).add(l);
      }

      final out = <Moment>[];
      for (final e in groups.entries) {
        final g = e.value;
        final first = g.first;
        final urls = <String>{
          ...?runPhotos[first.runId],
          for (final l in g) ...?photosByLog[l.id],
        }.toList();
        if (urls.isEmpty) continue;
        out.add(
          Moment(
            id: first.runId ?? 'log:${first.id}',
            missionId: first.missionId,
            roleId: first.roleId,
            completedAt: first.completedAt!,
            childIds: [for (final l in g) l.childId],
            photoUrls: urls.take(3).toList(),
            note: [for (final l in g) notes[l.id]]
                .whereType<String>()
                .where((n) => n.trim().isNotEmpty)
                .firstOrNull,
            xp: first.earnedXp,
            skills: first.earnedSkills,
          ),
        );
      }
      out.sort((a, b) => b.completedAt.compareTo(a.completedAt));
      return out;
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  /// Foto bucket privat per run id. Sebelum migrasi 0005: kosong.
  Future<Map<String, List<String>>> _privatePhotos(Set<String> runIds) async {
    if (runIds.isEmpty) return const {};
    try {
      final rows = await _db
          .from('memories')
          .select('run_id, storage_path')
          .inFilter('run_id', runIds.toList())
          .order('storage_path');
      if (rows.isEmpty) return const {};
      final paths = [for (final r in rows) readString(r['storage_path'])];
      final signed = await _db.storage
          .from('memories')
          .createSignedUrls(paths, _signedSeconds);
      final urlByPath = {for (final s in signed) s.path: s.signedUrl};
      final out = <String, List<String>>{};
      for (final r in rows) {
        final url = urlByPath[readString(r['storage_path'])];
        if (url == null || url.isEmpty) continue;
        out.putIfAbsent(readString(r['run_id']), () => []).add(url);
      }
      return out;
    } catch (e) {
      if (_isMissingSchema(e) || e is StorageException) return const {};
      rethrow;
    }
  }
}

/// Tantangan harian dan peti (10). Hitungan dibaca dari data misi; peti dan
/// toko lewat RPC (0008, 0011) karena klien tidak boleh menulis ikan.
class SupabaseChallengeRepository implements ChallengeRepository {
  SupabaseChallengeRepository({ChildRepository? children})
      : _children = children ?? SupabaseChildRepository();

  final ChildRepository _children;

  @override
  Future<QuestCounters> counters(DateTime today) async {
    try {
      final kids = await _children.children();
      if (kids.isEmpty) return const QuestCounters();
      final logs = [
        // 'replayed' juga dihitung: misi yang diulang tetap sesi hari ini,
        // dan main berdua tetap dua anak walau satu sudah pernah.
        for (final r in await _db
            .from('mission_logs')
            .select()
            .inFilter('child_id', [for (final k in kids) k.id])
            .inFilter('status', const ['completed', 'replayed']))
          MissionLog.fromJson(r),
      ];
      return countQuests(
        logs: [
          for (final l in logs)
            if (l.completedAt != null)
              QuestLog(
                sessionKey: l.runId ??
                    '${l.missionId}|${l.completedAt!.toUtc().toIso8601String().substring(0, 16)}',
                roleId: l.roleId,
                childId: l.childId,
                completedAt: l.completedAt!,
              ),
        ],
        today: today,
        dayOf: MiroDate.dayOf,
        weekStart: MiroDate.weekStart(today),
        photos: await _photoSessionsToday(logs, today),
      );
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  Future<int> _photoSessionsToday(List<MissionLog> logs, DateTime today) async {
    final todayLogs = [
      for (final l in logs)
        if (l.completedAt != null && MiroDate.dayOf(l.completedAt!) == today) l,
    ];
    if (todayLogs.isEmpty) return 0;
    var n = 0;
    final journals = await _db
        .from('journals')
        .select('mission_log_id')
        .inFilter('mission_log_id', [for (final l in todayLogs) l.id]);
    n += journals.length;
    try {
      final runs = {
        for (final l in todayLogs)
          if (l.runId case final id?) id,
      };
      if (runs.isNotEmpty) {
        final mem = await _db
            .from('memories')
            .select('id')
            .inFilter('run_id', runs.toList());
        n += mem.length;
      }
    } catch (e) {
      if (!_isMissingSchema(e)) rethrow;
    }
    return n;
  }

  String _day(DateTime d) => d.toIso8601String().substring(0, 10);

  @override
  Future<ChestState> chest(DateTime today) async {
    final uid = _uid;
    if (uid == null) throw const AppException(AppErrorCode.auth);
    try {
      final row = await _db
          .from('chest_opens')
          .select('fish, gave_freeze')
          .eq('account_id', uid)
          .eq('day', _day(today))
          .maybeSingle();
      if (row == null) return const ChestState();
      return ChestState(
        opened: true,
        fish: readInt(row['fish']),
        freeze: readBool(row['gave_freeze']),
      );
    } catch (e, st) {
      if (_isMissingSchema(e)) return const ChestState(serverReady: false);
      _rethrow(e, st);
    }
  }

  @override
  Future<ChestState> openChest(DateTime today) async {
    try {
      final r = await _db.rpc('open_daily_chest');
      final m = r is Map ? r : const {};
      return ChestState(
        opened: true,
        fish: readInt(m['fish']),
        freeze: readBool(m['freeze']),
      );
    } catch (e, st) {
      if (e is PostgrestException && e.code == 'P0001') {
        throw AppException(AppErrorCode.quota, e.message);
      }
      _rethrow(e, st);
    }
  }

  @override
  Future<void> buyFreeze() async {
    try {
      await _db.rpc('buy_streak_freeze');
    } catch (e, st) {
      if (e is PostgrestException && e.code == 'P0001') {
        throw AppException(AppErrorCode.quota, e.message);
      }
      _rethrow(e, st);
    }
  }
}

/// Perkembangan anak (20) dan sertifikat (32).
class SupabaseProgressRepository implements ProgressRepository {
  @override
  Future<Map<String, int>> skillTotals(String childId) async {
    try {
      final row = await _db
          .from('child_stats')
          .select()
          .eq('child_id', childId)
          .maybeSingle();
      return {
        for (final s in kSkills) s.key: readInt(row?[s.statColumn]),
      };
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  @override
  Future<List<MissionLog>> logs(String childId) async {
    try {
      final rows = await _db
          .from('mission_logs')
          .select()
          .eq('child_id', childId)
          .eq('status', 'completed')
          .order('completed_at', ascending: false);
      return [for (final r in rows) MissionLog.fromJson(r)];
    } catch (e, st) {
      _rethrow(e, st);
    }
  }

  @override
  Future<Set<String>> legacyCertificateRoles(String childId) async {
    try {
      final certs = await _db
          .from('certifications_master')
          .select('role_id, required_achievement_ids');
      final have = {
        for (final r in await _db
            .from('child_achievements')
            .select('achievement_id')
            .eq('child_id', childId))
          readString(r['achievement_id']),
      };
      return {
        for (final c in certs)
          if (readStringList(c['required_achievement_ids']).isNotEmpty &&
              readStringList(c['required_achievement_ids'])
                  .every(have.contains))
            readString(c['role_id']),
      };
    } catch (e, st) {
      if (_isMissingSchema(e)) return const {};
      _rethrow(e, st);
    }
  }
}
