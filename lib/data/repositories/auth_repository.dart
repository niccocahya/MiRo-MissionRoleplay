import 'dart:async';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/services/crash_reporting.dart';
import '../models/models.dart';

/// Ke mana pengguna diarahkan setelah splash, daftar, atau masuk
/// (ARCHITECTURE §3.1).
enum AuthDestination {
  /// Belum pernah memilih bahasa dan belum masuk (23).
  language,

  /// Belum masuk (01).
  welcome,

  /// Sudah masuk, belum punya anak (16) atau kelas (29).
  setupChild,
  setupClass,

  /// Beranda.
  home,
}

/// Alasan gagal yang dipahami UI (pesan ramah di kamus `auth.err*`).
enum AuthFailure {
  emailTaken,
  invalidCredentials,
  passwordTooShort,
  invalidEmail,
  profileSetupFailed,
  network,
  generic,
}

class AuthFailureException implements Exception {
  const AuthFailureException(this.failure);
  final AuthFailure failure;

  @override
  String toString() => 'AuthFailureException(${failure.name})';
}

abstract interface class AuthRepository {
  /// Pulihkan sesi yang tersimpan dan tentukan layar pertama (splash 14).
  Future<AuthDestination> restore();

  Future<AuthDestination> signUp({
    required String name,
    required String email,
    required String password,
    required String languageCode,
    required AccountType type,
  });

  Future<AuthDestination> signIn({
    required String email,
    required String password,
    required String languageCode,
  });

  /// Kirim link reset. Tidak pernah memberi tahu apakah email terdaftar
  /// (SECURITY §2): hanya gagal untuk masalah jaringan.
  Future<void> sendPasswordReset(String email);
}

/// Kunci yang dipakai `languageProvider` (sudah ada sejak app lama).
const kLanguagePrefKey = 'lang';

/// Pindahan logika auth dari `onboarding_page.dart` (layar lama), dengan
/// perilaku yang sama persis:
/// - retry jaringan 2× (jeda 2 dan 4 detik) hanya untuk
///   `AuthRetryableFetchException`, tidak untuk sandi salah;
/// - baris `parents` dibuat saat daftar; jika gagal, sesi ditutup dan
///   pengguna diminta masuk (self-heal lewat upsert saat masuk);
/// - masuk yang berhasil tetap dianggap berhasil walau langkah susulan
///   (sinkron `parents`, cek anak) gagal: diarahkan ke Beranda.
class SupabaseAuthRepository implements AuthRepository {
  GoTrueClient get _auth => Supabase.instance.client.auth;
  SupabaseClient get _db => Supabase.instance.client;

  Future<T> _withNetworkRetry<T>(Future<T> Function() action) async {
    const delays = [Duration(seconds: 2), Duration(seconds: 4)];
    for (final delay in delays) {
      try {
        return await action();
      } on AuthRetryableFetchException {
        await Future.delayed(delay);
      }
    }
    return action();
  }

  static AuthFailure _classify(Object e) {
    if (e is AuthRetryableFetchException) return AuthFailure.network;
    final raw = (e is AuthException ? e.message : e.toString()).toLowerCase();
    if (raw.contains('already registered') || raw.contains('already exists')) {
      return AuthFailure.emailTaken;
    }
    if (raw.contains('invalid login credentials')) {
      return AuthFailure.invalidCredentials;
    }
    if (raw.contains('password') && raw.contains('characters')) {
      return AuthFailure.passwordTooShort;
    }
    if (raw.contains('email') && raw.contains('valid')) {
      return AuthFailure.invalidEmail;
    }
    return AuthFailure.generic;
  }

  Future<AuthDestination> _destinationFor(User user) async {
    final parent =
        await _db.from('parents').select().eq('id', user.id).maybeSingle();
    final type =
        parent == null ? AccountType.parent : Account.fromJson(parent).type;
    if (type == AccountType.teacher) {
      // Kelas dibangun di Fase 7; sampai itu guru diarahkan ke setup kelas.
      return AuthDestination.setupClass;
    }
    final children = await _db
        .from('children')
        .select('id')
        .eq('parent_id', user.id)
        .limit(1);
    return children.isEmpty ? AuthDestination.setupChild : AuthDestination.home;
  }

