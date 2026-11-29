import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Import router dan provider bahasa
import 'core/router/app_router.dart';
import 'core/providers/language_provider.dart';
import 'core/providers/text_size_provider.dart';
import 'core/l10n/tr.dart';
import 'core/services/crash_reporting.dart';
import 'core/theme/app_scroll_behavior.dart';
import 'core/theme/miro_theme.dart';
import 'features/settings/billing_controller.dart';

// IMPORT WIDGET PINGUIN GLOBAL
// Mink (PenguinChatButton) DISEMBUNYIKAN SEMENTARA atas permintaan --
// import-nya dikomentari bareng pemasangannya di bawah (lihat blok
// "PINGUIN THE MASTER OVERLAY" di builder MaterialApp.router). Fitur &
// kodenya nggak dihapus sama sekali, tinggal buka comment 2 bagian ini
// lagi buat nyalain balik.
// import 'shared/widgets/penguin_chat_bot.dart';

// Diisi lewat --dart-define-from-file=env.json (lihat env.example.json).
// Jangan taruh key beneran langsung di source lagi ya.
const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const String _supabaseAnonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Nunito dibundel di assets/google_fonts/ (DECISIONS B16): jangan pernah
  // mengunduh font saat runtime, supaya teks tidak berkedip saat pertama
  // dibuka dan tetap jalan tanpa internet.
  GoogleFonts.config.allowRuntimeFetching = false;

  // Status bar OS (jam, ikon notifikasi app lain, baterai) sempat
  // keliatan kayak "ilang" di beberapa layar -- app ini sebelumnya
  // nggak PERNAH ngatur gaya status bar-nya sama sekali, jadi Android
  // milih sendiri warna ikonnya, dan kadang milih warna yang nge-blend
  // sama latar app di baliknya (mis. ikon putih di atas layar app yang
  // kebetulan juga terang), jadi ikonnya keliatan kayak nggak ada
  // padahal cuma nggak keliatan gara-gara kontrasnya salah. Dikunci
  // eksplisit di sini: mode edgeToEdge (status & navigation bar OS
  // SELALU digambar, konten app boleh gambar di baliknya) + ikon status
  // bar GELAP -- app ini sengaja satu mode terang doang (lihat catatan
  // di MyApp di bawah), jadi ikon gelap yang konsisten kontras di
  // hampir semua layar.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );

  // BUKAN assert() -- assert DIBUANG TOTAL di build --release (no-op),
  // jadi kalau APK release ke-build TANPA --dart-define-from-file=env.json,
  // _supabaseUrl/_supabaseAnonKey diam-diam kompilasi jadi STRING KOSONG,
  // assert-nya nggak pernah sempat bunyi (udah dibuang duluan), dan
  // Supabase.initialize() jalan dengan url kosong -- app kebuka normal,
  // tapi SETIAP panggilan ke Supabase (login, daftar, apa pun) gagal
  // total tanpa jejak DI SERVER SAMA SEKALI (nggak ada tempat yang
  // dituju), keliatan persis kayak "nggak bisa reach server" padahal
  // penyebabnya bukan jaringan ATAU server -- APK-nya sendiri yang
  // ke-build salah. Ini KEJADIAN NYATA (baru ketauan setelah bongkar
  // APK & nyari string URL-nya di binary -- nggak ketemu sama sekali).
  // Sekarang ini nyata-nyata BERHENTI app-nya (di build APAPUN, release
  // termasuk) dengan pesan yang jelas, bukan diam-diam lanjut jalan
  // dengan client yang nggak akan pernah bisa connect ke mana pun.
  if (_supabaseUrl.isEmpty || _supabaseAnonKey.isEmpty) {
    throw StateError(
      'SUPABASE_URL / SUPABASE_ANON_KEY belum ke-set (kosong). '
      'Build ulang pakai --dart-define-from-file=env.json (copy dari '
      'env.example.json) -- tanpa ini APK-nya kebuka normal tapi SETIAP '
      'panggilan ke Supabase bakal gagal total, keliatan kayak masalah '
      'jaringan padahal bukan.',
    );
  }

  await Supabase.initialize(url: _supabaseUrl, anonKey: _supabaseAnonKey);

  // Laporan crash (QA §2). DSN kosong atau build debug = tanpa Sentry, app
  // tetap jalan normal.
  await CrashReporting.run(
    () => runApp(const ProviderScope(child: MyApp())),
  );
}

class MyApp extends ConsumerWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Di-watch (bukan cuma dibaca) supaya seluruh tree rebuild pas bahasa
    // diganti — banyak widget anak pilih field *_id / *_en berdasarkan ini.
    final lang = ref.watch(languageProvider);
    final textSize = ref.watch(textSizeProvider);
    // Pembelian yang belum selesai (misalnya offline saat bayar) dikirim ulang
    // toko saat app dibuka; pendengarnya harus hidup sejak awal (Fase 8).
    ref.listen(billingProvider, (_, __) {});

    // App ini SENGAJA satu mode aja (terang) -- dark mode sempat dibangun
    // penuh lalu diminta dicabut total karena nggak cocok sama identitas
    // visual MiRO yang colorful/playful. `theme` doang, nggak ada
    // `darkTheme`/`themeMode` sama sekali, jadi nggak ada jalan buat OS
    // "memaksa" app ini ke gelap.
    return MaterialApp.router(
      title: 'MiRO',
      debugShowCheckedModeBanner: false,
      theme: MiroTheme.light,
      scrollBehavior: const AppScrollBehavior(),
      routerConfig: router,

      // ========================================================
      // 🔥 PINGUIN THE MASTER OVERLAY
      // ========================================================
      builder: (context, child) {
        // Terapkan preferensi ukuran teks (Settings > Tampilan) ke SELURUH
        // app dari satu tempat.
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textSize.scaleFactor),
          ),
          child: MiroLocaleScope(
            lang: lang,
            child: Stack(
              children: [
                // 1. Seluruh layar aplikasi ditaruh di paling dasar
                if (child != null) child,

                // 2. Pinguin (Mink) DISEMBUNYIKAN SEMENTARA atas permintaan.
                // Kode aslinya (Overlay tersarang + PenguinChatButton)
                // dikomentari di bawah, bukan dihapus -- tinggal buka
                // comment blok ini + import-nya di atas buat nyalain balik.
                // Alasan Overlay tersarang itu ada (jangan dihapus infonya
                // pas nyalain lagi): `child` di atas isinya Navigator (yang
                // punya Overlay bawaannya sendiri), tapi PenguinChatButton
                // itu SAUDARA-nya `child` di Stack, bukan turunan Navigator
                // itu -- jadi dia nggak pernah kebagian Overlay dari mana
                // pun secara alami, dan bakal crash "No Overlay widget
                // found" begitu ada widget yang BUTUH Overlay ancestor
                // (Tooltip di tombol tutup chat) direndernya.
                //
                // Overlay(
                //   initialEntries: [
                //     OverlayEntry(builder: (context) => const PenguinChatButton()),
                //   ],
                // ),
              ],
            ),
          ),
        );
      },
    );
  }
}
