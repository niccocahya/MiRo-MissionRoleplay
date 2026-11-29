-- 0006 · Undangan pendamping (PRD F15, layar 41, SECURITY §5)
--
-- BELUM DITERAPKAN. Kode 6 karakter tanpa O/0/I/1, dibuat di server dengan
-- generator acak kriptografis, berlaku 48 jam, sekali pakai, bisa dicabut.
-- Kode kelas guru TIDAK ada di v2 (DECISIONS C3).

create extension if not exists pgcrypto;

create table if not exists public.invites (
  code text primary key check (code ~ '^[A-HJ-NP-Z2-9]{6}$'),
  account_id uuid not null references public.parents(id) on delete cascade,
  created_by uuid not null default auth.uid(),
  created_at timestamptz not null default now(),
  expires_at timestamptz not null default now() + interval '48 hours',
  used_by uuid references auth.users(id) on delete set null,
  used_at timestamptz,
  revoked_at timestamptz
);

create table if not exists public.invite_attempts (
  user_id uuid not null,
  attempted_at timestamptz not null default now()
);
create index if not exists invite_attempts_user_idx
  on public.invite_attempts (user_id, attempted_at desc);

alter table public.invites enable row level security;
alter table public.invite_attempts enable row level security;

create policy "pemilik melihat undangan" on public.invites
  for select using (public.is_owner(account_id));
create policy "tanpa buat langsung undangan" on public.invites
  for insert with check (false);
create policy "pemilik mencabut undangan" on public.invites
  for update using (public.is_owner(account_id))
  with check (public.is_owner(account_id));
create policy "pemilik menghapus undangan" on public.invites
  for delete using (public.is_owner(account_id));
create policy "tanpa akses percobaan" on public.invite_attempts
  for select using (false);

-- Buat kode (pemilik saja; pendamping maksimal 1 di Gratis, 3 di Keluarga).
create or replace function public.create_invite()
returns text language plpgsql security definer set search_path = public as $$
declare
  acc uuid := auth.uid();
  alphabet constant text := 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
  new_code text;
  companions integer;
  max_companions integer;
begin
  if not public.is_owner(acc) then
    raise exception 'not_owner' using errcode = '42501';
  end if;
  select count(*) into companions from public.account_members
   where account_id = acc and role = 'companion';
  select case when plan = 'family' then 3 else 1 end into max_companions
    from public.parents where id = acc;
  if companions >= coalesce(max_companions, 1) then
    raise exception 'companion_limit' using errcode = 'P0001';
  end if;
  loop
    select string_agg(substr(alphabet, 1 + (get_byte(r.b, i) % 32), 1), '' order by i)
      into new_code
      from (select gen_random_bytes(6) as b) r, generate_series(0, 5) as i;
    begin
      insert into public.invites (code, account_id) values (new_code, acc);
      return new_code;
    exception when unique_violation then
      null; -- Bentrok kode (sangat jarang): coba lagi.
    end;
  end loop;
end;
$$;

-- Tukar kode (pendamping). Maksimal 5 percobaan salah per 15 menit.
create or replace function public.redeem_invite(p_code text)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  inv public.invites%rowtype;
begin
  if (select count(*) from public.invite_attempts
       where user_id = auth.uid()
         and attempted_at > now() - interval '15 minutes') >= 5 then
    raise exception 'too_many_attempts' using errcode = 'P0001';
  end if;
  select * into inv from public.invites
   where code = upper(p_code) and used_at is null and revoked_at is null
     and expires_at > now()
   for update;
  if not found then
    insert into public.invite_attempts (user_id) values (auth.uid());
    raise exception 'invalid_code' using errcode = 'P0002';
  end if;
  insert into public.account_members (account_id, user_id, role)
  values (inv.account_id, auth.uid(), 'companion')
  on conflict do nothing;
  update public.invites set used_by = auth.uid(), used_at = now()
   where code = inv.code;
  return inv.account_id;
end;
$$;

-- Rollback:
-- drop function if exists public.redeem_invite(text);
-- drop function if exists public.create_invite();
-- drop table if exists public.invite_attempts;
-- drop table if exists public.invites;
