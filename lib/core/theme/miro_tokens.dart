// MiRO v2 design tokens untuk Flutter.
// Disalin dari design/miro_tokens.dart (Fase 0).
// Sumber: docs/DESIGN_SYSTEM.md §1 sampai §4 dan §8, docs/DECISIONS.md, docs/standards/ANIMATION.md.
//
// Aturan: widget TIDAK BOLEH menulis Color(0xFF...), angka radius, atau Duration
// sendiri. Semua lewat token di file ini. Pengecualian: warna ilustrasi di
// lib/shared/icons/** (wajah perasaan, peti, kristal, logo Google).

import 'package:flutter/material.dart';

// ============================================================
// Warna
// ============================================================
abstract final class MiroColors {
  // Navy
  static const navy50 = Color(0xFFF5F8FB);
  static const navy100 = Color(0xFFE8EEF5);
  static const navy200 = Color(0xFFD5DEEA);
  static const navy300 = Color(0xFFA3B1C4);
  static const navy400 = Color(0xFF7A8BA3);
  static const navy500 = Color(0xFF5B6F8A);
  static const navy600 = Color(0xFF3D5677);
  static const navy700 = Color(0xFF1E467A);
  static const navy800 = Color(0xFF123462);
  static const navy900 = Color(0xFF0A264F);
  static const navy950 = Color(0xFF04152E);

  // Coral (aksi)
  static const coral100 = Color(0xFFFBEBE8);
  static const coral200 = Color(0xFFF4C6BC);
  static const coral300 = Color(0xFFECA091);
  static const coral500 = Color(0xFFE57B65);
  static const coral600 = Color(0xFFD9654E);
  static const coral700 = Color(0xFFB24A34);
  static const coral800 = Color(0xFF8F3A28);

  // Sky
  static const sky50 = Color(0xFFEBF4FA);
  static const sky100 = Color(0xFFD3E3F2);
  static const sky200 = Color(0xFFC9DFF1);
  static const sky300 = Color(0xFFA5CBEB);
  static const sky400 = Color(0xFF8BBCE6);
  static const sky500 = Color(0xFF6FA6D6);
  static const sky700 = Color(0xFF3D7FB8);

  // Amber (hadiah)
  static const amber50 = Color(0xFFFEF7EE);
  static const amber75 = Color(0xFFFFF4DF);
  static const amber100 = Color(0xFFFFE8B6);
  static const amber200 = Color(0xFFF5D39A);
  static const amber300 = Color(0xFFF5B555);
  static const amber500 = Color(0xFFF1A22F);
  static const amber600 = Color(0xFFC67B0D);
  static const amber700 = Color(0xFFA86A0A);
  static const amber800 = Color(0xFF8A5608);
  static const amber900 = Color(0xFF6B4307);

  // Cream
  static const cream50 = Color(0xFFFFFBF2); // notifikasi belum dibaca
  static const cream100 =
      Color(0xFFFFF8E9); // kertas sertifikat, kartu Misi Puncak
  static const cream200 =
      Color(0xFFFFE8B6); // latar logo, kartu krem (= amber100)
  static const cream300 = Color(0xFFF1C97A); // lip kartu krem

  // Sand
  static const sand100 = Color(0xFFF9F6F1);
  static const sand300 = Color(0xFFE9DFCE);

  // Green (berhasil)
  static const green50 = Color(0xFFE8F2E6);
  static const green100 = Color(0xFFDCFCE7);
  static const green200 = Color(0xFFBFDDBF);
  static const green500 = Color(0xFF22C55E); // hanya ikon centang & isi progres
  static const green600 = Color(0xFF17843F);
  static const green700 = Color(0xFF15803D);
  static const green800 = Color(0xFF0F582A);
  static const green900 = Color(0xFF2B5E3A);

  // Red (bahaya)
  static const red50 = Color(0xFFFDECEA);
  static const red100 = Color(0xFFFDE7E7);
  static const red200 = Color(0xFFF4B4AE);
  static const red500 = Color(0xFFE5484D); // border error
  static const red600 = Color(0xFFC93A3F); // tombol bahaya
  static const red700 = Color(0xFFB42318); // teks error
  static const red800 = Color(0xFF9A2A2F);
  static const red900 = Color(0xFF8F2219);

  // Lain-lain
  static const white = Color(0xFFFFFFFF);
  static const divider = Color(0xFFEEF2F7);
  static const teacherLine = Color(0xFFD9CCF0);
  static const streakMissed = Color(0xFF3B4E6B);
  static const scrim = Color(0x8C04152E); // rgba(4,21,46,.55)

  // Tingkat lencana (emas = amber500 / amber600)
  static const tierBronze = Color(0xFFC8865A);
  static const tierBronzeLip = Color(0xFFA86A3E);
  static const tierBronzeSoft = Color(0xFFE0B08E);
  static const tierBronzeInk = Color(0xFF8E5530);
  static const tierSilver = Color(0xFFAFC0D3);
  static const tierSilverLip = Color(0xFF8A9DB3);

