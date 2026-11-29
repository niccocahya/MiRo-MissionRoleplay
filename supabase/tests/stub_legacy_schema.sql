-- STUB layanan Supabase (auth, storage, peran) untuk uji migrasi lokal di
-- PGlite. Tabel aplikasi TIDAK di sini lagi: dibuat oleh
-- migrations/0000_baseline.sql yang dibaca dari produksi (29 Nov 2026).

-- Stub Supabase -----------------------------------------------------------
create schema if not exists auth;
create table auth.users (id uuid primary key, email text);
create or replace function auth.uid() returns uuid language sql stable as $$
  select nullif(current_setting('request.jwt.claim.sub', true), '')::uuid;
$$;

create schema if not exists storage;
create table storage.buckets (id text primary key, name text, public boolean);
create table storage.objects (
  id uuid primary key default gen_random_uuid(),
  bucket_id text references storage.buckets(id),
  name text
);
create or replace function storage.foldername(name text) returns text[]
language sql immutable as $$ select string_to_array(name, '/'); $$;
alter table storage.objects enable row level security;

create role authenticated nologin;
create role anon nologin;

