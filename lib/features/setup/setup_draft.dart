import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/models.dart';
import '../../data/repositories/auth_repository.dart';
import '../../data/repositories/repositories.dart';

/// Provider auth (bisa ditimpa Fake di tes).
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => SupabaseAuthRepository(),
);

/// Pilihan yang dikumpulkan sepanjang onboarding (01, 16, 24, 25, 26, 17)
/// sebelum disimpan. Hanya di memori: data anak baru disimpan sekali di
/// layar 27, setelah semua langkah selesai.
class SetupDraft {
  const SetupDraft({
    this.accountType,
    this.name = '',
    this.age,
    this.colorIndex = 0,
    this.interests = const [],
    this.learningStyles = const [],
    this.focusSkills = const [],
    this.dailyGoal = 15,
    this.savedChildId,
    this.childrenAdded = 0,
  });

  final AccountType? accountType;
  final String name;
  final int? age;
  final int colorIndex;
  final List<String> interests;
  final List<String> learningStyles;
  final List<String> focusSkills;
  final int dailyGoal;

  /// Id anak yang sudah tersimpan (atau tersimpan sebagian) untuk draft ini;
  /// mencegah anak dobel saat simpan diulang (QA §5).
  final String? savedChildId;

  /// Anak yang sudah dibuat di sesi onboarding ini.
  final int childrenAdded;

  bool get childBasicsValid => name.trim().isNotEmpty && age != null;

  SetupDraft copyWith({
    AccountType? accountType,
    String? name,
    int? age,
    int? colorIndex,
    List<String>? interests,
    List<String>? learningStyles,
    List<String>? focusSkills,
    int? dailyGoal,
    String? Function()? savedChildId,
    int? childrenAdded,
  }) =>
      SetupDraft(
        accountType: accountType ?? this.accountType,
        name: name ?? this.name,
        age: age ?? this.age,
        colorIndex: colorIndex ?? this.colorIndex,
        interests: interests ?? this.interests,
        learningStyles: learningStyles ?? this.learningStyles,
        focusSkills: focusSkills ?? this.focusSkills,
        dailyGoal: dailyGoal ?? this.dailyGoal,
        savedChildId: savedChildId != null ? savedChildId() : this.savedChildId,
        childrenAdded: childrenAdded ?? this.childrenAdded,
      );

  NewChild toNewChild() => NewChild(
        name: name.trim(),
        age: age ?? 5,
        colorIndex: colorIndex,
        interests: interests,
        learningStyles: learningStyles,
        focusSkills: focusSkills,
        dailyGoalMinutes: dailyGoal,
      );
}

class SetupDraftNotifier extends Notifier<SetupDraft> {
  /// Batas pilihan di 24 dan 26 (HANDOFF: maksimal 3).
  static const maxPicks = 3;

  @override
  SetupDraft build() => const SetupDraft();

  void setAccountType(AccountType? type) =>
      state = SetupDraft(accountType: type, dailyGoal: state.dailyGoal);

  void setName(String v) => state = state.copyWith(name: v);
  void setAge(int v) => state = state.copyWith(age: v);
  void setColor(int v) => state = state.copyWith(colorIndex: v);
  void setGoal(int v) => state = state.copyWith(dailyGoal: v);

  /// Pilih/batal pilih dengan batas [limit]. `false` = batas tercapai
  /// (layar menggoyang kartu, M3).
  bool toggle(
    List<String> current,
    String id,
    void Function(List<String>) set, {
    int limit = maxPicks,
  }) {
    if (current.contains(id)) {
      set(current.where((x) => x != id).toList());
      return true;
    }
    if (current.length >= limit) return false;
    set([...current, id]);
    return true;
  }

  bool toggleInterest(String id) => toggle(
        state.interests,
        id,
        (v) => state = state.copyWith(interests: v),
      );

  bool toggleLearning(String id) => toggle(
        state.learningStyles,
        id,
        (v) => state = state.copyWith(learningStyles: v),
      );

  bool toggleSkill(String id) => toggle(
        state.focusSkills,
        id,
        (v) => state = state.copyWith(focusSkills: v),
      );

  void markSaved(String childId) =>
      state = state.copyWith(savedChildId: () => childId);

  /// Mulai anak berikutnya (27 "Tambah anak"); tipe akun dan target tetap.
  void startAnotherChild() => state = SetupDraft(
        accountType: state.accountType,
        dailyGoal: state.dailyGoal,
        childrenAdded: state.childrenAdded + 1,
      );
}

final setupDraftProvider = NotifierProvider<SetupDraftNotifier, SetupDraft>(
  SetupDraftNotifier.new,
);
