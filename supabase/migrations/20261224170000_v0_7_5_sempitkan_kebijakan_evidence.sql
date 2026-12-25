-- v0.7.5 — menutup kebijakan lama yang bertabrakan pada tabel evidence
--
-- Tabel evidence sudah ada sejak v0.1 (bukti proyek/transaksi) dan v0.7 memakainya
-- ulang untuk bukti belajar. Tiga kebijakan lama (role public) tetap aktif dan
-- digabung dengan OR, sehingga yang lebih longgar menang:
--   evidence_select (public) using can_access_village(village_id)
--       -> setiap warga desa bisa membaca SELURUH bukti belajar, termasuk milik orang lain
--   evidence_insert (public) with check uploaded_by = auth.uid() AND (peran ... OR is_village_resident)
--       -> warga bisa menyisipkan bukti ke pendaftaran ORANG LAIN, melewati evidence_submit
--          (tanpa cek panjang catatan, tanpa sha256, tanpa cek pemetaan kompetensi)
--
-- Migrasi ini menyempitkan kebijakan lama ke baris warisan (enrollment_id is null)
-- dan menambah penjagaan di tingkat tabel sebagai lapis kedua.

drop policy if exists evidence_select on public.evidence;
drop policy if exists evidence_insert on public.evidence;
drop policy if exists evidence_delete on public.evidence;

-- Bukti warisan (proyek/transaksi) tetap boleh ditulis panitia desa;
-- bukti belajar (enrollment_id is not null) hanya lewat RPC evidence_submit.
create policy evidence_legacy_insert on public.evidence
    for insert to authenticated
    with check (enrollment_id is null
        and uploaded_by = auth.uid()
        and (public.has_village_role(village_id,
                array['kader','tutor','admin_desa','sekretaris_desa']::public.village_role[])
             or public.is_village_resident(village_id)));

create policy evidence_legacy_delete on public.evidence
    for delete to authenticated
    using (enrollment_id is null
        and public.has_village_role(village_id,
            array['admin_desa','sekretaris_desa']::public.village_role[]));

-- Lapis kedua: apa pun kebijakannya, bukti belajar wajib sepadan dengan pendaftaran
-- dan hanya boleh ditulis oleh peserta itu sendiri atau staf PKBM desa tersebut.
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

drop trigger if exists evidence_cek_pemilik on public.evidence;
create trigger evidence_cek_pemilik
    before insert or update of enrollment_id, village_id, uploaded_by on public.evidence
    for each row execute function public.evidence_cek_pemilik();
