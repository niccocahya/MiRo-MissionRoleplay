# Migrasi Supabase v2

**Status: BELUM DITERAPKAN ke database mana pun.** Produksi hanya disentuh setelah Nic setuju eksplisit (DECISIONS H4).

## Urutan

| File | Isi | Aman untuk data lama |
|---|---|---|
| `0000_baseline.sql` | Skema produksi (dibaca read-only lewat MCP, 29 Nov 2026): tabel, constraint, indeks, RLS, trigger, bucket. Idempoten, tanpa data. Untuk staging kosong dan uji lokal | Ya, no-op di produksi |
| `0001_v2_parents_columns.sql` | Kolom akun v2 di `parents`; akun lama → paket Keluarga `legacy` + onboarding selesai (H1, H11) | Ya, semua kolom baru ber-default |
| `0002_v2_missions_columns.sql` | `sort_order` dari gambar langkah `M{n}` (id produksi = uuid), durasi kosong → 10 (H7), `is_capstone` (H8), XP 10 → 20 dan Puncak 60 (H2); nilai lama disimpan di `xp_reward_before_v2` | Ya, bisa di-rollback |
| `0003_v2_account_members.sql` | `account_members`, `is_member()`, `is_owner()`; pemilik lama jadi anggota | Ya |
| `0004_v2_mission_runs.sql` | `mission_runs`, `mission_run_participants`, `mission_logs.run_id` (nullable) | Ya |
| `0005_v2_memories.sql` | `memories` + bucket privat `memories` (H3). Tidak menyentuh `mission-assets` | Ya |
| `0006_v2_invites.sql` | Undangan pendamping, `create_invite()`, `redeem_invite()` | Ya |
| `0007_v2_classrooms.sql` | Kelas guru tanpa data siswa | Ya |
| `0008_v2_quests_streak_consents.sql` | Tantangan, peti, event streak, persetujuan; RPC pembeku/pemulihan | Ya |
| `0009_v2_rls_additive_legacy.sql` | Kebijakan RLS **tambahan** berbasis anggota di tabel lama (H9). Kebijakan lama tidak dicabut | Ya |
| `0010_v2_complete_mission_run.sql` | RPC atomik dan idempoten pengganti 5 tulisan klien (H10) | Ya |
| `0011_v2_open_daily_chest.sql` | RPC `open_daily_chest()`: peti harian sekali sehari, diperiksa server (misi + foto hari ini) | Ya, hanya fungsi baru |
| `0012_v2_child_avatar_color.sql` | `children.avatar_color` (0 sampai 5, nullable) | Ya, kolom nullable |
| `0013_v2_account_members_view.sql` | RPC `account_members_view()`: anggota akun + nama, hanya untuk sesama anggota | Ya, hanya fungsi baru |
| `0014_v2_complete_class_run.sql` | RPC `complete_class_run()`: sesi kelas Guru (jumlah hadir, kelompok, tanpa data siswa), XP ke kelas, idempoten; kolom `mission_runs.teacher_feeling` | Ya, kolom nullable + fungsi baru |
| `0015_v2_subscriptions.sql` | Langganan: kolom `parents.plan_expires_at`, `trial_ends_at`; tabel `subscriptions` (baca sendiri, tulis hanya server); trigger `parents_guard_plan` mengunci kolom paket dari klien, akun baru selalu Gratis | Ya, kolom nullable + tabel + trigger; `legacy` tidak tersentuh |
| `0016_v2_chest_counts_legacy.sql` | `open_daily_chest` juga mengakui sesi (`mission_logs` completed/replayed) dan foto (`journals`) dari jalur lama | Ya, hanya mengganti fungsi |
| `0099_…` (belum ditulis) | Pencabutan kebijakan lama, **hanya** setelah tes lintas akun lulus di staging dengan baseline asli | Butuh nama kebijakan produksi |

Setiap file punya bagian **Rollback** di bawahnya.

## Sudah diuji (lokal, di atas baseline produksi)

`supabase/tests/run_tests.cjs` menjalankan stub layanan Supabase (`tests/stub_legacy_schema.sql`: auth, storage, peran), lalu `0000_baseline.sql` (skema produksi asli), data lama contoh berbentuk produksi (id misi uuid, langkah `CHEF/M{n}_1.PNG`), semua migrasi, lalu 48 cek: backfill H1/H2/H7/H8/H11, RPC memberi XP identik dengan `test/data/repositories_test.dart` (Rafi +30, Nara +25), idempotensi `run_id`, replay tanpa XP, poin skill dari data lama berbentuk teks, RLS lintas akun, undangan pendamping sekali pakai, pendamping tidak bisa menghapus anak, aturan ikan dan pembeku, sesi kelas, paket hanya diubah server.

```bash
# PGlite (Postgres 16 WASM) dipasang di luar repo:
mkdir pgtest && cd pgtest && npm init -y && npm i @electric-sql/pglite@0.6.1
PGLITE_DIR=$(pwd) node <repo>/supabase/tests/run_tests.cjs
```

## Langkah staging (butuh Nic)

1. Otorisasi MCP `supabase` (lihat `.mcp.json`) lewat `/mcp`, atau login CLI: `npx supabase login` lalu `npx supabase link --project-ref kbfitbaxifwzhonmcsnx`.
2. Tarik skema produksi (read-only): `npx supabase db pull` → simpan sebagai `supabase/migrations/0000_baseline.sql`.
3. Bandingkan baseline dengan stub (`tests/stub_legacy_schema.sql`): nama dan tipe kolom, constraint unik (`child_role_progress (child_id, role_id)`, `child_stats.child_id`, `child_achievements (child_id, achievement_id)`), tipe `missions_master.id`, status RLS tiap tabel, dan nama kebijakan lama. Sesuaikan migrasi bila berbeda.
4. Buat project `miro-staging`, terapkan `0000` lalu `0001..0010`, jalankan tes lintas akun dan alur aplikasi dengan `env.staging.json`.
5. Ringkasan untuk persetujuan produksi: daftar migrasi, hasil staging, risiko, rollback.
