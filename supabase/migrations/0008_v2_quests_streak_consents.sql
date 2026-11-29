-- 0008 · Tantangan harian, peti, event streak, persetujuan (PRD F9, F10, F16)
--
-- BELUM DITERAPKAN. Tulisan ke tabel permainan (ikan, pembeku, peti) hanya
-- lewat RPC security definer; klien tidak bisa menulis langsung
-- (SECURITY §3: saldo dicek dalam transaksi).

create table if not exists public.daily_quests (
  account_id uuid not null references public.parents(id) on delete cascade,
  day date not null,
  quest_kind text not null,
  progress integer not null default 0 check (progress >= 0),
  claimed boolean not null default false,
  primary key (account_id, day, quest_kind)
);

create table if not exists public.chest_opens (
  account_id uuid not null references public.parents(id) on delete cascade,
  day date not null,
  fish integer not null default 0 check (fish >= 0),
  gave_freeze boolean not null default false,
  opened_at timestamptz not null default now(),
  primary key (account_id, day)
);

-- Pembeku dipakai dan pemulihan streak dengan ikan (DECISIONS B5).
create table if not exists public.streak_events (
  account_id uuid not null references public.parents(id) on delete cascade,
  day date not null,
  kind text not null check (kind in ('freeze', 'restore')),
  created_at timestamptz not null default now(),
  primary key (account_id, day)
);

create table if not exists public.consents (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.parents(id) on delete cascade,
  policy_version text not null,
  photos boolean not null default true,
  email_reports boolean not null default false,
  agreed_at timestamptz not null default now()
);

alter table public.daily_quests enable row level security;
alter table public.chest_opens enable row level security;
alter table public.streak_events enable row level security;
alter table public.consents enable row level security;

create policy "anggota membaca tantangan" on public.daily_quests
  for select using (public.is_member(account_id));
create policy "tanpa tulis langsung tantangan" on public.daily_quests
  for insert with check (false);
create policy "tanpa ubah langsung tantangan" on public.daily_quests
  for update using (false);
create policy "tanpa hapus tantangan" on public.daily_quests
  for delete using (false);

create policy "anggota membaca peti" on public.chest_opens
  for select using (public.is_member(account_id));
create policy "tanpa tulis langsung peti" on public.chest_opens
  for insert with check (false);
create policy "tanpa ubah peti" on public.chest_opens
  for update using (false);
create policy "tanpa hapus peti" on public.chest_opens
  for delete using (false);

create policy "anggota membaca event streak" on public.streak_events
  for select using (public.is_member(account_id));
create policy "tanpa tulis langsung event streak" on public.streak_events
  for insert with check (false);
create policy "tanpa ubah event streak" on public.streak_events
  for update using (false);
create policy "tanpa hapus event streak" on public.streak_events
  for delete using (false);

create policy "anggota membaca persetujuan" on public.consents
  for select using (public.is_member(account_id));
create policy "pemilik mencatat persetujuan" on public.consents
  for insert with check (public.is_owner(account_id));
create policy "persetujuan tidak diubah" on public.consents
  for update using (false);
create policy "pemilik menghapus persetujuan" on public.consents
  for delete using (public.is_owner(account_id));

-- Pakai pembeku untuk hari-hari terlewat (dipanggil saat app dibuka; hari
-- dihitung di klien dengan freezesToApply, dicek ulang di sini).
create or replace function public.apply_streak_freezes(p_days date[])
returns integer language plpgsql security definer set search_path = public as $$
declare
  acc uuid := auth.uid();
  owned integer;
  n integer := coalesce(array_length(p_days, 1), 0);
begin
  if n = 0 then return 0; end if;
  select streak_freezes into owned from public.parents where id = acc for update;
  if owned is null or owned < n then
    raise exception 'not_enough_freezes' using errcode = 'P0001';
  end if;
  insert into public.streak_events (account_id, day, kind)
  select acc, d, 'freeze' from unnest(p_days) as d
  on conflict do nothing;
  update public.parents set streak_freezes = streak_freezes - n where id = acc;
  return n;
end;
$$;

-- Pulihkan streak dengan 200 ikan (hanya hari setelah putus, PRD F9).
create or replace function public.restore_streak(p_day date)
returns void language plpgsql security definer set search_path = public as $$
declare
  acc uuid := auth.uid();
  today date := (now() at time zone 'Asia/Jakarta')::date;
begin
  if p_day <> today - 1 then
    raise exception 'restore_window_passed' using errcode = 'P0001';
  end if;
  update public.parents set fish = fish - 200 where id = acc and fish >= 200;
  if not found then
    raise exception 'not_enough_fish' using errcode = 'P0001';
  end if;
  insert into public.streak_events (account_id, day, kind)
  values (acc, p_day, 'restore');
end;
$$;

-- Beli pembeku (100 ikan, maksimal 2 disimpan).
create or replace function public.buy_streak_freeze()
returns void language plpgsql security definer set search_path = public as $$
begin
  update public.parents
     set fish = fish - 100, streak_freezes = streak_freezes + 1
   where id = auth.uid() and fish >= 100 and streak_freezes < 2;
  if not found then
    raise exception 'cannot_buy_freeze' using errcode = 'P0001';
  end if;
end;
$$;

-- Rollback:
-- drop function if exists public.buy_streak_freeze();
-- drop function if exists public.restore_streak(date);
-- drop function if exists public.apply_streak_freezes(date[]);
-- drop table if exists public.consents;
-- drop table if exists public.streak_events;
-- drop table if exists public.chest_opens;
-- drop table if exists public.daily_quests;
