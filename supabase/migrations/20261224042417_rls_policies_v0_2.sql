-- Lentera Desa — v0.2: kelengkapan kebijakan RLS (baca + tulis)
-- Prinsip:
--   1. Baca: staf desa melihat lingkup desanya; warga hanya melihat dirinya sendiri.
--   2. Tulis: hanya peran yang berwenang, dan hanya di desa tempat ia terdaftar.
--   3. Tabel sensitif (transaksi, buku besar, audit) tetap ketat; tidak ada DELETE.
--   4. Buku besar tetap append-only dan TIDAK punya kebijakan INSERT untuk API.
--      Posting hanya lewat fungsi security definer (menyusul di v0.3).

-- ============================================================
-- 1. Fungsi bantu
-- ============================================================

-- Staf desa (punya baris di village_members).
create or replace function public.is_village_member(p_village uuid)
returns boolean language sql stable security definer set search_path = public as $$
    select public.has_village_role(p_village, enum_range(null::public.village_role));
$$;

-- Warga yang akunnya tertaut ke baris residents di desa tsb.
create or replace function public.is_village_resident(p_village uuid)
returns boolean language sql stable security definer set search_path = public as $$
    select exists (
        select 1 from public.residents r
        where r.village_id = p_village and r.user_id = auth.uid()
    );
$$;

-- Staf ATAU warga desa tsb — untuk konten yang memang dibaca warga.
create or replace function public.can_access_village(p_village uuid)
returns boolean language sql stable security definer set search_path = public as $$
    select public.is_village_member(p_village) or public.is_village_resident(p_village);
$$;

-- Apakah baris residents ini milik pengguna yang sedang login.
create or replace function public.is_my_resident(p_resident uuid)
returns boolean language sql stable security definer set search_path = public as $$
    select exists (
        select 1 from public.residents r
        where r.id = p_resident and r.user_id = auth.uid()
    );
$$;

-- id residents milik pengguna pada satu desa (null bila bukan warga).
create or replace function public.my_resident_id(p_village uuid)
returns uuid language sql stable security definer set search_path = public as $$
    select r.id from public.residents r
    where r.village_id = p_village and r.user_id = auth.uid() and r.status = 'aktif'
    limit 1;
$$;

-- Transaksi masih draf dan dibuat oleh pengguna yang login.
create or replace function public.tx_is_my_draft(p_tx uuid)
returns boolean language sql stable security definer set search_path = public as $$
    select exists (
        select 1 from public.transactions t
        where t.id = p_tx and t.requested_by = auth.uid() and t.status = 'draf'
    );
$$;
