import '../../core/game/quests.dart';
import '../models/models.dart';

/// Satu momen di Memori (09, 34): satu sesi misi yang punya foto. Foto
/// jurnal lama (per log anak) dan foto v2 (per sesi) sama-sama tampil
/// (DECISIONS B6).
class Moment {
  const Moment({
    required this.id,
    required this.missionId,
    required this.roleId,
    required this.completedAt,
    required this.childIds,
    required this.photoUrls,
    this.note,
    this.xp = 0,
    this.skills = const {},
  });

  /// Run id v2, atau `log:<id>` untuk sesi lama.
  final String id;
  final String missionId;
  final String roleId;
  final DateTime completedAt;
  final List<String> childIds;

  /// URL tampil (publik untuk foto lama, signed URL untuk bucket privat).
  final List<String> photoUrls;

  /// Catatan refleksi (34 "kutipan").
  final String? note;
  final int xp;
  final Map<String, int> skills;
}

abstract interface class MemoryRepository {
  /// Momen berfoto milik [childIds], terbaru dulu.
  Future<List<Moment>> moments(List<String> childIds);
}

/// Keadaan peti harian (10).
class ChestState {
  const ChestState({
    this.opened = false,
    this.fish = 0,
    this.freeze = false,
    this.serverReady = true,
  });

  final bool opened;
  final int fish;
  final bool freeze;

  /// `false` sebelum migrasi 0008/0011: peti dan toko belum bisa dipakai.
  final bool serverReady;
}

abstract interface class ChallengeRepository {
  /// Hitungan tantangan hari [today] (hari Jakarta, UTC tengah malam).
  Future<QuestCounters> counters(DateTime today);

  Future<ChestState> chest(DateTime today);

  /// Buka peti hari ini. Melempar [AppException] jika belum boleh.
  Future<ChestState> openChest(DateTime today);

  /// Beli Pembeku Streak (100 ikan, maksimal 2).
  Future<void> buyFreeze();
}

abstract interface class ProgressRepository {
  /// Poin skill total per kunci skill (`child_stats`).
  Future<Map<String, int>> skillTotals(String childId);

  /// Riwayat misi selesai satu anak (terbaru dulu).
  Future<List<MissionLog>> logs(String childId);

  /// Peran yang sertifikatnya sudah diraih dengan aturan lama
  /// (semua lencana prasyarat `certifications_master`).
  Future<Set<String>> legacyCertificateRoles(String childId);
}