  // ---------- Semantik (yang dipakai widget) ----------
  static const app = navy50;
  static const surface = white;
  static const surfaceMuted = navy100;
  static const selected = cream200;
  static const ink = navy900; // teks utama
  static const ink2 = navy600; // teks pendukung
  static const ink3 = navy500; // caption, placeholder
  static const inkDisabled = navy300;
  static const line = navy200; // border kartu & input
  static const link = coral700;

  static const actionPrimary = coral600;
  static const actionPrimaryLip = coral700;
  static const actionDark = navy900;
  static const actionDarkLip = navy950;
  static const actionReward = amber500;
  static const actionRewardLip = amber600;
  static const actionSuccess = green600;
  static const actionSuccessLip = green800;
  static const actionDanger = red600;
  static const actionDangerLip = red800;

  static const xp = amber500;
  static const streak = sky500;

  /// Latar suasana (onboarding, perayaan).
  static const moodGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [sky300, sky100, sand300],
  );
}

/// Warna per peran. `id` sama dengan `roles_master.id` di Supabase.
enum MiroRole {
  doctor(Color(0xFF5FA873), Color(0xFF3F8253), Color(0xFFE8F2E6)),
  chef(Color(0xFF5C9FD6), Color(0xFF3D7FB8), Color(0xFFEBF4FA)),
  artist(Color(0xFFF08A4B), Color(0xFFC86A30), Color(0xFFFDF1E8)),
  teacher(Color(0xFF9B7FD4), Color(0xFF7A5FB3), Color(0xFFF6F0FA)),
  athlete(Color(0xFFE56B7E), Color(0xFFBF4C5F), Color(0xFFFAF0F0));

  const MiroRole(this.base, this.lip, this.soft);
  final Color base; // tab, node, rail
  final Color lip;
  final Color soft; // latar ilustrasi & kartu aktif

  static MiroRole? fromId(String? id) =>
      MiroRole.values.where((r) => r.name == id).firstOrNull;
}

// ============================================================
// Jarak, radius, lip
// ============================================================
abstract final class MiroSpace {
  static const x1 = 4.0;
  static const x2 = 8.0;
  static const x3 = 12.0;
  static const x4 = 16.0;
  static const x5 = 20.0; // margin samping layar
  static const x6 = 24.0;
  static const x8 = 32.0;
  static const x10 = 40.0;

  static const screen = EdgeInsets.symmetric(horizontal: x5);
  static const footer = EdgeInsets.fromLTRB(x5, x4, x5, x6);
}

abstract final class MiroRadius {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0; // input, tile ikon
  static const lg = 16.0; // tombol
  static const xl = 20.0; // kartu
  static const xxl = 24.0; // kartu besar, foto
  static const sheet = 28.0;
  static const panel = 32.0; // panel latar header (Abadikan 07)
  static const levelBox = 40.0; // kotak level (21)
  static const pill = 999.0;

  /// Kontrol segmen (HANDOFF 15): wadah 14, tab aktif 10.
  static const segmented = 14.0;
  static const segmentedTab = 10.0;
}

/// Tinggi "lip" (bayangan padat di bawah elemen yang bisa ditekan).
abstract final class MiroLip {
  static const button = 4.0;
  static const card = 3.0;
  static const iconButton = 2.0;
  static const hero = 6.0; // kartu streak navy, kartu besar
}

abstract final class MiroSize {
  static const designWidth = 390.0;
  static const designHeight = 844.0;
  static const touch = 44.0; // target sentuh minimal
  static const buttonL = 56.0;
  static const buttonM = 48.0;
  static const buttonS = 40.0;
  static const input = 52.0;
  static const topBar = 64.0;
  static const bottomNav = 80.0;
}

// ============================================================
// Tipografi (Nunito, dibundel sebagai aset; lihat DECISIONS.md)
// ============================================================
abstract final class MiroText {
  /// Nama keluarga font yang didaftarkan di pubspec (assets/google_fonts/).
  /// Dipakai lewat `fontFamily` biasa, bukan `GoogleFonts.nunito()`, supaya
  /// bobot yang tidak dibundel (400/500 di layar lama) jatuh ke bobot
  /// terdekat tanpa mencoba mengunduh dari internet.
  static const family = 'Nunito';

  // Semua gaya `const` agar bisa dipakai di widget const (PERFORMANCE §2).
  static const display = TextStyle(
    fontFamily: family,
    fontSize: 40,
    height: 44 / 40,
    fontWeight: FontWeight.w900,
    color: MiroColors.ink,
  );
  static const h1 = TextStyle(
    fontFamily: family,
    fontSize: 32,
    height: 38 / 32,
    fontWeight: FontWeight.w900,
    color: MiroColors.ink,
  );

  /// Judul halaman form (Refleksi 08, Masuk 15, Lupa sandi 43): 28 px.
  static const pageTitle = TextStyle(
    fontFamily: family,
    fontSize: 28,
    height: 34 / 28,
    fontWeight: FontWeight.w900,
    color: MiroColors.ink,
  );
  static const h2 = TextStyle(
    fontFamily: family,
    fontSize: 24,
    height: 30 / 24,
    fontWeight: FontWeight.w900,
    color: MiroColors.ink,
  );
  static const h3 = TextStyle(
    fontFamily: family,
    fontSize: 20,
    height: 26 / 20,
    fontWeight: FontWeight.w900,
    color: MiroColors.ink,
  );
  static const title = TextStyle(
    fontFamily: family,
    fontSize: 17,
    height: 24 / 17,
    fontWeight: FontWeight.w900,
    color: MiroColors.ink,
  );

