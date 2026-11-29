-- 0002 · Kolom misi v2 di `missions_master` (DECISIONS H2, H7, H8)
--
-- BELUM DITERAPKAN. Uji dulu di staging (H4).
-- Disesuaikan dengan skema produksi (0000_baseline, 29 Nov 2026):
-- - id misi = uuid dan semua `created_at` sama, jadi urutan dibaca dari
--   gambar langkah pertama (`steps_id[0].image_url` = "CHEF/M3_1.PNG" → 3)
--   dan disimpan di kolom baru `sort_order`;
-- - `duration_minutes` SUDAH ADA di produksi (berisi null): hanya diisi 10.
-- Rollback: lihat bawah. Nilai xp_reward lama disimpan di
-- xp_reward_before_v2.

alter table public.missions_master
  add column if not exists sort_order integer,
  add column if not exists is_capstone boolean not null default false,
  add column if not exists xp_reward_before_v2 integer;

-- Urutan dari nomor M{n} di gambar langkah pertama.
update public.missions_master
   set sort_order = nullif(
         substring(coalesce(steps_id -> 0 ->> 'image_url', '') from 'M(\d+)_'),
         '')::integer
 where sort_order is null;

-- H7: durasi kosong → 10 menit.
update public.missions_master
   set duration_minutes = 10
 where duration_minutes is null;

alter table public.missions_master
  alter column duration_minutes set default 10;

-- H8: kolom is_capstone dibuat (default false) tetapi TIDAK diisi otomatis.
-- Produksi hanya punya 3 sampai 4 misi biasa per peran; Misi Puncak baru
-- ditandai saat kontennya ditulis (keputusan Nic 29 Nov 2026, K36).

-- H2: simpan nilai lama (untuk rollback), lalu misi biasa 10 → 20 dan
-- Misi Puncak → 60.
update public.missions_master
   set xp_reward_before_v2 = xp_reward
 where xp_reward_before_v2 is null;

update public.missions_master
   set xp_reward = case
         when is_capstone then 60
         when coalesce(xp_reward, 10) = 10 then 20
         else xp_reward
       end;

-- Rollback (duration_minutes TIDAK dihapus: kolom itu sudah ada sebelum v2):
-- update public.missions_master set xp_reward = xp_reward_before_v2
--  where xp_reward_before_v2 is not null;
-- alter table public.missions_master alter column duration_minutes drop default;
-- alter table public.missions_master
--   drop column if exists xp_reward_before_v2,
--   drop column if exists is_capstone,
--   drop column if exists sort_order;
