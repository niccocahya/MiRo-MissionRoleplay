# Progres Redesign MiRO v2

Catatan kerja per fase: apa yang selesai, selisih dari desain yang tersisa, keputusan yang diambil sendiri, dan hal yang perlu dicek Nic di HP.

## Status fase

| Fase | Status | Branch | Catatan |
|---|---|---|---|
| Dokumen | Selesai | `docs/v2-design-kit` (PR #1, merged) | Kit v2.1 Flutter, DECISIONS §F/§H, 5 skill, Mink |
| 0. Fondasi | Selesai | `feat/phase-0-foundation` | Lihat di bawah |
| Sentry (SDK) | Selesai, project ditunda | `chore/sentry-setup`, `fix/ci-sentry-kotlin` | SDK terpasang, nonaktif selama `SENTRY_DSN` kosong |
| 1. Widget | Selesai | `feat/phase-1-widgets` | Lihat di bawah |
| 2. Data dan logika | Selesai (DB menunggu staging) | `feat/phase-2-data` | Migrasi ditulis + diuji di PGlite, belum diterapkan |
| 3. Onboarding dan akun | Selesai | `feat/phase-3-onboarding` | 12 layar + placeholder 29 |
| 4. Loop inti misi | Selesai, menunggu cek di HP | `feat/phase-4-core-loop` | 15 layar + navigasi 4 tab |
| 5. Memori, tantangan, lencana | Selesai | `feat/phase-5-memories` | 8 layar + baseline produksi |
| 6. Profil, akun, paket | Selesai | `feat/phase-6-profile` | 11 layar + bantuan/legal |
| 7. Versi Guru | Selesai | `feat/phase-7-teacher` | 7 layar + ML Kit |
| 8. Offline dan pembayaran | Selesai di kode; pembayaran menunggu akun toko + staging | `feat/phase-8-offline-billing` | layar 50 + antrean |
| 9 | Belum | | |

---

## Fase 0: Fondasi

### Selesai

- Paket baru (semua di daftar izin CLAUDE.md): `phosphor_flutter`, `flutter_svg`, `flutter_image_compress`, dev `integration_test`.
- Token: `design/miro_tokens.dart` → `lib/core/theme/miro_tokens.dart`. Satu perubahan: `MiroText` memakai `TextStyle(fontFamily: 'Nunito')`, bukan `GoogleFonts.nunito()` (lihat keputusan K1).
- Font Nunito 600/700/800/900 dibundel di `assets/google_fonts/`, didaftarkan sebagai keluarga font di pubspec. `GoogleFonts.config.allowRuntimeFetching = false` di `main.dart`. Poppins tidak dipakai lagi.
- `lib/core/theme/miro_theme.dart`: ThemeData dari token (Nunito, warna, input, sheet, `NoSplash`). Dipasang di `MaterialApp`.
- `AppColors`, `AppTextStyles`, `AppSpacing`/`AppRadius`, `AppTheme` lama sekarang alias ke token baru dan ditandai `@Deprecated` (dihapus di Fase 9). Layar lama langsung ikut Nunito dan palet v2.
- `assets/mascot/`, `assets/brand/`, `assets/google_fonts/` didaftarkan di pubspec.
- Ikon aplikasi diganti logo baru (`miro-launcher-1024.png`, adaptive foreground, latar `#FFE8B6`), dan `dart run flutter_launcher_icons` sudah dijalankan.
- `kMascotName = 'Mink'` di `lib/core/app_info.dart`.
- Struktur folder ARCHITECTURE §2 (folder kosong diberi `.gitkeep`).
- `analysis_options.yaml`: aturan CODE_QUALITY §1. Folder `design/` dikecualikan (file referensi, bukan kode app).
- **Kamus `context.tr`** (DECISIONS §H5): `lib/core/l10n/tr.dart` + `strings_id.dart` + `strings_en.dart`. Bahasa diturunkan lewat `MiroLocaleScope` (dipasang di `MaterialApp.router.builder` dari `languageProvider`). `{mascot}` otomatis diganti `kMascotName`. Tes memastikan kunci ID dan EN sama persis dan tidak ada pemisah `·`/`—`.
- **`docs/LINT_BASELINE.md`** + `tool/check_lint_baseline.dart`: baseline 252 temuan (semua `info` di file lama yang belum disentuh). Sebelum aturan baru: 0.
- `settingsProvider` (`lib/core/providers/settings_provider.dart`): `reduceMotion` (null = ikut sistem) dan `haptics`, disimpan di `shared_preferences`. Helper `reduceMotionOf(context, ref)`.
- Route debug `/dev/gallery` (hanya `kDebugMode`), isi judul dulu.
- Helper test `test/helpers/golden.dart`:
  - 390×844, DPR 2, Nunito dimuat dari aset (`test/flutter_test_config.dart`), animasi dimatikan.
  - **Overflow = tes gagal** (`OverflowGuard`, RESPONSIVE §10). Sudah diuji dengan tes yang sengaja overflow: gagal dengan pesan "A RenderFlex overflowed by 540 pixels".
  - `goldenMatrix()`: golden 360×640, 390×844, 430×932, dan 390×844 teks 1.3× (RESPONSIVE §10). Dipakai mulai Fase 1.
  - Golden contoh `test/goldens/00-tokens.png` (tipografi + warna token).
- **CI** `.github/workflows/ci.yml` (QA §1): lint baseline, `flutter test`, build APK debug, di push/PR ke `dev-nicco` dan `master`. Runner Windows supaya golden (dibuat di Windows) tidak berbeda render.
- `test/widget_test.dart` (tes counter template Flutter yang tidak pernah relevan dan selalu gagal) dihapus, diganti tes nyata.
- Dokumen: `docs/standards/RESPONSIVE.md` dan `docs/standards/QA.md`, dirujuk dari CLAUDE.md, CODE_QUALITY §7, dan docs/README.md.

### Verifikasi

- `flutter analyze`: 252 temuan = baseline, 0 warning, 0 error. File baru/yang disentuh bersih.
- `flutter test`: 7 tes hijau.

### Selisih dari desain

Belum ada layar baru di fase ini. Layar lama memakai Nunito dan palet v2 lewat alias, tetapi tata letaknya masih lama (wajar, diganti mulai Fase 3).

### Perlu dicek di HP

- [ ] App terbuka dan **semua layar lama** masih bisa dibuka (Home, Misi, Progres, Profil, Notifikasi, onboarding).
- [ ] Teks sudah Nunito di semua layar; tidak ada teks yang hilang/kotak (bobot 400/500 lama jatuh ke 600).
- [ ] Warna aksen tombol sedikit lebih gelap (coral 600) demi kontras; cek tidak ada teks yang jadi sulit dibaca.
- [ ] Ikon aplikasi baru di launcher (logo MiRO di kotak krem). Ikon lama di HP mungkin perlu uninstall dulu agar terganti.
- [ ] Ganti bahasa ID/EN masih jalan.

### Uji manual (QA §7)

Belum dijalankan; dilakukan Nic di HP. Hasil ditulis di sini.

---

## Fase 1: Widget

### Selesai

Semua widget di COMPONENTS §5.1 (primitif), §5.2 (layout), §5.4 (ikon), helper animasi (ANIMATION §2), dan widget maskot. Nilai px, warna, radius, dan lip diambil dari `design/source/*.html` (01, 04, 13, 15, 19, 24, 25, 33, 37, 41, 02).

| Widget | File |
|---|---|
| `MiroPressable` (sistem lip, fokus keyboard, semantik) | `lib/shared/widgets/miro_pressable.dart` |
| `MiroButton` (7 varian, 3 ukuran, loading, nonaktif, ikon) | `miro_button.dart` |
| `MiroIconButton` (surface, onMood, ghost, badge), `MiroTextLink` | `miro_icon_button.dart`, `miro_text_link.dart` |
| `MiroCard` (surface, muted, selected, tinted, cream, navy) | `miro_card.dart` |
| `ChoiceCard` (grid/list, multi, goyang M3), `RadioCard`, `RadioDot` | `choice_card.dart`, `radio_card.dart` |
| `MiroChip`, `MiroPill` | `miro_chip.dart` |
| `MiroTextField` (label + ikon, helper, error + goyang M4, tombol mata 44) | `miro_text_field.dart` |
| `MiroSwitch`, `MiroSegmented`, `MiroStepper` (besar/compact) | `miro_controls.dart` |
| `MiroProgressBar` (`scaleX`, highlight), `SegmentBar` (lesson bar) | `miro_progress.dart` |
| `MiroAvatar` (foto, inisial, pinguin), `AvatarStack` | `miro_avatar.dart` |
| `MiroListGroup`, `MiroListRow` | `miro_list.dart` |
| `showMiroSheet`, `MiroSheet`, `MiroAlertSheet` | `miro_sheet.dart` |
| `MiroBanner`, `showMiroToast`, `MiroEmptyState`, `MiroErrorView`, `MiroSkeleton`, `CodeBoxes` | `miro_feedback.dart` |
| `MiroScaffold`, `MiroStickyFooter`, `MiroPageHeader`, `OnboardingShell`, `MoodBackground`, `ScreenHero`, `MiroMaxWidth`, `screenGutter` | `layout/miro_layout.dart` |
| `MiroTopBar`, `MiroBottomNav`, `CelebrationLayout` | `layout/miro_nav.dart` |
| `MiroRise`, `MiroPopIn`, `MiroFloat`, `MiroPulse`, `MiroGrowX`, `Odometer`, `MiroShake` | `motion/miro_motion.dart` |
| `MascotImage` (`MascotPose`), `SpeechBubble`, `MascotTip` | `mascot/mascot.dart` |
| `StreakCrystal`, `FishIcon`, `ChestIcon`, `CrownIcon`, `TipIcon`, `SnowflakeIcon`, `PotIcon` | `lib/shared/icons/game_icons.dart` |
| `FeelingFace` (5 wajah) | `lib/shared/icons/feeling_face.dart` |

- Galeri `/dev/gallery` (hanya debug): 6 bagian (`lib/features/dev/gallery_*.dart`) dengan semua varian dan state, plus saklar "Kurangi animasi".
- Widget lama ditandai `@Deprecated` dan diarahkan ke pengganti (tidak dihapus): `AppButton`, `AppCard`, `AppChoiceChip`, `AppBottomSheet`, `StepProgressBar`, `ChildAvatar`, `CustomBottomNavBar`, `CustomBackButton`, `AppScreenHeader`.
- Responsif: `screenGutter` (20, atau 16 di < 360), `MiroMaxWidth` (tablet ≥ 600 → konten 480), maskot dibatasi 22% tinggi layar di layar < 700, tombol dan field memakai tinggi minimal (bukan tetap) agar teks 2× membungkus, angka besar di-clamp 1.5×, footer dan nav menambah padding bawah sistem, sheet maks 90%.
- Token baru di `miro_tokens.dart` (semua dari mockup/dokumen, tidak ada angka lepas di widget): `MiroMotion.shake/skeleton/toast/growDelay/floatPeriod/floatDelay/pulsePeriod/pulseDelay`, `MiroRadius.segmented/segmentedTab`. `MiroText` sekarang `const` (bisa dipakai di widget const).
- Kamus: kunci `field.*`, `onboarding.stepOf`, `topbar.*`, `dev.reduceMotion`.
- `docs/ASSET_TODO.md`: daftar pengganti aset sementara.

### Verifikasi

- `flutter analyze`: **251** (turun dari 252; baseline diperbarui), 0 warning, 0 error. Semua file baru bersih.
- `flutter test`: **40 hijau** (9 tes perilaku widget, 18 golden galeri, 13 lainnya).
- Golden galeri per bagian di **390**, **360**, dan **390 teks 1.3×**: tanpa overflow (penjaga overflow sempat menangkap baris avatar galeri di 360 dan sudah diperbaiki).
- Dibandingkan manual dengan desain: tombol (01, 33), kartu pilihan (01, 24), list/switch (37), field error (15), stepper (13), balon bicara dan maskot (01), ikon dan wajah (02, 08, 10, 21) cocok gaya dan ukurannya.

### Bug yang ditemukan dan diperbaiki selama fase ini

1. `MiroPressable`: permukaan menyusut seukuran isi sementara lip selebar penuh (terlihat di golden). Diperbaiki dengan `StackFit.passthrough`.
2. `AnimationController` lazy di `MiroShake`, `_LoadingDots`, `MiroSkeleton` dibuat pertama kali di `dispose()` saat kurangi animasi aktif. Sekarang dibuat di `initState`.
3. Tombol nonaktif tidak diumumkan sebagai tombol ke pembaca layar. Diperbaiki.
4. Tombol mata di `MiroTextField` tergabung ke node field (TalkBack tidak bisa memfokuskannya). Sekarang node sendiri.
5. Gambar WebP kosong di golden (decode asinkron). Helper golden sekarang pra-muat semua gambar.

### Selisih dari desain yang tersisa

- `ChoiceCard` varian list memakai judul 17 dan ikon 48 (sesuai 25-GayaBelajar). Layar 01 (Tipe akun) memakai judul 20 dan ikon 56; parameter ukuran ditambahkan saat layar 01 dibangun di Fase 3.
- `RadioCard` radius 20 (mockup 19: 18; token terdekat).
- Widget domain (COMPONENTS §5.3: `StreakCard`, `MissionCard`, `StepCard`, dst.) dibangun di fase layar yang memakainya (4 sampai 7), sesuai cakupan Prompt Fase 1.

### Perlu dicek di HP

- [ ] Buka `/dev/gallery` (build debug): tekan setiap tombol/kartu, pastikan turun setinggi lip dan kembali.
- [ ] TalkBack: semua tombol, kartu pilihan (terpilih/tidak), switch, dan tombol mata terbaca benar.
- [ ] Saklar "Kurangi animasi" di galeri: animasi masuk, float, pulse, odometer langsung diam.
- [ ] Teks sistem paling besar: galeri tetap terbaca, tidak ada yang terpotong.
- [ ] Buka sheet dan konfirmasi keluar dari galeri: tombol kembali Android menutup sheet.

---

## Fase 2: Data dan logika

### Selesai

- **Logika game murni** `lib/core/game/` (CLAUDE.md aturan 9): `xp.dart` (H2: `xp_reward` sumber kebenaran, bonus foto/refleksi/misi pertama +5, replay 0), `level.dart` (`40 + 20 × (n − 1)`, tanpa batas, dari `children.total_xp`), `streak.dart` (per akun, menit per sesi bukan per anak, pembeku, pemulihan 200 ikan, baris 7 hari), `badges.dart` (tier perunggu/perak/emas, tidak dobel), `quests.dart` (3 tantangan, peti 10 sampai 30 ikan atau pembeku, deterministik per seed), `recommend.dart` (keahlian fokus terlemah, irisan usia "Semua anak", kesukaan), `class_stats.dart` (agregat anonim, tersembunyi < 3 sesi), `mission_run.dart` (`applyMissionRun`: XP dan skill ke setiap peserta, tidak dibagi). `lib/core/utils/miro_date.dart`: hari Asia/Jakarta (UTC+7 tetap).
- **Model tahan data lama** (QA §3) `lib/data/models/`: `json_read.dart` dan `models.dart` (`Account`, `ChildProfile`, `RoleData`, `MissionData`, `MissionLog`). Kolom yang belum ada sebelum migrasi memakai default yang sama dengan migrasi (akun lama = Keluarga legacy, target 15).
- **Repository per domain** (ARCHITECTURE §5) `lib/data/repositories/`: antarmuka `AccountRepository`, `ChildRepository`, `MissionRepository` + `AppException`; implementasi Supabase dan Fake (data mockup: Bunda Dinda, Rafi/Nara/Dimas, streak 12, 340 ikan, 25 misi contoh dari HANDOFF 02). `previewMissionRun` (layar 05, tanpa menulis) dan `completeMissionRun` (setelah refleksi, idempoten `runId`). Hitungan bersama di `run_math.dart` agar Supabase, Fake, dan RPC sama.
  - Sebelum migrasi: kolom akun baru disimpan di perangkat, dan `completeMissionRun` memakai jalur tulis lama (sama dengan `mission_journal_screen.dart`) + bonus di `earned_xp` (H2). Setelah RPC terpasang, otomatis memakai RPC (H10).
  - `supabase_repository.dart` lama **tidak diubah** (layar lama tetap jalan). Repository memori, lencana, notifikasi, kelas, dan undangan dibuat di fase layar yang memakainya.
- **Provider** `lib/core/providers/data_providers.dart`: provider repository (bisa ditimpa Fake), `accountProvider`, `childrenProvider`, `activeProfileProvider` (anak aktif atau "Semua anak", tersimpan di perangkat, kembali ke anak pertama jika anak tersimpan dihapus), `activeChildrenProvider`.
- **Emoji diganti ikon** (CLAUDE.md aturan 2): `SkillDef.emoji` → `SkillDef.icon` (Phosphor duotone) + `skillIcon()`. `skillEmoji`, `kFeelingEmojis`, `feelingEmoji` ditandai `@Deprecated` (masih dipakai 3 layar lama yang diganti di Fase 4) + `feelingLevelFromIndex()` untuk `FeelingFace`.
- **Migrasi SQL** `supabase/migrations/0001..0010` + `README.md`: kolom akun, kolom misi, anggota akun + `is_member`, sesi misi, memori + bucket privat, undangan pendamping, kelas, tantangan/peti/streak/persetujuan + RPC ikan, RLS aditif tabel lama, RPC `complete_mission_run`. Masing-masing dengan rollback. **Belum diterapkan ke mana pun.**
- **Uji migrasi lokal** `supabase/tests/run_tests.cjs` di PGlite (Postgres 16) di atas stub skema lama: **30 cek lulus**, ditambahkan ke CI.

### Verifikasi

- `flutter test`: **117 hijau**. Cakupan `lib/core/game` **97,6%** (target 90%).
- `flutter analyze`: **249** (turun dari 251), 0 warning, 0 error.
- Uji migrasi: 30/30.

### Bug yang ditemukan tes dan diperbaiki

- RPC mengabaikan poin skill yang di data lama tersimpan sebagai teks JSON (`"motorik": "3"`), sehingga tidak identik dengan Dart. Sekarang dibaca seperti `readIntMap`.
- `freeze` adalah kata kunci Postgres; kolom peti diganti `gave_freeze`.

### Menunggu database (butuh Nic)

- Skema produksi `kbfitbaxifwzhonmcsnx` belum terbaca: project itu tidak ada di akun Supabase yang tersambung ke connector claude.ai sesi ini, dan MCP `supabase` dari `.mcp.json` perlu diotorisasi lewat `/mcp`. Begitu bisa dibaca, `0000_baseline.sql` ditarik dan migrasi dicocokkan (langkah lengkap di `supabase/migrations/README.md`).
- Staging `miro-staging` untuk menerapkan dan menguji migrasi.

### Perlu dicek di HP

Fase ini tidak mengubah tampilan. Cek bahwa app tetap jalan seperti sebelumnya (misi lama bisa diselesaikan, XP dan lencana tersimpan), karena layar lama masih memakai jalur lamanya sendiri.

---

## Fase 3: Onboarding dan akun

### Selesai

| Layar | File | Catatan |
|---|---|---|
| 14 Splash | `lib/features/onboarding/splash_page.dart` | Lanjut otomatis setelah minimal 1,8 s dan sesi dipulihkan. Akun lama langsung ke Beranda (H11) |
| 23 Bahasa | `language_page.dart` | Kotak kode "ID"/"EN"; bahasa langsung diterapkan |
| 01 Tipe akun | `account_type_page.dart` | Kartu besar dengan contoh konkret (B7), ketuk lagi = batal |
| 15 Daftar/Masuk | `auth_page.dart`, `auth_form.dart` | Validasi saat kirim, error inline + goyang, banner error ramah, akun terakhir (B14), tombol memuat (QA §5) |
| 43 Lupa sandi | `forgot_password_page.dart` | Pesan sama untuk semua email, kirim ulang setelah 60 s |
| 16 Setup anak | `lib/features/setup/child_basic_page.dart` | Avatar 6 warna, nama, grid usia 5 kolom (C9) |
| 24 / 25 / 26 | `child_preferences_pages.dart`, `multi_pick_page.dart` | Maksimal 3 dengan goyang + getar (M3); 25 boleh lebih dari satu (C5); 26 lima skill (F2) |
| 27 Tambah anak | `more_children_page.dart` | Menyimpan anak sekali (id di draft, tidak dobel saat coba lagi); "Tambah anak" mengikuti batas paket (Gratis 1, Keluarga 5) |
| 17 Target harian | `goal_and_notifications_pages.dart` | Disimpan ke akun |
| 28 Izin notifikasi | sama | Pilihan + jam disimpan di perangkat (lihat "Belum") |
| 29 Setup kelas | sama | Pengganti sementara sampai Fase 7 |

- **Auth**: `lib/data/repositories/auth_repository.dart`. Logika dipindah dari `onboarding_page.dart` **tanpa mengubah perilaku**: retry jaringan 2× (2 s, 4 s) hanya untuk kegagalan jaringan, `parents` dibuat saat daftar (jika gagal: keluar + minta masuk, self-heal lewat upsert), masuk yang berhasil tetap ke Beranda walau langkah susulan gagal.
- **Setup anak** disimpan lewat `ChildRepository.createChild`, yang memakai `SupabaseRepository.submitOnboardingData` lama (tabel dan isi sama, B15). Kunci skill disimpan ke `parent_goals`, target ke `time_preference` dan `parents.daily_goal_minutes`.
- **Router**: rute v2 di `lib/core/router/routes.dart` + `app_router.dart`, mulai di `/` (Splash). `/onboarding` (dipakai saat keluar akun di layar lama) → Splash. `/identify` → setup v2, **kecuali** `/identify?mode=add` (tambah anak dari Profil lama) yang tetap memakai layar lama sampai Fase 6. Setelah onboarding ke `/home` lama sampai Fase 4.
- Widget: `ChoiceCard(large: true)` untuk kartu 01/23, `MascotSays`, `SegmentBar`/`OnboardingShell` menerima sub-langkah. Token baru `MiroMotion.splash`, `MiroMotion.countdownTick`.
- Kamus: semua teks onboarding ID/EN.

### Verifikasi

- `flutter test`: **172 hijau**.
  - Golden 13 layar × 4 varian (360×640, 390×844, 430×932, 390×844 teks 1.3×) = 52, **nol overflow**.
  - Tes alur 1 (`test/features/onboarding/onboarding_flow_test.dart`) dengan router sungguhan dan repository Fake: 14 → 23 → 01 → 15 → 16 → 24 → 25 → 26 → 27 → 17 → 28 → Beranda, termasuk error inline, batas 3 pilihan, anak tersimpan sekali, dan target tersimpan. Plus akun lama langsung ke Beranda, dan gagal masuk menampilkan pesan ramah tanpa menghapus isi form.
- `flutter analyze`: 249 (= baseline), 0 warning.
- Dibandingkan dengan desain (390×844): 01, 15, 16, 25, 27 cocok tata letak, warna, dan copy.

### Bug yang ditemukan dan diperbaiki

- `MiroTextField` memakai `Future.delayed` yang tidak bisa dibatalkan untuk menggulir field ke tengah; sekarang `Timer` yang dibatalkan di `dispose`.

### Selisih dari desain yang tersisa

- 16: tombol unggah foto avatar (lingkaran kamera) belum ada; avatar pinguin bayi masih pengganti (ASSET_TODO).
- 27: tombol "Tambah anak" bergaris utuh (desain putus-putus).
- 25: kartu "Belum yakin" berlatar biru muda (desain putih).
- 15: tombol "Lanjutkan dengan Google" disembunyikan (K20).
- 28: dialog izin OS belum muncul (K21).

### Perlu dicek di HP

- [ ] **Akun lama** (punya riwayat): buka app → Splash → langsung Beranda, tidak disuruh onboarding ulang.
- [ ] **Akun baru**: alur lengkap 23 → 01 → 15 → 16 → 24 → 25 → 26 → 27 → 17 → 28 → Beranda; anak muncul di Beranda lama.
- [ ] Daftar dengan email yang sudah terdaftar → pesan "Email ini sudah terdaftar".
- [ ] Masuk dengan sandi salah → pesan ramah; isi email tetap.
- [ ] Lupa kata sandi → email reset benar-benar terkirim; tombol kirim ulang aktif setelah 60 detik.
- [ ] Keluar akun dari Profil lama → kembali ke Splash, lalu layar Tipe akun.
- [ ] Profil lama → tambah anak (`/identify?mode=add`) masih jalan seperti sebelumnya.
- [ ] Mode pesawat saat daftar → pesan koneksi, bukan crash.
- [ ] Bahasa EN: semua teks onboarding berbahasa Inggris.
- [ ] Teks sistem paling besar: semua layar onboarding bisa di-scroll, tombol tetap terlihat.

---

## Fase 4: Loop inti misi

### Selesai

| Layar | File | Catatan |
|---|---|---|
| Navigasi 4 tab (B2) | `lib/features/shell/app_shell.dart` | Petualangan, Tantangan, Memori, Profil. Tantangan dan Memori berisi pengganti sementara sampai Fase 5 (Memori membuka buku memori lama) |
| 02 Beranda / 48 Pengguna baru | `lib/features/adventure/adventure_page.dart`, `widgets/role_section.dart`, `widgets/role_timeline.dart` | Kartu streak + target, tab peran (kesukaan anak didahulukan), timeline: selesai, sempurna, aktif, terkunci, Misi Puncak, kartu sertifikat jika semua selesai. Tarik untuk memuat ulang. Profil "Semua anak" mengikuti anak yang paling tertinggal |
| Cari misi (B9) | `lib/features/adventure/search_page.dart` | Judul, filter peran, filter favorit |
| 11 Kalender streak | `lib/shared/sheets/streak_calendar_sheet.dart` | Bulan bisa digeser mundur; rekor dari `longestStreak` |
| 19 Ganti anak | `lib/shared/sheets/child_switcher_sheet.dart` | Juga menyetel anak terpilih lama agar Profil lama ikut |
| 18 Detail misi / 47 Misi Puncak | `lib/shared/sheets/mission_detail_sheet.dart`, `lib/features/adventure/mission_actions.dart` | Ikon hati = favorit lama (B10); Puncak: syarat, hadiah, tombol bergembok |
| 03 Pilih peserta | `lib/features/mission/participants_page.dart` | Hanya jika ≥ 2 anak; default = anak aktif |
| 04 Mainkan | `lib/features/mission/play_page.dart`, `widgets/step_card.dart`, `widgets/prepare_band.dart` | Satu langkah per kartu, "Siapkan dulu" bisa dicentang, Tips terbuka di langkah 1, tombol suara TTS (B8) dengan kecepatan lama, fokus pindah ke judul langkah |
| 33 Konfirmasi keluar | `lib/shared/sheets/confirm_exit_sheet.dart` | Tombol X dan tombol kembali Android |
| 07 Abadikan | `lib/features/mission/capture_page.dart`, `lib/core/services/image_service.dart` | Maks 3 foto; kamera/galeri; dikompres (1600 px, kualitas 80) dan EXIF dibuang di perangkat; > 15 MB ditolak |
| 05 Perayaan | `lib/features/mission/done_page.dart`, `widgets/done_sections.dart` | Satu konfeti, ketuk = lompat ke akhir, CTA muncul terakhir, hormati Kurangi animasi |
| 08 Refleksi | `lib/features/mission/reflect_page.dart` | Perasaan pendamping + per anak ("Sama untuk semua"), catatan 280 karakter |
| 21 Level naik | `lib/features/celebrate/level_up_page.dart` | Satu layar per anak yang naik level |
| 31 Lencana baru | `lib/features/celebrate/new_badge_page.dart`, `lib/shared/icons/badge_hex.dart` | Berurutan jika lebih dari satu |
| 45 Streak terhenti | `lib/features/celebrate/streak_restart_page.dart` | Sekali per kejadian (disimpan di perangkat), hanya jika pembeku 0 |

- **Sesi misi** (`lib/features/mission/mission_run_controller.dart`): run id UUID dari klien; draf (misi, peserta, langkah) disimpan di perangkat sehingga app yang ditutup di tengah misi menawarkan "Lanjutkan misi?" di Beranda. Urutan C2: 07 → 05 (pratinjau, belum menulis apa pun) → 08 → simpan sekali (`completeMissionRun`, lalu foto dan refleksi) → 21 → 31 → 02. "Lewati" di 08 dan "Lihat perkembangan anak" di 05 juga menyimpan. Gagal simpan: pesan ramah + "Coba lagi", tidak ada data dobel.
- **XP dan poin skill** ke setiap anak peserta penuh, tidak dibagi; `mission_logs` tetap satu baris per anak (H2).
- **Data lama**: langkah misi lama berbentuk objek `{instructions, step_tips, image_url}`; `MissionStep` membacanya (sebelumnya model v2 menganggapnya teks). Rentang usia dibaca dari `age_min`/`age_max` bila ada.
- **Logika murni baru** (`lib/core/game/`): `mission_path.dart` (status kartu, syarat Puncak), `badgesForRun`/`badgeCounts`, `longestStreak`, `dayStatus`, `roleForInterest`.
- **Widget baru** (galeri bagian "Loop misi"): `StreakCard`, `NewUserStreakCard`, `CrystalWeek`, `RoleTabs`, `MissionTimeline`/`TimelineRow`/`TimelineBadge`/`MissionListCard`/`MissionActiveCard`, `StatTile`, `BadgeHex`, `DashedLine`/`DashedBorder`, `KidAvatar`; `MiroSheet` mendapat `hero` dan `topGap`, `MiroPill` nada `gold`.
- **Dihapus** (commit terpisah setelah tes hijau): `home_page`, `missions_page`, `mission_path_screen`, `mission_search_screen`. **Dipertahankan sementara**: intro/main/menang/jurnal/refleksi lama dan kalender streak lama, karena Progres lama (`/progress`, masih memuat PDF laporan B11) membuka jurnal misi lama dan "ulangi misi" dari sana. Diganti di Fase 6 (Perkembangan anak 20).

### Verifikasi

- `flutter test`: **247 hijau**.
  - Golden 16 layar/sheet × 4 varian (360×640, 390×844, 430×932, 390×844 teks 1.3×) = 64, **nol overflow** (satu overflow di Refleksi 360 px ditemukan dan diperbaiki).
  - Alur 2 (`test/features/mission/mission_flow_test.dart`) dengan router aplikasi sungguhan: 02 → 18 → 03 (Rafi + Nara) → 04 (TTS, bahan dicentang, 3 langkah) → 07 (1 foto) → 05 (belum tersimpan, +30 XP) → 08 → tersimpan sekali, foto dan refleksi tersimpan → 21 (Nara naik level) → 31 (Rafi "Koki Rajin") → 02.
  - Alur 3: 04 → 33 (lanjut main, lalu berhenti) → 02, tidak ada yang tersimpan, draf terhapus.
- `flutter analyze`: **221** (turun dari 249 karena file lama dihapus; baseline diperbarui), 0 warning.
- Dibandingkan dengan desain (390×844): 02, 18, 47, 04, 05 cocok tata letak, warna, dan copy.

### Bug yang ditemukan dan diperbaiki

- Model v2 membaca `steps_id` lama sebagai daftar teks; data asli berupa objek, jadi langkah akan tampil sebagai `{instructions: ...}`. Sekarang `MissionStep`.
- Riverpod 3.3.1 melempar assertion internal saat provider Beranda di-invalidate ketika Beranda tertutup layar lain (listener dijeda). Alur misi kini dibuka dengan `go` sehingga Beranda tidak ditahan di bawahnya.
- `child_avatar.dart` lama sempat tertimpa saat menulis widget baru; dipulihkan dari git dan widget baru diberi nama `KidAvatar`.

### Selisih dari desain yang tersisa

- 04: pita "Siapkan dulu" berupa kartu di dalam margin (desain: pita selebar layar di belakang top bar). Animasi "SUDAH!" disederhanakan: getar + progres + kartu baru masuk dari kanan (tanpa morph centang dan Mink acungan jempol).
- 05: chip poin keahlian lebih kecil dari desain.
- 21: kartu hadiah level (syal avatar) dan "Nanti saja" tidak ada (belum ada item avatar di data).
- 45: opsi "Pulihkan dengan 200 ikan" belum tampil (K28).
- 02: ikon cari di top bar (B9) tidak ada di gambar 02; urutan tab mengikuti kesukaan anak (HANDOFF 24), jadi bisa berbeda dari gambar.
- 08: wajah yang tidak dipilih memudar tanpa efek abu-abu.
- Langkah misi lama tidak punya judul, jadi judul kartu "Langkah 1", "Langkah 2" (desain: "Hancurkan!").

### Perlu dicek di HP

Jalankan: `flutter run --dart-define-from-file=env.json`

- [ ] Akun lama: Beranda baru tampil dengan streak, Ikan, dan misi yang sudah selesai sesuai riwayat.
- [ ] Ganti tab peran: tidak patah-patah (DevTools > Performance, tidak ada frame merah).
- [ ] Misi 1 anak: MULAI MISI langsung ke Mainkan; 2+ anak: ke Pilih peserta.
- [ ] Tombol suara di kartu langkah membacakan langkah dalam bahasa yang dipilih, kecepatan sesuai Pengaturan lama.
- [ ] Abadikan: kamera dan galeri bekerja; foto tersimpan; buka file di Supabase Storage dan pastikan tidak ada data lokasi.
- [ ] Perayaan: satu konfeti, ketuk melompat ke akhir, tidak patah-patah. Dengan "Kurangi animasi" aktif: tanpa konfeti dan tanpa animasi.
- [ ] Setelah Refleksi: XP anak dan streak di Beranda bertambah; `mission_logs` berisi satu baris per anak; tidak dobel jika SIMPAN ditekan dua kali atau koneksi putus lalu "Coba lagi".
- [ ] Tutup paksa app di langkah 2, buka lagi: muncul "Lanjutkan misi ...?".
- [ ] Tombol kembali Android di Mainkan memunculkan konfirmasi keluar.
- [ ] Profil → Progres lama → jurnal misi lama dan PDF laporan masih bisa dibuka.
- [ ] Teks sistem paling besar: Beranda, Mainkan, Perayaan, Refleksi tidak terpotong.

---

## Fase 5: Memori, tantangan, lencana

### Selesai

| Layar | File | Catatan |
|---|---|---|
| 09 Memori / 49 kosong | `lib/features/memories/memories_page.dart`, `widgets/moment_card.dart` | Filter per anak, kartu Kolase bulan ini, masonry 2 kolom per bulan. **Foto jurnal lama ikut tampil** (B6): log beberapa anak dari sesi yang sama digabung jadi satu momen |
| 34 Detail momen | `moment_detail_page.dart` | Geser foto + indikator, kutipan refleksi, chip XP/skill/durasi; tanpa rekaman suara (C4) |
| 35 Kolase bulanan | `collage_page.dart`, `widgets/collage_canvas.dart` | Ceria/Grid/Album, slot kosong jika < 3 momen, SIMPAN (`gal`) dan KIRIM (`share_plus`) dari `RepaintBoundary` (`lib/core/services/image_export.dart`) |
| 10 Tantangan | `lib/features/challenges/` | 3 tantangan hari ini dari data misi (logika `countQuests`), peti harian lewat RPC `open_daily_chest` (0011), tantangan mingguan 3 peran, toko Pembeku (RPC `buy_streak_freeze`). Sebelum migrasi: peti/toko menampilkan "aktif setelah pembaruan server" |
| 22 Koleksi lencana | `lib/features/badges/badges_page.dart` | 7 lencana bertingkat (5 peran, Penjaga Momen, Selalu Hadir), kartu sertifikat berikutnya, daftar sertifikat |
| 32 Sertifikat | `certificate_page.dart` | Kertas krem, UNDUH PNG 1080×1350 dan BAGIKAN. Diraih jika semua misi peran selesai **atau** semua lencana prasyarat lama (`certifications_master`), supaya sertifikat pengguna lama tidak hilang |
| 20 Perkembangan anak | `lib/features/growth/` | Level + XP, Minggu/Bulan, radar 5 keahlian (`SkillRadar`, fl_chart), insight, daftar keahlian dengan kenaikan, **laporan PDF lama** (B11) lewat `growth_report.dart` |

- Tab Tantangan dan Memori kini layar v2; pengganti sementara Fase 4 dihapus. "Lihat perkembangan anak" (05) membuka 20; "Lihat koleksi lencana" (31) membuka 22.
- Logika murni baru: `countQuests` + `rolesThisWeek` (`quests.dart`), `skillGrowth` (`skill_growth.dart`).
- Widget baru: `MomentImage`, `FallbackNetworkImage`, `SkillRadar`; `MiroCard` varian `coral` dan `reward`.
- Migrasi baru `0011_v2_open_daily_chest.sql` + baseline `0000` (lihat bagian Database).
- **Perbaikan untuk data produksi** (ditemukan setelah MCP tersambung): urutan misi, misi nonaktif, tips, gambar langkah (lihat tabel temuan).

### Verifikasi

- `flutter test`: **285 hijau**. Golden 8 layar × 4 varian = 32, nol overflow. Tes logika baru (tantangan, perkembangan, data produksi nyata).
- `flutter analyze`: 221 (= baseline), 0 warning.
- Uji SQL PGlite di atas **baseline produksi**: 33 cek lulus (termasuk peti harian).
- Dibandingkan dengan desain (390×844): 09, 20 cocok tata letak dan copy.

### Selisih dari desain yang tersisa

- 22: desain memuat 9 lencana (mis. "Penjelajah", "Kristal 7 Hari"); app memakai 7 lencana bertingkat yang ada di logika (PRD F11).
- 20: garis pembanding radar utuh, bukan putus-putus (fl_chart tidak mendukung garis putus).
- 10: hadiah tantangan mingguan (+50) baru ditampilkan, belum bisa diklaim (butuh RPC).
- `certificate_detail_page` dan `all_certificates_page` lama masih dibuka dari Profil lama; diganti saat Profil v2 (Fase 6).

### Perlu dicek di HP

- [ ] Memori menampilkan foto jurnal lama milik akun uji coba; scroll 100 foto mulus (DevTools, PERFORMANCE §10).
- [ ] Kolase: SIMPAN masuk galeri (izin galeri diminta), KIRIM membuka share sheet.
- [ ] Sertifikat: UNDUH menghasilkan PNG 1080×1350 di galeri.
- [ ] Perkembangan: tombol laporan PDF membuka pratinjau/cetak seperti sebelumnya.
- [ ] Tantangan: progres tantangan sesuai misi hari ini; peti menampilkan pesan "aktif setelah pembaruan server" (migrasi belum diterapkan).
- [ ] Mainkan misi: urutan misi tiap peran M1, M2, M3 (bukan acak) dan gambar langkah tampil.

---

## Fase 6: Profil, akun, paket

### Selesai

| Layar | File | Catatan |
|---|---|---|
| 06 Profil | `lib/features/profile/profile_home_page.dart`, `widgets/profile_cards.dart` | Jam main bulan ini, streak, sesi selesai, jumlah anak; batang 7 hari + hari terbaik dan peran tersering (`playSummary`); kartu anak membuka Perkembangan |
| 44 Ubah profil | `edit_profile_page.dart`, `account_sheets.dart` | Nama + pratinjau sapaan Mink, sapaan Bunda/Ayah/Lainnya, **ganti email dan sandi (fitur lama)** |
| 36 Kelola anak | `children_page.dart` | Batas paket (Gratis 1, Keluarga 5), kesukaan, level, ubah, tambah anak, pendamping |
| 39 Ubah data anak | `child_edit_page.dart`, `widgets/avatar_picker.dart` | Foto (dikompres, bucket lama `user_photo` seperti sebelumnya), 6 warna, nama, usia 2 sampai 10, kesukaan maks 3. Menggantikan `edit_questionnaire_page` |
| 40 Hapus anak | `delete_child.dart`, `lib/shared/sheets/type_confirm_sheet.dart` | Ringkasan misi/lencana/foto, unduh data dulu, ketik nama; memakai `ChildDeletionService` lama |
| 41 Undang pendamping | `companions_page.dart`, `lib/data/repositories/companion_repository.dart` | Kode 6 karakter (RPC `create_invite`), salin, kirim lewat share sheet, daftar anggota (RPC baru `account_members_view`, 0013), hapus pendamping. Sebelum migrasi: pesan "aktif setelah pembaruan server" |
| 37 Pengaturan | `lib/features/settings/settings_page.dart`, `settings_sheets.dart`, `logout.dart` | Pengingat + jam, target harian, **jenis notifikasi, kecepatan suara, ukuran teks, lisensi (fitur lama)**, Suara Mink, getar, Kurangi animasi (mati = ikuti perangkat), bahasa, paket, privasi, keluar akun dengan konfirmasi, versi + Bantuan |
| 42 Privasi | `privacy_page.dart` | Simpan foto momen (mati = Abadikan dilewati), unduh data (`DataExportService`), kebijakan privasi dan syarat (halaman legal lama), hapus akun (`AccountDeletionService`, ketik HAPUS). Tanpa baris suara (C4) |
| 38 Paket Keluarga | `plans_page.dart`, `widgets/plan_widgets.dart` | Status dari `parents.plan`; Keluarga = "aktif". Gratis: tile peran, manfaat, Tahunan/Bulanan, garis waktu uji coba, CTA memberi tahu pembayaran segera dibuka (Fase 8) |
| 46 Peran terkunci | `lib/features/adventure/widgets/locked_role.dart`, `role_tabs.dart` | Paket Gratis: tab Seniman/Guru/Atlet bergembok, kartu pratinjau 3 misi + CTA ke Paket |
| 54 Notifikasi | `lib/features/notifications/inbox_page.dart` | Grup Hari ini / Minggu ini / Sebelumnya, belum dibaca krem + titik, tandai dibaca, filter kategori lama tetap berlaku, **emoji dari teks trigger server dibuang** |
| Bantuan, legal | halaman lama | Dibuka dari Pengaturan dan Privasi (belum di-restyle) |

- Semua aksi akun lewat `AccountActions` (`lib/data/repositories/account_actions.dart`) yang memanggil layanan lama apa adanya; Fake untuk tes.
- `MiroSettings` mendapat `voice` (tombol TTS di 04) dan `photos` (Privasi).
- Migrasi baru: `0012` (warna avatar anak; sebelum diterapkan warna disimpan di perangkat), `0013` (daftar anggota akun dengan nama). Keduanya diuji di atas baseline produksi (35 cek).
- **Dihapus** (commit terpisah, setelah tes hijau): `profile_page.dart` (2.600 baris) dan semua `profile/screens/*`, `progress_page`, kalender streak lama, rantai misi lama (intro/main/menang/jurnal/refleksi), `notifications_page`. Lint turun 221 → 63.

### Bug yang ditemukan dan diperbaiki

- Aktivitas streak dari data lama dikelompokkan per log anak: satu sesi dua anak terhitung dua kali (menit streak dan "misi selesai" membengkak). Sekarang per misi + menit selesai, sama dengan Memori.
- Warna avatar yang dipilih saat setup (16) tidak pernah tersimpan (kolom tidak ada). Sekarang disimpan (0012, cadangan di perangkat).
- `Semantics(scopesRoute)` tanpa `explicitChildNodes` di sheet konfirmasi hapus (assertion saat dibuka).

### Verifikasi

- `flutter test`: **337 hijau**. Golden 12 layar × 4 = 48, nol overflow. Tes alur 5 (`test/features/profile/child_delete_flow_test.dart`): 36 → 39 → 40, tombol HAPUS nonaktif sampai nama diketik.
- `flutter analyze`: **63** (baseline baru), 0 warning.
- Uji SQL di atas baseline produksi: 35 cek lulus.
- Dibandingkan dengan desain (390×844): 06, 37, 46 cocok tata letak dan copy.

### Selisih dari desain yang tersisa

- 37: menambah baris yang tidak ada di gambar (jenis notifikasi, kecepatan suara, ukuran teks, lisensi) karena fitur lama wajib dipertahankan (B8, B13).
- 42: baris "Laporan mingguan via email" tidak ditampilkan (belum ada layanan pengirim; tidak menjanjikan fitur yang tidak ada). Catatan tanggal persetujuan orang tua menunggu tabel `consents` (0008).
- 41: pendamping yang menerima kode belum bisa memakai kode di app (layar "punya kode undangan?" dan peralihan akun aktif belum ada). Lihat K40.
- 36: "Tambah anak" masih memakai layar tambah anak lama (`/identify?mode=add`).
- Bantuan dan legal belum di-restyle.

### Perlu dicek di HP

- [ ] Profil: angka jam bulan ini, streak, dan misi selesai masuk akal untuk akun uji coba (bandingkan dengan Beranda).
- [ ] Ubah profil: nama dan sapaan tersimpan; ganti sandi berhasil lalu bisa masuk dengan sandi baru; ganti email mengirim konfirmasi.
- [ ] Ubah data anak: foto baru tampil di Beranda; usia dan kesukaan tersimpan.
- [ ] Hapus anak di akun uji (bukan akun asli): anak dan fotonya hilang, tidak ada error.
- [ ] Pengaturan: ukuran teks dan kecepatan suara berlaku; Kurangi animasi mematikan konfeti; keluar akun kembali ke Splash.
- [ ] Privasi: matikan "Simpan foto momen" lalu mainkan misi, layar Abadikan dilewati; unduh data membuka share sheet.
- [ ] Notifikasi: daftar notifikasi lama tampil tanpa emoji; "Tandai dibaca" menghapus titik.

---

## Fase 7: Versi Guru

### Selesai

| Layar | File | Catatan |
|---|---|---|
| 29 Setup kelas | `lib/features/setup/class_setup_page.dart` | Satu layar (C6): nama, 6 warna, usia (3-4 sampai 7-8), perkiraan jumlah siswa 1 sampai 60. Dipakai saat onboarding Guru dan "Tambah kelas" (`/setup/class?add=1`) |
| 12 Beranda Guru | `lib/features/adventure/adventure_page.dart`, `lib/features/classroom/teacher_home.dart` | Beranda yang sama dipakai ulang: kelas aktif di top bar, kartu streak dari sesi kelas, 3 tile (level kelas, siswa, sesi minggu ini), tautan Statistik, timeline misi per kelas, tombol "MULAI DI KELAS" |
| 52 Pilih kelas | `lib/shared/sheets/class_switcher_sheet.dart` | Kartu radio per kelas + Tambah kelas. **Tanpa kode kelas** (C3) |
| 13 Mulai misi di kelas | `lib/features/classroom/class_start_page.dart` | Jumlah hadir (default perkiraan kelas), kerja kelompok 2 sampai 10, hadiah kelas, peringatan izin foto. Tidak ada input nama siswa |
| 51 Abadikan versi Guru | `lib/features/mission/capture_page.dart`, `class_capture.dart`, `lib/core/services/face_blur_service.dart` | **Buram wajah otomatis aktif bawaan**: ML Kit di perangkat, area wajah diburamkan sebelum foto masuk draf (sebelum unggah). Gagal deteksi: tawaran buram seluruh foto. Ketuk foto: buram seluruh foto (manual) atau hapus |
| 30 Statistik kelas / 53 belum cukup data | `lib/features/classroom/class_stats_page.dart`, `widgets/class_stats_empty.dart` | Hanya agregat (`aggregateClassStats`): sesi, menit, rata-rata hadir, sebaran keahlian, peran. Tersembunyi sampai 3 sesi, dengan checklist progres |

- Copy berganti otomatis lewat `lib/core/utils/copy.dart` (`context.trFor(key, teacher:)` memakai `<key>.teacher` bila ada): tombol mulai, Abadikan, Perayaan ("{kelas} hebat hari ini!", tile "24 siswa"), Refleksi (tanpa perasaan per anak).
- Sesi kelas: `MissionRunDraft` punya `classroomId`, `attendees`, `groups`; penyimpanan lewat RPC baru `complete_class_run` (0014): XP ke kelas, tidak menulis `mission_logs` atau data anak (diuji).
- Data: `lib/data/repositories/class_repository.dart` (Supabase + Fake). Untuk Guru, progres misi dan streak dibaca dari sesi kelas aktif.
- Paket baru: `google_mlkit_face_detection ^0.14.0` (disetujui Nic). iOS deployment target dinaikkan 13.0 → **15.5** (syarat ML Kit).

### Verifikasi

- `flutter test`: **362 hijau**. Golden 6 layar × 4 = 24, nol overflow. **Alur 4** (`test/features/classroom/teacher_test.dart`): Beranda Guru → Mulai di kelas (24 siswa) → 3 langkah → Abadikan (foto diburamkan) → Perayaan kelas → Refleksi → tersimpan sekali dengan jumlah hadir dan 1 foto → Beranda.
- `flutter analyze`: 63 (= baseline), 0 warning.
- Uji SQL di atas baseline produksi: 39 cek lulus (sesi kelas: XP, idempoten, akun lain ditolak, tidak menulis data anak).

### Selisih dan catatan

- Level naik kelas (21 untuk kelas) belum ditampilkan; XP kelas tetap tercatat.
- Sapaan di kartu streak Guru memakai sapaan akun saja ("Pertahankan, Bu!"), desain "Bu Sari".
- Semua fitur kelas butuh migrasi 0003 sampai 0014 di server. Sebelum itu akun Guru melihat pesan "Fitur kelas aktif setelah pembaruan server" dan tetap bisa melihat misi.
- **iOS**: Podfile belum ada di repo; saat build iOS pertama, isi `platform :ios, '15.5'` di `ios/Podfile` yang dibuat Flutter.
- Ukuran app: ML Kit face detection memakai model bawaan (perkiraan 3 sampai 5 MB di Android). Ukur dari APK rilis di HP.

### Perlu dicek di HP (setelah migrasi diterapkan di staging)

- [ ] Akun Guru baru: onboarding → Setup kelas → Beranda Guru dengan kelas tersebut.
- [ ] Mulai misi di kelas, foto dengan wajah: wajah buram di pratinjau dan di Memori kelas.
- [ ] Foto tanpa wajah atau buram gagal: tawaran buram seluruh foto muncul.
- [ ] Statistik terkunci sampai 3 sesi, lalu angka agregat tampil.
- [ ] Ukuran APK rilis bertambah < 10 MB dibanding sebelum ML Kit.

---

## Fase 8: Offline dan pembayaran

### Selesai: offline (PERFORMANCE §7, layar 50)

- **Antrean** `lib/data/offline/offline_queue.dart`: sesi yang gagal disimpan karena jaringan disimpan di HP (metadata di `shared_preferences`, foto sebagai file di folder dokumen app). Data rusak dibuang.
- **Sinkron** `lib/features/mission/offline_sync.dart`: jeda bertahap 5 s, 30 s, 2 m, 10 m; dijalankan juga saat Beranda dibuka dan saat ditarik ulang. Idempoten (run id), jadi tidak pernah tersimpan dua kali. Sesi orang tua dan sesi kelas Guru, plus foto dan refleksi.
- **Simpan sesi** (`MissionRunController.commit`): gagal karena offline → masuk antrean, pengguna tetap lanjut (toast "Tersimpan di HP"), perayaan tetap tampil dari hasil pratinjau.
- **Banner**: Abadikan (50) menampilkan banner offline dan tombol "SIMPAN, UNGGAH NANTI"; Beranda menampilkan "{n} misi menunggu diunggah" + "Coba unggah".
- **Cache konten**: akun, anak, peran, misi, dan log misi disimpan di HP (kunci per uid) sehingga Beranda dan misi bisa dibuka tanpa jaringan.
- Kegagalan jaringan klien Supabase (`ClientException`) kini dikenali sebagai offline (sebelumnya "unknown").
- Tes: `test/features/mission/offline_sync_test.dart` (offline → antrean → masih offline → online → tersimpan sekali dengan foto dan refleksi → diulang tidak dobel), golden `50-abadikan-offline`.

### Selesai di kode: pembayaran (layar 38)

Disetujui Nic: paket `in_app_purchase ^3.3.1`, Product ID `miro_plus_monthly` dan `miro_plus_yearly`, Android dulu, secrets di staging.

- **Toko** `lib/data/billing/`: `BillingStore` (antarmuka), `InAppBillingStore` (Play/App Store), `SupabasePurchaseVerifier`, plus versi Fake untuk tes dan galeri. `applicationUserName` = uid, jadi server bisa memastikan pembelian milik akun itu.
- **Alur** `lib/features/settings/billing_controller.dart`: beli → toko → **server memverifikasi** → baru ditandai selesai (acknowledge) → akun dimuat ulang. Gagal verifikasi karena offline: pembelian tidak ditandai selesai, toko mengirim ulang saat app dibuka (pendengar hidup sejak `MyApp`). Aksi ganda diabaikan. Harga dari toko, harga contoh sebagai cadangan.
- **Paket hanya diubah server**: migrasi `0015_v2_subscriptions.sql` (trigger `parents_guard_plan`: klien tidak bisa mengubah `plan`, `plan_source`, `plan_expires_at`, `trial_ends_at`; akun baru dari klien selalu Gratis; tabel `subscriptions` hanya bisa dibaca pemiliknya). Edge Function `supabase/functions/verify-purchase/` (Google Play `subscriptionsv2`, App Store `verifyReceipt`; satu pembelian tidak bisa dipakai dua akun; pengguna `legacy` tidak pernah turun).
- **Uji coba 7 hari**: diatur di toko sebagai penawaran gratis pada basis langganan. Server mencatat `trial_ends_at`; layar 38 menampilkan "Uji coba gratis sampai {tanggal}". Langganan yang lewat masa berlakunya dibaca Gratis di app, juga dari cache offline.
- **Pengingat H-2**: dijadwalkan di Fase 9 bersama `flutter_local_notifications` (sudah disetujui), dari `trial_ends_at`.
- Layar 38: tombol mulai uji coba memanggil toko, tautan "Pulihkan pembelian", syarat menyebut pembatalan di toko aplikasi (bukan Pengaturan).
- Tes: `test/features/settings/billing_controller_test.dart` (9: harga, akun diteruskan, aksi ganda, verifikasi sebelum acknowledge, offline tidak di-acknowledge, batal, produk lain, paket habis/uji coba/legacy). SQL: 7 cek baru (46 total).

### Langkah manual pembayaran (Nic)

1. **Play Console**: buat langganan `miro_plus_monthly` dan `miro_plus_yearly`, masing-masing basis langganan + penawaran **uji coba gratis 7 hari** (eligibility: pelanggan baru). Unggah build ke jalur uji internal; tambahkan akun penguji lisensi.
2. **Service account**: Google Cloud → buat service account + kunci JSON → Play Console > Pengguna dan izin → undang email service account dengan izin lihat data keuangan dan kelola pesanan.
3. **App Store Connect** (nanti, iOS): grup langganan dengan dua produk yang sama + penawaran pengantar gratis 1 minggu; salin shared secret aplikasi.
4. **Supabase staging**: terapkan migrasi 0000 sampai 0015, lalu `supabase functions deploy verify-purchase` dan secrets: `GOOGLE_PLAY_PACKAGE`, `GOOGLE_PLAY_SERVICE_ACCOUNT` (isi JSON), `APPLE_SHARED_SECRET`, `APPLE_BUNDLE_ID`.
5. Uji di HP dengan akun penguji: beli → paket aktif; batal di Play → paket kembali Gratis setelah masa berlaku; mode pesawat saat bayar → paket aktif setelah online.
6. Setelah stabil: notifikasi real-time Google Play (Pub/Sub) agar perpanjangan/pembatalan tercatat tanpa menunggu app dibuka (belum dibuat).

### Checklist SECURITY_PRIVACY §11

| Poin | Status | Catatan |
|---|---|---|
| RLS aktif di semua tabel + tes lintas akun | Sebagian | Produksi: RLS aktif di 18 tabel (dibaca dari katalog). Tabel v2 punya RLS. Tes lintas akun lulus di PGlite di atas baseline produksi; **staging belum ada** |
| Bucket privat, signed URL ≤ 1 jam | **Belum** | Produksi: `mission-assets` dan `user_photo` **publik**. Kode v2 memakai bucket privat `memories` + signed URL 1 jam, tetapi bucket itu dibuat migrasi 0005 (belum diterapkan). Foto lama perlu disalin (H3, Fase 9) |
| EXIF terhapus | Kode siap | `keepExif: false` di `ImageService` dan `FaceBlurService`; cek file hasil unggah di HP |
| Buram wajah default Guru | Ya | Fase 7, aktif bawaan |
| Tidak ada data anak di log/analytics | Ya (diperbaiki) | Tidak ada analytics. 9 `debugPrint` lama yang bisa memuat id anak/path foto kini hanya di build debug. Sentry memakai `scrubText` (belum aktif, DSN kosong) |
| Tidak ada kunci rahasia di APK | Ya untuk repo | Tidak ada `service_role`/`gsk_`/JWT di repo (hanya contoh `gsk_xxx` di komentar Edge Function). `env.json` tidak ikut git. Periksa APK rilis setelah build |
| Hapus anak, hapus akun, unduh data | Tes Fake lulus | Alur 5 lulus. Uji ujung ke ujung di HP dengan akun uji |
| Kebijakan privasi versi singkat | Ada, perlu diperiksa | `lib/features/legal/legal_page.dart` (`kPrivacyPolicyId/En`), dibuka dari Privasi (42); isinya perlu dicek Nic/legal |

### Lain-lain

- `onboarding_page.dart` lama (1.400 baris, tidak dipakai sejak Fase 3) dihapus. Lint 63 → 37.
- `test/**/failures/` (keluaran golden gagal) sempat ter-commit; dihapus dan masuk `.gitignore`.
- Tes: **377 hijau**. Lint 37.

---

## Sentry (laporan crash)

### Selesai (SDK, `chore/sentry-setup`)

- Paket `sentry_flutter` (diizinkan, CLAUDE.md). Versi yang cocok dengan dependensi sekarang: 8.14.x.
- `lib/core/services/crash_reporting.dart` (QA §2):
  - DSN hanya dari `String.fromEnvironment('SENTRY_DSN')`; **tidak ada DSN di kode**.
  - **DSN kosong atau build debug → Sentry tidak dinyalakan**, app jalan normal. Handler `FlutterError.onError` dan `PlatformDispatcher.instance.onError` tetap dipasang (fallback) supaya error tidak hilang diam-diam dan app tidak tertutup.
  - Di release dengan DSN: Sentry memasang kedua handler itu sendiri. `sendDefaultPii = false`, `tracesSampleRate = 0.1`, tanpa screenshot, tanpa thread, **session replay dan view hierarchy tidak disentuh (default mati)**.
  - `beforeSend` dan `beforeBreadcrumb` men-scrub: email, URL/path foto (Storage dan file lokal), query string URL REST, nama anak yang didaftarkan, dan nilai kunci sensitif (`name`, `nickname`, `note`, `email`, `photo_url`, `path`, `url`, dst.). Data pengguna di event dikosongkan.
  - `CrashReporting.report(error, stack)` untuk error yang sudah ditangani di `catch` (dipakai mulai Fase 1).
- Nama anak didaftarkan untuk scrubbing setiap kali `childrenListProvider` memuat data (`child_provider.dart`).
- `main.dart`: `runApp` dijalankan lewat `CrashReporting.run`.
- `SENTRY_DSN` ditambahkan ke `env.example.json` (kosong) dan `env.json` lokal (kosong, belum ada DSN).
- Tes: `test/core/services/crash_reporting_test.dart` (6 kasus scrubbing).

### File lain yang berubah

Wizard Sentry **tidak** berjalan (kode handoff kedaluwarsa), jadi tidak ada perubahan gradle, `Info.plist`, atau konfigurasi native. Yang berubah hanya file registrasi plugin yang di-generate otomatis oleh `flutter pub add` (`linux/`, `macos/`, `windows/` `generated_plugin*`) dan `pubspec.yaml`/`pubspec.lock`.

### TODO (ditunda atas keputusan Nic)

- [ ] **Buat project Flutter di sentry.io, isi `SENTRY_DSN` di `env.json`, setup upload debug symbols.** Sampai itu, SDK otomatis nonaktif (DSN kosong). Kode handoff dan DSN tidak diminta lagi.
- Auth token Sentry (upload debug symbols) hanya sebagai secret lokal/CI (`SENTRY_AUTH_TOKEN`), tidak di-commit.

### Perbaikan CI (`fix/ci-sentry-kotlin`)

CI pertama setelah Sentry: lint dan tes hijau, tetapi **build APK gagal**: `sentry_flutter` 8.14 mengompilasi Kotlin dengan language version 1.6, yang tidak didukung Kotlin di proyek ini. Versi 9.0.0 juga gagal dengan error yang sama. Dinaikkan ke **`sentry_flutter ^9.30.2`** (versi tertinggi yang kompatibel dengan dependensi lain; 10.x belum bisa di-resolve). Scrubbing ditulis ulang memakai API mutable versi 9 (`copyWith` usang). Build APK debug lokal lulus.

### Catatan keamanan

`GROQ_API_KEY` sudah dihapus Nic dari `env.json` (kode app tidak lagi membacanya; chat AI lewat Edge Function `mink-chat`).

---

## Keputusan yang kuambil

| # | Fase | Keputusan | Alasan |
|---|---|---|---|
| K1 | 0 | Nunito didaftarkan sebagai keluarga font di pubspec dan dipakai lewat `fontFamily`, bukan `GoogleFonts.nunito()`. File tetap di `assets/google_fonts/`. | Layar lama memakai bobot 400/500. Dengan `allowRuntimeFetching = false`, `google_fonts` gagal memuat bobot yang tidak dibundel; keluarga font pubspec otomatis memakai bobot terdekat. Hasil sama, tanpa risiko gagal muat. |
| K2 | 0 | `AppColors.accent` dipetakan ke `coral600`, bukan `coral500`. | DESIGN_SYSTEM §1.5: teks putih di atas coral harus `coral600` (kontras AA). `accent` dipakai sebagai latar tombol. |
| K3 | 0 | Bobot di `AppTextStyles` lama dinaikkan minimal 600. | DESIGN_SYSTEM §2.3: body tidak pernah di bawah 600. |
| K4 | 0 | `AppRadius` lama dipetakan ke radius v2 terdekat (10→12, 30→28). | Tidak ada token persis; perubahan kecil dan sesuai v2. |
| K5 | 0 | Bahasa default kamus `context.tr` saat tidak ada `MiroLocaleScope` = `id`. | Bahasa utama produk. Di app sungguhan scope selalu terpasang. |
| K6 | 0 | `design/**` dikecualikan dari `flutter analyze`. | `design/miro_tokens.dart` adalah file referensi, bukan kode app; ikut dianalisis membuat baseline tidak akurat. |
| K7 | 0 | CI memakai runner Windows. | Golden dibuat di Windows; render font berbeda antar-OS membuat golden gagal palsu di Linux. |
| K8 | 1 | `ChoiceCard` memakai lip 4 (bukan 3). | DECISIONS C8 menulis "kartu 3", tetapi kartu pilihan di semua mockup (01, 24, 25) dan DESIGN_SYSTEM §4 memakai lip 4 seperti tombol. "Kartu" di C8 dibaca sebagai kartu info/interaktif (`MiroCard`, lip 3). |
| K9 | 1 | Tips yang bisa dilipat (`MascotTip`) hanya fade, tinggi tidak dianimasikan. | HANDOFF 04 menulis "tinggi beranimasi", tetapi ANIMATION §3.1 melarang menganimasikan tinggi. Aturan teknis animasi dipilih. |
| K10 | 1 | Ikon game dan wajah perasaan dirender dari SVG mockup lewat `flutter_svg`, bukan `CustomPainter`. | COMPONENTS §5.4 mengizinkan keduanya; SVG dari mockup menjamin bentuk identik. File tetap di `lib/shared/icons/`. |
| K11 | 1 | Radius yang tidak ada di token (14/10 kontrol segmen) dijadikan token bernama, bukan angka lepas. `RadioCard` 18 → token `xl` 20. | CLAUDE.md aturan 1. |
| K12 | 1 | Tombol dan field memakai tinggi **minimal** 56/48/40/52, bukan tinggi tetap. | RESPONSIVE §4: teks 2× harus membungkus, bukan terpotong. Di skala 1× tampilannya sama dengan mockup. |
| K13 | 1 | `MiroPressable` tidak memicu getar. | ANIMATION §8: getar hanya untuk momen tertentu, tidak untuk navigasi biasa; dipasang per layar sesuai tabel itu. |
| K14 | 1 | `.mcp.json` dimasukkan `.gitignore`. | Konfigurasi lokal berisi project ref produksi. |
| K15 | 2 | Urutan misi dalam peran = urutan alami `missions_master.id` (chef_2 < chef_10). | Kode lama memakai urutan baris tanpa `order` (tidak deterministik). Dicek dengan data produksi saat baseline tersedia. |
| K16 | 2 | Tidak ada tabel `class_sessions`; sesi kelas = `mission_runs.classroom_id`. | Satu sumber kebenaran untuk sesi; RPC yang sama melayani orang tua dan guru. |
| K17 | 2 | Tidak ada tabel `xp_events`/`skill_events`. | H2/H6: XP tetap di `mission_logs.earned_xp` + `children.total_xp`, agar `progress_repair_service` tetap benar. |
| K18 | 2 | `completeMissionRun` dipanggil setelah Refleksi (atau "Lewati"); layar 05 memakai `previewMissionRun`. | C2: level dan lencana dihitung setelah refleksi (+5 XP). Draft lokal di Fase 4 mencegah sesi hilang jika app ditutup sebelum refleksi (QA §6). |
| K19 | 2 | Migrasi diuji di PGlite di atas stub skema lama. | Staging belum ada dan produksi belum bisa dibaca; ini menangkap kesalahan SQL dan logika lebih awal, tetapi **tidak** menggantikan uji staging (H4). |
| K20 | 3 | Tombol "Lanjutkan dengan Google" (15) disembunyikan. | App lama belum punya Google OAuth; butuh konfigurasi provider Google di Supabase dan Google Cloud milik Nic (kondisi C). Ditambahkan begitu dikonfigurasi. |
| K21 | 3 | Layar 28 menyimpan pilihan dan jam pengingat di perangkat; dialog izin OS dan push belum ada. | Butuh paket notifikasi di luar daftar izin (kondisi B). Ditanyakan di titik berhenti setelah Fase 4. |
| K22 | 3 | `/identify?mode=add` tetap memakai layar lama. | Profil lama memakai rute ini untuk tambah anak lalu kembali ke Profil; diganti Kelola anak v2 di Fase 6. |
| K23 | 3 | Batas tambah anak mengikuti paket akun (Gratis 1, Keluarga 5); akun lama otomatis Keluarga (H1). Mockup 27 menulis "6 anak"; dipakai 5 (C1). | PRD F2/F14, DECISIONS C1. |
| K24 | 3 | Data anak disimpan sekali di layar 27 (bukan per langkah). | Tidak ada anak setengah jadi jika pengguna mundur; id disimpan di draft agar coba lagi tidak membuat anak dobel (QA §5). |
| K25 | 4 | Alur misi dibuka dengan `go`, bukan `push`. | Beranda tidak tertahan di bawah alur misi, sehingga datanya dimuat ulang segar setelah penyimpanan dan menghindari assertion Riverpod 3.3.1 pada listener yang dijeda. Tombol kembali sistem ditangani per layar. |
| K26 | 4 | Foto 07: sebelum migrasi 0005 diterapkan, foto disimpan lewat jalur lama (bucket `mission-assets` + `journals`), setelahnya otomatis ke bucket privat `memories`. | Fitur foto tidak boleh hilang sebelum migrasi; foto dari jalur lama ikut disalin oleh skrip H3. Foto tetap dikompres dan bebas EXIF di kedua jalur. |
| K27 | 4 | Status "Sempurna" = sesi dengan foto dan refleksi (dibaca dari `mission_runs`). Sebelum migrasi 0004, semua misi selesai tampil "Selesai". | Definisi tidak ada di dokumen; foto + refleksi adalah dua bonus opsional sesi. |
| K28 | 4 | Layar 45 tanpa opsi pulihkan 200 ikan. | Butuh kolom `fish` dan `streak_events` (migrasi 0001/0008) yang belum ada di produksi. Ditambahkan di Fase 5 bersama Tantangan dan toko Pembeku. |
| K29 | 4 | Tab Tantangan dan Memori berisi pengganti sementara; Progres lama tetap bisa dibuka di `/progress` (dari "Lihat perkembangan anak" di 05). | Layar 09/10 dibangun di Fase 5, layar 20 di Fase 6; PDF laporan (B11) dan jurnal lama tidak boleh hilang. |
| K30 | 4 | Akun Guru melihat pesan "Kelasmu disiapkan" di Beranda. | Beranda Guru (12) dan misi kelas (13) adalah Fase 7. |
| K31 | 4 | Perayaan 05 menampilkan XP anak pertama (bonus misi pertama hari ini bisa berbeda per anak). | Satu angka di tile XP sesuai desain. |
| K32 | 5 | Peti dan toko Pembeku memakai RPC; sebelum migrasi diterapkan, tombolnya nonaktif dengan pesan. | Ikan tidak boleh ditulis klien (0008). Tidak ada saldo ikan lokal yang nanti bentrok dengan server. |
| K33 | 5 | Sertifikat diraih = semua misi peran selesai ATAU semua lencana prasyarat lama. | Sertifikat pengguna uji coba lama tidak boleh hilang. |
| K34 | 5 | Memori hanya menampilkan sesi yang punya foto; sesi lama digabung per misi + menit selesai. | Data lama tidak punya run id. |
| K35 | 5 | Baseline produksi ditulis sebagai `0000_baseline.sql` idempoten dari katalog Postgres (bukan `supabase db pull`). | CLI belum login; MCP read-only cukup untuk katalog. Hasilnya diuji dengan semua migrasi. |
| K36 | 5 | Tidak ada Misi Puncak otomatis: `is_capstone` hanya dari data; 0002 membuat kolom tanpa mengisinya; app tidak lagi menebak misi terakhir sebagai Puncak. | Keputusan Nic 29 Nov 2026: produksi hanya punya misi biasa; Puncak ditandai saat kontennya ditulis. Sertifikat tetap diraih dengan menyelesaikan semua misi peran. |
| K37 | 6 | Pengaturan memuat semua pengaturan lama (ukuran teks, kecepatan suara, jenis notifikasi, lisensi) walau tidak ada di gambar 37. | B8, B13: fitur lama tidak boleh hilang. |
| K38 | 6 | Laporan email tidak ditampilkan di Privasi. | Tidak ada layanan pengirim; tombol tanpa fungsi melanggar kejujuran UI. |
| K39 | 6 | Batas orang dewasa: Gratis 2 (pemilik + 1), Keluarga 3; batas anak mengikuti C1. | HANDOFF 41, C1. Server tetap memeriksa batas di `create_invite`. |
| K40 | 6 | Penerima kode undangan belum bisa memakai kode di app. | Butuh peralihan akun aktif (anak milik akun lain) dan migrasi 0003/0006 di produksi. Dijadwalkan setelah migrasi diterapkan. |
| K41 | 6 | Rantai misi lama dan Progres lama dihapus; jurnal misi lama tetap terlihat lewat Memori (foto) dan Perkembangan (riwayat + PDF). | Semua fungsinya sudah punya pengganti v2. |
| K42 | 7 | Beranda Guru memakai ulang Beranda orang tua: "peserta" = kelas aktif, progres dan streak dari sesi kelas. | Satu kode untuk timeline/streak, sesuai SCREENS (12 di `adventure_page.dart`). |
| K43 | 7 | Buram wajah: deteksi ML Kit + buram `dart:ui` di perangkat, hasil dikompres ulang tanpa EXIF; tanpa paket olah-gambar tambahan. | Hanya satu paket baru (ML Kit, disetujui). |
| K44 | 7 | Statistik kelas memakai semua sesi kelas (bukan per bulan) untuk ambang 3 sesi. | Ambang anonimitas berlaku pada jumlah data, bukan periode. |
| K45 | 7 | iOS minimum 15.5. | Syarat ML Kit; perangkat iOS 13/14 tidak lagi didukung. |
| K46 | 8 | Status offline dideteksi dari kegagalan permintaan, tanpa `connectivity_plus`. | PERFORMANCE §7; tidak perlu paket baru. |
| K47 | 8 | Sesi offline langsung menampilkan perayaan dari hasil pratinjau; data server menyusul saat sinkron. | Pengguna tidak terhambat di tengah momen anak (QA §5). |
| K48 | 8 | Cache data di HP per uid (akun, anak, peran, misi, log). | Bisa dipakai offline; akun lain di HP yang sama tidak membacanya. Data tetap di penyimpanan privat app. |
| K49 | 8 | Paket hanya diubah server; trigger di database, bukan hanya RLS. | Kolom `parents` lain tetap boleh ditulis klien; trigger mengunci hanya kolom paket. |
| K50 | 8 | Pembelian di-acknowledge setelah server memverifikasi. | Pembelian yang gagal diverifikasi dikirim ulang toko; Google mengembalikan dana bila tidak di-acknowledge 3 hari, jadi pengguna tidak rugi. |
| K51 | 8 | Pengingat uji coba H-2 dipindah ke Fase 9. | Butuh notifikasi lokal yang dipasang di Fase 9. |

---

## Database (Supabase)

### Status akses

- **29 Nov 2026: Supabase MCP tersambung** ke project produksi `kbfitbaxifwzhonmcsnx`. Dipakai **hanya untuk membaca** (skema, constraint, kebijakan, trigger, bucket, jumlah baris). Tidak ada perubahan data atau skema.
- Skema dibaca ke `supabase/migrations/0000_baseline.sql`; uji migrasi lokal kini berjalan di atas baseline asli ini (bukan tiruan dari kode).
- Data produksi saat dibaca: 7 akun, 7 anak, 43 log misi, 40 refleksi, 1 foto jurnal, 18 misi, 5 sertifikat master.
- Staging `miro-staging` **belum ada**. Migrasi 0001 sampai 0011 belum diterapkan di mana pun.

### Temuan skema produksi (berbeda dari tiruan sebelumnya)

| Temuan | Dampak | Tindakan |
|---|---|---|
| `missions_master.id` = **uuid**; semua `created_at` sama | Urutan misi berdasarkan id = acak (bug di Fase 4) | Urutan dari nomor `M{n}` di `steps_id[0].image_url`; kolom baru `sort_order` (0002); `orderMissions` di app |
| `missions_master.duration_minutes` sudah ada (null semua); tidak ada kolom `duration` | 0002 lama gagal | 0002: null → 10; rollback tidak menghapus kolom ini |
| `is_active` ada | Misi nonaktif sempat tampil | Disaring di app |
| Tips di `general_tips_id/en` (jsonb), bukan hanya `parent_material_*` | Tips kosong di 04 | `MissionData.tip` membaca keduanya |
| Gambar langkah = path relatif `mission-assets` dengan nama file tidak konsisten (`M1_2.PNG.jpg`, `.jpg`) | Gambar langkah tidak tampil di 04 | Kandidat URL berurutan (`missionImageCandidates`) + maskot jika gagal |
| Hanya 3 sampai 4 misi per peran; belum ada konten Misi Puncak | Aturan H8 akan menjadikan misi terakhir (mis. "Restoran Mini") Misi Puncak 60 XP | Keputusan Nic: tidak ada Puncak otomatis (K36) |
| `mission_logs.mission_id` uuid + FK; `mission_runs.mission_id` dibuat uuid + FK (0004) | RPC 0010 gagal (text vs uuid) | 0010 memakai uuid misi |
| Trigger lama: `grant_achievement_on_completion` (UPDATE status → lencana), notifikasi misi/lencana/sertifikat | Tetap jalan berdampingan | Masuk baseline |
| `child_certifications` ada (tidak pernah ditulis app) | - | Sertifikat v2 dihitung (misi peran selesai atau lencana prasyarat lama) |
| `parents`: `is_premium`, `premium_until`, `language_code`; tidak ada kolom v2 | Sesuai rencana 0001 | - |

### Pemetaan konsep → nama asli

Dari kode Flutter (skema produksi belum terbaca; dicocokkan ulang saat baseline ditarik). Konsep di DECISIONS §D / PRD §8 → nama yang dipakai migrasi:

| Konsep di dokumen | Nama asli | Sumber |
|---|---|---|
| Account | `parents` (`parents.id` = `auth.uid()`) | `language_provider.dart`, `onboarding_page.dart` |
| Child | `children` | kode |
| XP anak | `children.total_xp` | §H6, `mission_journal_screen.dart` |
| Poin skill | `child_stats` (kolom per skill) | kode |
| Progres per peran | `child_role_progress.unlocked_level` | kode |
| Log misi | `mission_logs` (`status` `completed`/`replayed`, `earned_xp`, `earned_skills`) | kode |
| Foto jurnal | `journals` + bucket `mission-assets` (publik) | `storage_upload_service.dart` |
| Foto profil | bucket `user_photo` (publik) | `storage_upload_service.dart` |
| Bahasa akun | `parents.language_code` | `language_provider.dart` |
| Account (`accounts` di SECURITY §3) | `parents` (H9) | migrasi 0001, 0003 |
| `account_members.account_id` | → `parents.id` | 0003 |
| ChildProfile | `children` (+ `questionnaires`: kesukaan, gaya belajar, `parent_goals` = keahlian fokus) | kode, B15 |
| MissionRun / RunParticipant | **baru**: `mission_runs`, `mission_run_participants`; `mission_logs` tetap per anak + kolom baru `run_id` | 0004 |
| Memory | **baru**: `memories` + bucket privat `memories`; foto lama tetap di `journals` / `mission-assets` | 0005 |
| Invite | **baru**: `invites` (+ `invite_attempts` untuk batas percobaan) | 0006 |
| Classroom | **baru**: `classrooms` | 0007 |
| ClassSession (`class_sessions`) | **tidak dibuat**: = `mission_runs` dengan `classroom_id` | 0007, K16 |
| DailyQuest / QuestProgress | **baru**: `daily_quests`, `chest_opens` | 0008 |
| StreakEvent | **baru**: `streak_events` (freeze/restore) | 0008 |
| Consent | **baru**: `consents` | 0008 |
| XpEvent / SkillEvent | **tidak dibuat**: tetap `mission_logs.earned_xp` / `earned_skills` + `children.total_xp` / `child_stats` | H2, H6, K17 |
| BadgeAward | `child_achievements` (lencana misi, sudah ada); tier v2 dihitung dari hitungan | kode |
| Reflection | `reflections` (perasaan = indeks 0..4) | kode |
| Durasi misi | `missions_master.duration` (teks) → kolom baru `duration_minutes` | 0002, H7 |
| Misi Puncak | kolom baru `missions_master.is_capstone`; urutan = urutan alami `id` | 0002, H8, K15 |

---

## Migrasi v2 diterapkan ke PRODUKSI (30 November 2026)

- Dijalankan Nic lewat SQL Editor memakai `supabase/deploy/v2_production.sql` (dibuat `tool/build_deploy_sql.py`, satu transaksi, lulus 46 cek di PGlite). Staging tidak bisa dibuat (batas 2 proyek gratis).
- Dicek setelahnya (hanya baca): semua kolom, fungsi (`complete_mission_run`, `open_daily_chest`, `buy_streak_freeze`, `complete_class_run`, `create_invite`, `account_members_view`, `guard_parent_plan`), tabel v2, bucket `memories` ada; RLS aktif di semua tabel public; 7 akun = Keluarga legacy (H1); 7 pemilik di `account_members`; 18 misi `xp_reward` 20 dan `sort_order` terisi; 15 versi tercatat di `supabase_migrations`.
- Cadangan sebelum migrasi: `backup_v2.parents`, `backup_v2.missions_master`. Hapus setelah v2 stabil.
- Belum: penyalinan foto lama ke bucket privat (H3), Edge Function `verify-purchase`.
- 0016 (`supabase/deploy/update_0016.sql`, peti mengakui misi/foto jalur lama) dijalankan Nic 30 November; dicek: versi tercatat, fungsi baru aktif, peti pertama berhasil dibuka (ikan bertambah).
