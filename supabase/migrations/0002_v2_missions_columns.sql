-- 0002 · Kolom misi v2 di `missions_master` (DECISIONS H2, H7, H8)
--
-- BELUM DITERAPKAN. Uji dulu di staging (H4).
-- Rollback: lihat bawah. Catat nilai xp_reward lama sebelum menjalankan
-- (kolom xp_reward_before_v2 menyimpannya untuk rollback).

alter table public.missions_master
  add column if not exists duration_minutes integer,
  add column if not exists is_capstone boolean not null default false,
  add column if not exists xp_reward_before_v2 integer;

-- H7: menit dari kolom teks `duration` ("15 menit" → 15); gagal parse → 10.
update public.missions_master
   set duration_minutes = coalesce(
         nullif(substring(coalesce(duration::text, '') from '(\d+)'), '')::integer,
         10)
 where duration_minutes is null;

alter table public.missions_master
  alter column duration_minutes set default 10,
  alter column duration_minutes set not null;

-- H8: per peran, misi dengan urutan tertinggi = Misi Puncak. Urutan memakai
-- urutan alami id (chef_2 < chef_10), sama dengan aplikasi
-- (`orderMissions`). PERIKSA hasil ini di staging sebelum produksi: jika
-- data memakai kolom urutan lain, sesuaikan query ini.
with ranked as (
  select id,
         row_number() over (
           partition by role_id
           order by nullif(regexp_replace(id::text, '\D', '', 'g'), '')::bigint desc nulls last,
                    id desc
         ) as rn
    from public.missions_master
)
update public.missions_master m
   set is_capstone = true
  from ranked r
 where m.id = r.id and r.rn = 1;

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

-- Rollback:
-- update public.missions_master set xp_reward = xp_reward_before_v2
--  where xp_reward_before_v2 is not null;
-- alter table public.missions_master
--   drop column if exists xp_reward_before_v2,
--   drop column if exists is_capstone,
--   drop column if exists duration_minutes;