  @override
  Future<AuthDestination> restore() async {
    var session = _auth.currentSession;
    if (session == null) {
      final prefs = await SharedPreferences.getInstance();
      return prefs.containsKey(kLanguagePrefKey)
          ? AuthDestination.welcome
          : AuthDestination.language;
    }
    if (session.isExpired) {
      try {
        session = (await _withNetworkRetry(_auth.refreshSession)).session;
      } catch (_) {
        // Refresh token tidak berlaku lagi: minta masuk ulang.
        return AuthDestination.welcome;
      }
      if (session == null) return AuthDestination.welcome;
    }
    try {
      return await _destinationFor(session.user);
    } catch (e, st) {
      // Sesi valid; hanya cek susulan yang gagal. Jangan lempar orang yang
      // sudah masuk ke form login (perilaku app lama).
      unawaited(CrashReporting.report(e, st));
      return AuthDestination.home;
    }
  }

  @override
  Future<AuthDestination> signUp({
    required String name,
    required String email,
    required String password,
    required String languageCode,
    required AccountType type,
  }) async {
    final AuthResponse res;
    try {
      res = await _withNetworkRetry(
        () => _auth.signUp(email: email.trim(), password: password.trim()),
      );
    } catch (e) {
      throw AuthFailureException(_classify(e));
    }
    final user = res.user;
    if (user == null) throw const AuthFailureException(AuthFailure.generic);

    try {
      await _db.from('parents').insert({
        'id': user.id,
        'email': email.trim(),
        'full_name': name.trim(),
        'language_code': languageCode,
      });
    } catch (e, st) {
      unawaited(CrashReporting.report(e, st));
      await _auth.signOut();
      throw const AuthFailureException(AuthFailure.profileSetupFailed);
    }
    // Tipe akun disimpan oleh layar lewat AccountRepository.setAccountType
    // (punya cadangan lokal jika kolom v2 belum ada sebelum migrasi 0001).
    return type == AccountType.teacher
        ? AuthDestination.setupClass
        : AuthDestination.setupChild;
  }

  @override
  Future<AuthDestination> signIn({
    required String email,
    required String password,
    required String languageCode,
  }) async {
    final AuthResponse res;
    try {
      res = await _withNetworkRetry(
        () => _auth.signInWithPassword(
          email: email.trim(),
          password: password.trim(),
        ),
      );
    } catch (e) {
      throw AuthFailureException(_classify(e));
    }
    final user = res.user;
    if (user == null) throw const AuthFailureException(AuthFailure.generic);

    try {
      await _db.from('parents').upsert({
        'id': user.id,
        'email': user.email ?? email.trim(),
        'language_code': languageCode,
      });
      return await _destinationFor(user);
    } catch (e, st) {
      unawaited(CrashReporting.report(e, st));
      return AuthDestination.home;
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _withNetworkRetry(() => _auth.resetPasswordForEmail(email.trim()));
    } on AuthRetryableFetchException {
      throw const AuthFailureException(AuthFailure.network);
    } on AuthException {
      // Email tidak terdaftar, dll.: tetap tampil "Link sudah dikirim"
      // (SECURITY §2: jangan bedakan email terdaftar atau tidak).
    }
  }
}

/// Auth palsu untuk tes dan golden.
class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({
    this.destination = AuthDestination.welcome,
    this.failure,
  });

  AuthDestination destination;
  AuthFailure? failure;
  final List<String> calls = [];

  @override
  Future<AuthDestination> restore() async => destination;

  @override
  Future<AuthDestination> signUp({
    required String name,
    required String email,
    required String password,
    required String languageCode,
    required AccountType type,
  }) async {
    calls.add('signUp:${type.name}');
    if (failure != null) throw AuthFailureException(failure!);
    return type == AccountType.teacher
        ? AuthDestination.setupClass
        : AuthDestination.setupChild;
  }

  @override
  Future<AuthDestination> signIn({
    required String email,
    required String password,
    required String languageCode,
  }) async {
    calls.add('signIn');
    if (failure != null) throw AuthFailureException(failure!);
    return destination;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    calls.add('reset');
    if (failure == AuthFailure.network) {
      throw const AuthFailureException(AuthFailure.network);
    }
  }
}
