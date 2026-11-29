import 'dart:typed_data';

import '../../core/game/badges.dart';
import '../../core/game/mission_run.dart';
import '../../core/game/streak.dart';
import '../models/models.dart';

/// Antarmuka repository per domain (ARCHITECTURE §5). Widget tidak pernah
/// memanggil Supabase langsung; layar membaca lewat provider yang memakai
/// repository ini. Tiap repository punya versi Fake untuk tes dan galeri.
///
/// Error dibungkus [AppException] agar UI bisa memilih pesan ramah.

/// Kode error yang dipahami UI (ARCHITECTURE §5).
enum AppErrorCode { offline, auth, notFound, quota, unknown }

class AppException implements Exception {
  const AppException(this.code, [this.debugMessage]);

  final AppErrorCode code;

  /// Untuk log debug saja (tanpa data anak); tidak pernah ditampilkan.
  final String? debugMessage;

  @override
  String toString() => 'AppException(${code.name})';
}

abstract interface class AccountRepository {
  /// Akun yang sedang masuk, atau `null` jika belum masuk.
  Future<Account?> currentAccount();

  /// Target harian (17, 37). Disimpan lokal jika kolom belum ada (sebelum
  /// migrasi 0001).
  Future<void> setDailyGoal(int minutes);

  Future<void> setAccountType(AccountType type);

  Future<void> setHonorific(String honorific);
}

/// Data setup anak (layar 16, 24, 25, 26).
class NewChild {
  const NewChild({
    required this.name,
    required this.age,
    this.colorIndex = 0,
    this.interests = const [],
    this.learningStyles = const [],
    this.focusSkills = const [],
    this.dailyGoalMinutes = 15,
  });

  final String name;
  final int age;
  final int colorIndex;
  final List<String> interests;
  final List<String> learningStyles;

  /// Kunci skill (`cognitive`, ...), disimpan ke `parent_goals` (B15).
  final List<String> focusSkills;

  /// Disimpan juga ke `questionnaires.time_preference` (B15).
  final int dailyGoalMinutes;
}

abstract interface class ChildRepository {
  Future<List<ChildProfile>> children();

  /// Buat anak baru. [existingId] = coba lagi setelah gagal di tengah
  /// (baris anak sudah ada, hanya kuesioner yang perlu diulang).
  Future<String> createChild(NewChild child, {String? existingId});
}

/// Masukan satu sesi misi (PRD F5).
class MissionRunInput {
  const MissionRunInput({
    required this.runId,
    required this.mission,
    required this.childIds,
    required this.startedAt,
    required this.completedAt,
    this.photoCount = 0,
    this.hasReflection = false,
  });

  /// UUID dari klien: membuat `complete_mission_run` idempoten (QA §5).
  final String runId;
  final MissionData mission;
  final List<String> childIds;
  final DateTime startedAt;
  final DateTime completedAt;
  final int photoCount;
  final bool hasReflection;
}

/// Semua yang dibutuhkan urutan 05 → 08 → 21 → 31 (ARCHITECTURE §5), supaya
/// layar perayaan tidak menghitung sendiri.
class MissionRunResult {
  const MissionRunResult({
    required this.participants,
    required this.streakBefore,
    required this.streakAfter,
    this.badges = const {},
    this.logIds = const {},
  });

  final List<ParticipantResult> participants;
  final StreakState streakBefore;
  final StreakState streakAfter;

  /// Lencana baru per anak.
  final Map<String, List<BadgeAward>> badges;

  /// `mission_logs.id` per anak setelah tersimpan (untuk foto dan refleksi
  /// lama yang menempel ke log). Kosong pada hasil pratinjau.
  final Map<String, String> logIds;

  MissionRunResult withLogIds(Map<String, String> ids) => MissionRunResult(
        participants: participants,
        streakBefore: streakBefore,
        streakAfter: streakAfter,
        badges: badges,
        logIds: ids,
      );

  bool get goalMetNow => !streakBefore.todayMet && streakAfter.todayMet;
  int get xpShown => participants.isEmpty ? 0 : participants.first.xp.total;
}

abstract interface class MissionRepository {
  Future<List<RoleData>> roles();

  /// Misi satu peran, terurut. Misi terakhir di tiap peran = Misi Puncak
  /// sampai kolom `is_capstone` ada (H8).
  Future<List<MissionData>> missionsForRole(String roleId);

  /// Misi yang sudah selesai (status `completed`) per anak.
  Future<Map<String, Set<String>>> completedMissionIds(List<String> childIds);

  /// Misi "Sempurna" per anak: pernah diselesaikan dengan foto dan refleksi
  /// (dari `mission_runs`; kosong sebelum migrasi 0004).
  Future<Map<String, Set<String>>> perfectMissionIds(List<String> childIds);

  /// Aktivitas untuk streak akun (semua anak, tiap sesi sekali).
  Future<List<StreakActivity>> streakActivities();

  /// Hitung hasil tanpa menulis apa pun (layar 05 sebelum refleksi).
  Future<MissionRunResult> previewMissionRun(MissionRunInput input);

  /// Simpan sesi. Idempoten berdasarkan [MissionRunInput.runId].
  Future<MissionRunResult> completeMissionRun(MissionRunInput input);
}

/// Refleksi setelah misi (08). Nilai perasaan 1 sampai 5.
class RunReflection {
  const RunReflection({
    this.parentFeeling,
    this.childFeelings = const {},
    this.note = '',
  });

  final int? parentFeeling;
  final Map<String, int> childFeelings;
  final String note;

  bool get isEmpty =>
      parentFeeling == null && childFeelings.isEmpty && note.trim().isEmpty;
}

/// Foto momen (07) dan refleksi (08). Foto sudah dikompres dan bebas EXIF
/// (`ImageService`) sebelum sampai ke sini.
abstract interface class MomentRepository {
  /// Unggah foto ke Storage privat dan catat sebagai memori sesi [runId].
  /// Mengembalikan jumlah foto yang tersimpan.
  Future<int> savePhotos({
    required String runId,
    required Map<String, String> logIds,
    required List<Uint8List> photos,
  });

  Future<void> saveReflection({
    required String runId,
    required Map<String, String> logIds,
    required RunReflection reflection,
  });
}
