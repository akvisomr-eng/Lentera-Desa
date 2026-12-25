-- v0.7.6 — penjagaan bukti belajar hanya untuk jalur peramban
--
-- Trigger v0.7.5 menolak SEMUA penyisipan bukti belajar tanpa JWT, termasuk milik
-- migrasi, service role, dan RPC security definer (yang current_user-nya pemilik
-- fungsi). Akibatnya penyiapan data uji dan backfill migrasi ikut gagal 28000.
--
-- Perbaikan: pemeriksaan keanggotaan hanya dijalankan bila pernyataan datang dari
-- peran peramban (authenticated/anon) — itulah satu-satunya jalur yang bisa
-- disalahgunakan lewat PostgREST. Kecocokan desa tetap diperiksa untuk semua jalur.

create or replace function public.evidence_cek_pemilik()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
    if new.enrollment_id is null then
        return new;
    end if;

    if not exists (select 1 from public.enrollments e
                    where e.id = new.enrollment_id
                      and e.village_id = new.village_id) then
        raise exception 'Bukti belajar harus menunjuk pendaftaran pada desa yang sama'
            using errcode = '22023';
    end if;

    -- Migrasi, service role, dan pemilik fungsi (RPC security definer) bukan jalur peramban.
    if current_user not in ('authenticated', 'anon') then
        return new;
    end if;

    if auth.uid() is null then
        raise exception 'Bukti belajar hanya boleh ditulis oleh pengguna yang login'
            using errcode = '28000';
    end if;

    if not public.is_staff_pkbm(new.village_id)
       and not exists (select 1 from public.enrollments e
                       join public.residents r on r.id = e.resident_id
                       where e.id = new.enrollment_id and r.user_id = auth.uid()) then
        raise exception 'Bukti belajar hanya boleh diunggah peserta itu sendiri atau staf PKBM'
            using errcode = '42501';
    end if;

    return new;
end $$;
