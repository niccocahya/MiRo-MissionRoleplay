-- 0015 · Langganan Paket Keluarga (Fase 8, PRD §8)
--
-- BELUM DITERAPKAN ke database mana pun. Uji dulu di staging (H4).
-- Aman untuk baris lama: kolom baru nullable, tabel baru, trigger baru.
-- Pengguna lama (`plan_source = 'legacy'`, H1) tidak tersentuh.
--
-- Prinsip: status paket HANYA diubah server (Edge Function `verify-purchase`
-- dengan service role). Klien boleh membaca, tidak boleh menulis.
-- Rollback: lihat bagian paling bawah.

alter table public.parents
  add column if not exists plan_expires_at timestamptz,
  add column if not exists trial_ends_at timestamptz;

comment on column public.parents.plan_expires_at is
  'Akhir periode langganan toko; null = tanpa batas (legacy). Ditulis server.';

-- Catatan pembelian dari toko (satu baris per langganan toko).
create table if not exists public.subscriptions (
  id uuid primary key default gen_random_uuid(),
  parent_id uuid not null references public.parents (id) on delete cascade,
  platform text not null check (platform in ('android', 'ios')),
  product_id text not null,
  -- Token pembelian Google / original_transaction_id Apple. Unik: satu
  -- pembelian tidak bisa dipakai dua akun.
  store_ref text not null unique,
  status text not null
    check (status in ('trial', 'active', 'grace', 'canceled', 'expired', 'pending')),
  trial_ends_at timestamptz,
  expires_at timestamptz,
  auto_renew boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists subscriptions_parent_idx
  on public.subscriptions (parent_id);

alter table public.subscriptions enable row level security;

do $$
begin
  if not exists (select 1 from pg_policies where schemaname = 'public'
                  and tablename = 'subscriptions'
                  and policyname = 'Parents read own subscriptions') then
    create policy "Parents read own subscriptions" on public.subscriptions
      for select to authenticated using (parent_id = auth.uid());
  end if;
end $$;
-- Tidak ada policy insert/update/delete: hanya service role.

-- Kolom paket di `parents` dikunci untuk klien. Fungsi SECURITY DEFINER dan
-- service role berjalan sebagai role lain, jadi tetap boleh menulis.
create or replace function public.guard_parent_plan()
returns trigger
language plpgsql
as $$
begin
  if current_user not in ('authenticated', 'anon') then
    return new;
  end if;
  if tg_op = 'INSERT' then
    -- Akun baru selalu mulai Gratis, apa pun yang dikirim klien.
    new.plan := 'free';
    new.plan_source := null;
    new.plan_expires_at := null;
    new.trial_ends_at := null;
    return new;
  end if;
  if new.plan is distinct from old.plan
     or new.plan_source is distinct from old.plan_source
     or new.plan_expires_at is distinct from old.plan_expires_at
     or new.trial_ends_at is distinct from old.trial_ends_at then
    raise exception 'plan_is_server_managed' using errcode = '42501';
  end if;
  return new;
end;
$$;

drop trigger if exists parents_guard_plan on public.parents;
create trigger parents_guard_plan
  before insert or update on public.parents
  for each row execute function public.guard_parent_plan();

-- Rollback:
-- drop trigger if exists parents_guard_plan on public.parents;
-- drop function if exists public.guard_parent_plan();
-- drop table if exists public.subscriptions;
-- alter table public.parents
--   drop column if exists trial_ends_at,
--   drop column if exists plan_expires_at;
