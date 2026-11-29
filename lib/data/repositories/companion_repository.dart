import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/json_read.dart';
import 'repositories.dart';

/// Anggota akun keluarga (Undang pendamping 41).
class Companion {
  const Companion({
    required this.userId,
    required this.name,
    required this.isOwner,
  });

  final String userId;
  final String name;
  final bool isOwner;
}

class CompanionState {
  const CompanionState({this.members = const [], this.serverReady = true});

  final List<Companion> members;

  /// `false` sebelum migrasi 0003/0006/0013 diterapkan.
  final bool serverReady;
}

abstract interface class CompanionRepository {
  Future<CompanionState> members();

  /// Kode 6 karakter, berlaku 48 jam.
  Future<String> createInvite();
  Future<void> remove(String userId);
}

bool _missing(Object e) =>
    e is PostgrestException &&
    const {'42703', 'PGRST202', '42883', '42P01', 'PGRST205'}.contains(e.code);

class SupabaseCompanionRepository implements CompanionRepository {
  SupabaseClient get _db => Supabase.instance.client;

  @override
  Future<CompanionState> members() async {
    final uid = _db.auth.currentUser?.id;
    if (uid == null) throw const AppException(AppErrorCode.auth);
    try {
      final rows = await _db.rpc(
        'account_members_view',
        params: {'p_account': uid},
      ) as List;
      return CompanionState(
        members: [
          for (final r in rows.cast<Map<String, dynamic>>())
            Companion(
              userId: readString(r['user_id']),
              name: readString(r['full_name']),
              isOwner: readString(r['role']) == 'owner',
            ),
        ],
      );
    } catch (e) {
      if (_missing(e)) return const CompanionState(serverReady: false);
      throw const AppException(AppErrorCode.offline);
    }
  }

  @override
  Future<String> createInvite() async {
    try {
      return readString(await _db.rpc('create_invite'));
    } on PostgrestException catch (e) {
      throw AppException(
        e.code == 'P0001' ? AppErrorCode.quota : AppErrorCode.unknown,
        e.message,
      );
    } catch (_) {
      throw const AppException(AppErrorCode.offline);
    }
  }

  @override
  Future<void> remove(String userId) async {
    final uid = _db.auth.currentUser?.id;
    try {
      await _db
          .from('account_members')
          .delete()
          .eq('account_id', uid ?? '')
          .eq('user_id', userId)
          .eq('role', 'companion');
    } catch (_) {
      throw const AppException(AppErrorCode.offline);
    }
  }
}

class FakeCompanionRepository implements CompanionRepository {
  FakeCompanionRepository({this.serverReady = true});

  final bool serverReady;
  final List<Companion> list = [
    const Companion(userId: 'acc-dinda', name: 'Dinda', isOwner: true),
    const Companion(userId: 'acc-bima', name: 'Bima', isOwner: false),
  ];

  @override
  Future<CompanionState> members() async => CompanionState(
        members: serverReady ? list : const [],
        serverReady: serverReady,
      );

  @override
  Future<String> createInvite() async => 'MRO482';

  @override
  Future<void> remove(String userId) async =>
      list.removeWhere((c) => c.userId == userId);
}
