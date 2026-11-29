import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/account_deletion_service.dart';
import '../../core/services/child_deletion_service.dart';
import '../../core/services/data_export_service.dart';
import '../../core/services/storage_upload_service.dart';
import '../models/models.dart';
import 'repositories.dart';

/// Perubahan data anak dari Ubah data anak (39).
class ChildUpdate {
  const ChildUpdate({
    required this.name,
    required this.age,
    required this.colorIndex,
    required this.interests,
    this.photo,
  });

  final String name;
  final int age;
  final int colorIndex;
  final List<String> interests;

  /// Foto avatar baru (sudah dikompres), atau `null`.
  final Uint8List? photo;
}

/// Aksi akun dan anak di Profil, Pengaturan, Privasi (Fase 6). Implementasi
/// Supabase memanggil layanan lama apa adanya (perilaku tidak berubah).
abstract interface class AccountActions {
  Future<void> signOut();
  Future<void> updateName(String name);
  Future<void> changeEmail(String email);
  Future<void> changePassword(String password);
  Future<void> exportData();
  Future<void> deleteAccount();
  Future<void> updateChild(ChildProfile child, ChildUpdate update);
  Future<void> deleteChild(ChildProfile child);
}

Never _wrap(Object e) {
  if (e is AppException) throw e;
  if (e is SocketException || e is TimeoutException) {
    throw const AppException(AppErrorCode.offline);
  }
  if (e is AuthException) throw AppException(AppErrorCode.auth, e.message);
  throw AppException(AppErrorCode.unknown, e.runtimeType.toString());
}

class SupabaseAccountActions implements AccountActions {
  SupabaseClient get _db => Supabase.instance.client;

  Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } catch (e) {
      _wrap(e);
    }
  }

  @override
  Future<void> signOut() => _guard(() => _db.auth.signOut());

  @override
  Future<void> updateName(String name) => _guard(() async {
        final uid = _db.auth.currentUser?.id;
        if (uid == null) throw const AppException(AppErrorCode.auth);
        await _db.from('parents').update({'full_name': name}).eq('id', uid);
      });

  @override
  Future<void> changeEmail(String email) =>
      _guard(() => _db.auth.updateUser(UserAttributes(email: email)));

  @override
  Future<void> changePassword(String password) =>
      _guard(() => _db.auth.updateUser(UserAttributes(password: password)));

  @override
  Future<void> exportData() => _guard(DataExportService.exportAndShare);

  @override
  Future<void> deleteAccount() => _guard(AccountDeletionService.deleteAccount);

  @override
  Future<void> deleteChild(ChildProfile child) => _guard(
        () => ChildDeletionService.deleteChild(
          childId: child.id,
          avatarUrl: child.avatarUrl,
        ),
      );

  @override
  Future<void> updateChild(ChildProfile child, ChildUpdate u) =>
      _guard(() async {
        final row = <String, Object?>{'name': u.name, 'age': u.age};
        if (u.photo != null) {
          // Sama dengan `_changeAvatar` lama: bucket user_photo, file lama
          // dihapus setelah yang baru tersimpan.
          final dir = await getTemporaryDirectory();
          final file = File('${dir.path}/avatar_${child.id}.jpg');
          await file.writeAsBytes(u.photo!, flush: true);
          row['avatar_url'] =
              await StorageUploadService.uploadProfilePhoto(file);
        }
        await _db.from('children').update(row).eq('id', child.id);
        if (u.photo != null) {
          unawaited(StorageUploadService.deleteProfilePhoto(child.avatarUrl));
        }
        await _db.from('questionnaires').upsert(
          {'child_id': child.id, 'interests': u.interests},
          onConflict: 'child_id',
        );
        await saveChildColor(child.id, u.colorIndex);
      });
}

/// Warna avatar anak. Disimpan di perangkat sampai kolom
/// `children.avatar_color` ada (migrasi 0012).
Future<void> saveChildColor(String childId, int index) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setInt('child_color.$childId', index);
  try {
    await Supabase.instance.client
        .from('children')
        .update({'avatar_color': index}).eq('id', childId);
  } catch (_) {
    // Kolom belum ada (sebelum 0012): warna tetap tersimpan di perangkat.
  }
}

/// Fake untuk tes: mencatat panggilan.
class FakeAccountActions implements AccountActions {
  final calls = <String>[];
  final updates = <String, ChildUpdate>{};

  @override
  Future<void> signOut() async => calls.add('signOut');
  @override
  Future<void> updateName(String name) async => calls.add('name:$name');
  @override
  Future<void> changeEmail(String email) async => calls.add('email:$email');
  @override
  Future<void> changePassword(String password) async => calls.add('password');
  @override
  Future<void> exportData() async => calls.add('export');
  @override
  Future<void> deleteAccount() async => calls.add('deleteAccount');
  @override
  Future<void> deleteChild(ChildProfile child) async =>
      calls.add('deleteChild:${child.id}');
  @override
  Future<void> updateChild(ChildProfile child, ChildUpdate update) async {
    calls.add('updateChild:${child.id}');
    updates[child.id] = update;
  }
}