  /// Judul baris di kartu daftar (tantangan, pengaturan, notifikasi):
  /// desain 15 px w900.
  static const cardTitle = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 20 / 15,
    fontWeight: FontWeight.w900,
    color: MiroColors.ink,
  );
  static const bodyLg = TextStyle(
    fontFamily: family,
    fontSize: 17,
    height: 26 / 17,
    fontWeight: FontWeight.w600,
    color: MiroColors.ink,
  );
  static const body = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w600,
    color: MiroColors.ink2,
  );
  static const bodyStrong = TextStyle(
    fontFamily: family,
    fontSize: 15,
    height: 22 / 15,
    fontWeight: FontWeight.w800,
    color: MiroColors.ink,
  );
  static const caption = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w700,
    color: MiroColors.ink2,
  );
  // Pengganti eyebrow: huruf kalimat, bukan kapital renggang.
  static const label = TextStyle(
    fontFamily: family,
    fontSize: 13,
    height: 18 / 13,
    fontWeight: FontWeight.w800,
    color: MiroColors.ink3,
  );
  static const small = TextStyle(
    fontFamily: family,
    fontSize: 12,
    height: 16 / 12,
    fontWeight: FontWeight.w800,
    color: MiroColors.ink3,
  );

  /// Label tombol: 15 sampai 17px, 800, UPPERCASE, tracking 0.04em.
  static TextStyle button({double size = 17, Color color = MiroColors.white}) =>
      TextStyle(
        fontFamily: family,
        fontSize: size,
        height: (size + 4) / size,
        fontWeight: FontWeight.w800,
        color: color,
        letterSpacing: size * 0.04,
      );
}

// ============================================================
// Motion (ANIMATION.md)
// ============================================================
abstract final class MiroMotion {
  static const instant = Duration(milliseconds: 80); // tekan
  static const fast = Duration(milliseconds: 150);
  static const base = Duration(milliseconds: 250);
  static const rise = Duration(milliseconds: 420);
  static const pop = Duration(milliseconds: 460);
  static const slow = Duration(milliseconds: 400);

  /// Pindah halaman: geser dari kanan + paralaks (app_page_transition).
  static const page = Duration(milliseconds: 340);
  static const grow = Duration(milliseconds: 900);
  static const celebrate = Duration(milliseconds: 1000);

  /// Detak hitung mundur (kirim ulang link reset, 43).
  static const countdownTick = Duration(seconds: 1);

  /// Lama minimal splash sebelum lanjut otomatis (HANDOFF 14).
  static const splash = Duration(milliseconds: 1800);

  /// Kilau skeleton melintas (DESIGN_SYSTEM §7.17).
  static const skeleton = Duration(milliseconds: 1200);

  /// Lama toast tampil (COMPONENTS §5.1).
  static const toast = Duration(seconds: 4);

  /// Goyang ±6px saat batas pilihan tercapai atau input error (M3, M4).
  static const shake = Duration(milliseconds: 200);

  /// Jeda sebelum bar mulai tumbuh (`grow-x`).
  static const growDelay = Duration(milliseconds: 350);

  /// Loop `floaty` (naik-turun 4px) dan `pulse` (skala 1.14).
  static const floatPeriod = Duration(milliseconds: 2400);
  static const floatDelay = Duration(milliseconds: 600);
  static const pulsePeriod = Duration(milliseconds: 1400);
  static const pulseDelay = Duration(milliseconds: 900);

  /// Ganti tab peran: fade + naik 10 px (HANDOFF 2).
  static const swap = Duration(milliseconds: 280);

  /// Kartu langkah berikutnya masuk dari kanan (HANDOFF 4).
  static const stepIn = Duration(milliseconds: 320);

  /// Perayaan: konfeti sekali, lalu CTA muncul terakhir (HANDOFF 5).
  static const confetti = Duration(milliseconds: 1600);
  static const celebrateCta = Duration(milliseconds: 2000);

  static const stagger = Duration(milliseconds: 60);
  static const staggerTight = Duration(milliseconds: 40);
  static const staggerLoose = Duration(milliseconds: 120);

  static const easeOut = Cubic(0.22, 1, 0.36, 1);
  static const easeIn = Cubic(0.64, 0, 0.78, 0);
  static const easePop = Cubic(0.34, 1.56, 0.64, 1);

  /// Loop dekoratif (floaty, pulse) maksimal 3 putaran.
  static const maxLoops = 3;

  /// True jika sistem atau pengaturan app meminta kurangi animasi.
  /// Pakai bersama provider pengaturan: `reduce = MiroMotion.reduced(context) || settings.reduceMotion`.
  static bool reduced(BuildContext context) =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;
}
