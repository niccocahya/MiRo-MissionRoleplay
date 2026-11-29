-- 0012 v2: warna avatar anak (layar 16, 39). Kolom baru nullable, aman
-- untuk baris lama (null = warna dari id, sama seperti sekarang).

alter table public.children
  add column if not exists avatar_color smallint
    check (avatar_color is null or avatar_color between 0 and 5);

-- Rollback:
-- alter table public.children drop column if exists avatar_color;
