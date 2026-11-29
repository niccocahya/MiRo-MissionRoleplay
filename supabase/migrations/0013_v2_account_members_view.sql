-- 0013 v2: daftar anggota akun dengan nama (Undang pendamping 41).
-- `parents` hanya bisa dibaca pemiliknya (RLS lama), jadi nama pendamping
-- diambil lewat fungsi security definer yang hanya mengembalikan anggota
-- akun tempat pemanggil juga menjadi anggota. Tanpa email.

create or replace function public.account_members_view(p_account uuid)
returns table (user_id uuid, role text, full_name text, joined_at timestamptz)
language sql stable security definer set search_path = public as $$
  select m.user_id, m.role, p.full_name, m.created_at
    from public.account_members m
    left join public.parents p on p.id = m.user_id
   where m.account_id = p_account
     and public.is_member(p_account)
   order by m.role desc, m.created_at;
$$;

revoke all on function public.account_members_view(uuid) from public;
grant execute on function public.account_members_view(uuid) to authenticated;

-- Rollback:
-- drop function if exists public.account_members_view(uuid);
