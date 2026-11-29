-- 0005 · Memori foto dan bucket privat (PRD F6, DECISIONS H3, SECURITY §4)
--
-- BELUM DITERAPKAN. Foto baru masuk bucket PRIVAT `memories` dengan path
-- `{account_id}/{uuid}.jpg` (tanpa nama anak). Foto lama di bucket publik
-- `mission-assets` disalin oleh skrip terpisah (H3), TIDAK dihapus di sini;
-- penghapusan per path dari `journals` baru di Fase 9 setelah verifikasi.
-- DILARANG hapus massal dari `mission-assets` (berisi artwork misi).

create table if not exists public.memories (
  id uuid primary key default gen_random_uuid(),
  account_id uuid not null references public.parents(id) on delete cascade,
  run_id uuid references public.mission_runs(id) on delete set null,
  storage_path text not null check (position('..' in storage_path) = 0),
  -- Diisi untuk foto yang disalin dari jurnal lama (H3), agar tidak dobel.
  legacy_journal_id text unique,
  created_at timestamptz not null default now()
);

create index if not exists memories_account_idx
  on public.memories (account_id, created_at desc);

alter table public.memories enable row level security;

create policy "anggota membaca memori" on public.memories
  for select using (public.is_member(account_id));
create policy "anggota menambah memori" on public.memories
  for insert with check (public.is_member(account_id));
create policy "anggota mengubah memori" on public.memories
  for update using (public.is_member(account_id))
  with check (public.is_member(account_id));
create policy "pemilik menghapus memori" on public.memories
  for delete using (public.is_owner(account_id));

-- Bucket privat (signed URL maksimal 1 jam dibuat dari aplikasi).
insert into storage.buckets (id, name, public)
values ('memories', 'memories', false)
on conflict (id) do update set public = false;

-- Folder pertama path = account_id; hanya anggota akun itu.
create policy "anggota membaca foto memori" on storage.objects
  for select using (
    bucket_id = 'memories'
    and public.is_member(((storage.foldername(name))[1])::uuid));
create policy "anggota mengunggah foto memori" on storage.objects
  for insert with check (
    bucket_id = 'memories'
    and public.is_member(((storage.foldername(name))[1])::uuid));
create policy "pemilik menghapus foto memori" on storage.objects
  for delete using (
    bucket_id = 'memories'
    and public.is_owner(((storage.foldername(name))[1])::uuid));

-- Rollback (bucket hanya bisa dihapus setelah kosong):
-- drop policy if exists "pemilik menghapus foto memori" on storage.objects;
-- drop policy if exists "anggota mengunggah foto memori" on storage.objects;
-- drop policy if exists "anggota membaca foto memori" on storage.objects;
-- drop table if exists public.memories;
