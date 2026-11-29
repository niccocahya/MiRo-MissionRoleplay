-- 0009 · Kebijakan RLS aditif untuk tabel lama (DECISIONS H9, PRD F15)
--
-- BELUM DITERAPKAN. Menambah kebijakan berbasis `is_member()` DI SAMPING
-- kebijakan lama (Postgres menggabungkan kebijakan permissive dengan OR),
-- supaya pendamping bisa membaca dan menulis data anak akun yang sama.
-- Kebijakan lama TIDAK dicabut di sini. Pencabutan ada di file terpisah
-- (0099, tidak dijalankan) dan hanya setelah tes lintas akun lulus di
-- staging.
--
-- Migrasi ini juga TIDAK mengubah status RLS tabel. Jika baseline staging
-- menunjukkan tabel lama tanpa RLS, itu temuan keamanan terpisah yang harus
-- diputuskan Nic (lihat docs/PROGRESS.md).
--
-- Pendamping TIDAK bisa menghapus anak (PRD F15): hapus anak hanya pemilik.

-- Akun pemilik seorang anak.
create or replace function public.child_account(p_child uuid)
returns uuid language sql stable security definer set search_path = public as $$
  select parent_id from public.children where id = p_child;
$$;

-- children ---------------------------------------------------------------
create policy "v2 anggota membaca anak" on public.children
  for select using (public.is_member(parent_id));
create policy "v2 anggota menambah anak" on public.children
  for insert with check (public.is_member(parent_id));
create policy "v2 anggota mengubah anak" on public.children
  for update using (public.is_member(parent_id))
  with check (public.is_member(parent_id));
create policy "v2 pemilik menghapus anak" on public.children
  for delete using (public.is_owner(parent_id));

-- Tabel per anak (child_id) ----------------------------------------------
do $$
declare
  t text;
begin
  foreach t in array array[
    'questionnaires', 'child_stats', 'child_role_progress',
    'mission_logs', 'child_achievements'
  ] loop
    execute format(
      'create policy "v2 anggota membaca %1$s" on public.%1$I
         for select using (public.is_member(public.child_account(child_id)))', t);
    execute format(
      'create policy "v2 anggota menambah %1$s" on public.%1$I
         for insert with check (public.is_member(public.child_account(child_id)))', t);
    execute format(
      'create policy "v2 anggota mengubah %1$s" on public.%1$I
         for update using (public.is_member(public.child_account(child_id)))
         with check (public.is_member(public.child_account(child_id)))', t);
    execute format(
      'create policy "v2 pemilik menghapus %1$s" on public.%1$I
         for delete using (public.is_owner(public.child_account(child_id)))', t);
  end loop;
end $$;

-- journals dan reflections lewat mission_logs -------------------------------
create or replace function public.log_account(p_log uuid)
returns uuid language sql stable security definer set search_path = public as $$
  select c.parent_id from public.mission_logs l
    join public.children c on c.id = l.child_id
   where l.id = p_log;
$$;

do $$
declare
  t text;
begin
  foreach t in array array['journals', 'reflections'] loop
    execute format(
      'create policy "v2 anggota membaca %1$s" on public.%1$I
         for select using (public.is_member(public.log_account(mission_log_id)))', t);
    execute format(
      'create policy "v2 anggota menambah %1$s" on public.%1$I
         for insert with check (public.is_member(public.log_account(mission_log_id)))', t);
    execute format(
      'create policy "v2 anggota mengubah %1$s" on public.%1$I
         for update using (public.is_member(public.log_account(mission_log_id)))
         with check (public.is_member(public.log_account(mission_log_id)))', t);
    execute format(
      'create policy "v2 pemilik menghapus %1$s" on public.%1$I
         for delete using (public.is_owner(public.log_account(mission_log_id)))', t);
  end loop;
end $$;

-- notifications (per akun) ----------------------------------------------
create policy "v2 anggota membaca notifikasi" on public.notifications
  for select using (public.is_member(parent_id));
create policy "v2 anggota menandai notifikasi" on public.notifications
  for update using (public.is_member(parent_id))
  with check (public.is_member(parent_id));

-- Rollback: hapus semua kebijakan berawalan "v2 " pada tabel di atas dan
-- fungsi child_account / log_account. Contoh:
-- drop policy if exists "v2 anggota membaca anak" on public.children;
-- drop function if exists public.log_account(uuid);
-- drop function if exists public.child_account(uuid);
