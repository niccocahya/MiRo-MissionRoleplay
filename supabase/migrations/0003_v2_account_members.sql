-- 0003 · Anggota akun: pemilik + pendamping (PRD F15, DECISIONS H9)
--
-- BELUM DITERAPKAN. Akun = baris `parents` (parents.id = auth.uid() pemilik).
-- Kebijakan lama tidak disentuh di sini (H9: aditif).

create table if not exists public.account_members (
  account_id uuid not null references public.parents(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  role text not null check (role in ('owner', 'companion')),
  created_at timestamptz not null default now(),
  primary key (account_id, user_id)
);

create index if not exists account_members_user_idx
  on public.account_members (user_id);

-- Setiap akun yang sudah ada punya pemiliknya sendiri sebagai anggota.
insert into public.account_members (account_id, user_id, role)
select p.id, p.id, 'owner'
  from public.parents p
  join auth.users u on u.id = p.id
on conflict do nothing;

-- Pemilik otomatis menjadi anggota untuk akun baru.
create or replace function public.add_owner_membership()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.account_members (account_id, user_id, role)
  values (new.id, new.id, 'owner')
  on conflict do nothing;
  return new;
end;
$$;

drop trigger if exists parents_add_owner on public.parents;
create trigger parents_add_owner
  after insert on public.parents
  for each row execute function public.add_owner_membership();

-- Apakah pengguna yang sedang masuk anggota akun [acc]? Dipakai semua
-- kebijakan RLS v2 (SECURITY_PRIVACY §3).
create or replace function public.is_member(acc uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.account_members
     where account_id = acc and user_id = auth.uid()
  );
$$;

create or replace function public.is_owner(acc uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.account_members
     where account_id = acc and user_id = auth.uid() and role = 'owner'
  );
$$;

alter table public.account_members enable row level security;

create policy "anggota melihat sesama anggota" on public.account_members
  for select using (public.is_member(account_id));
create policy "pemilik menambah anggota" on public.account_members
  for insert with check (public.is_owner(account_id));
create policy "pemilik mengubah anggota" on public.account_members
  for update using (public.is_owner(account_id)) with check (public.is_owner(account_id));
create policy "pemilik menghapus pendamping" on public.account_members
  for delete using (public.is_owner(account_id) and role = 'companion');

-- Rollback:
-- drop trigger if exists parents_add_owner on public.parents;
-- drop function if exists public.add_owner_membership();
-- drop function if exists public.is_owner(uuid);
-- drop function if exists public.is_member(uuid);
-- drop table if exists public.account_members;
