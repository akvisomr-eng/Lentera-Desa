-- v0.7.3 — Menerbitkan ulang SKK setelah pembalik (memperbaiki v0.7.2)
--
-- Cacat yang diperbaiki: v0.7.2 membuat indeks unik parsial
--   unique (enrollment_id, competency_id) where pembalik_dari is null
-- Maksudnya "satu entri asli per kompetensi". Akibatnya, setelah sebuah entri
-- dibalik, baris aslinya tetap menempati slot itu — sehingga SKK yang salah
-- (mis. 2,00 padahal seharusnya 3,00) tidak bisa diterbitkan ulang selamanya.
-- Itu memindahkan masalah, bukan menyelesaikannya.
--
-- Penggantinya:
--   * indeks unik "satu pembalik per entri" tetap berlaku (koreksi tidak bisa dobel);
--   * keunikan entri AKTIF dijaga di dalam `credit_award()`: ditolak bila masih ada
--     entri asli yang belum dibalik untuk kompetensi itu;
--   * karena penjagaan pindah ke fungsi, dua pemanggilan bersamaan bisa lolos
--     bersama-sama — sebab itu ditambahkan `pg_advisory_xact_lock` per
--     (pendaftaran, kompetensi). Ini menutup balapan tanpa perlu SERIALIZABLE.

begin;

drop index if exists public.credit_ledger_asli_unik;
create index if not exists credit_ledger_aktif_idx
    on public.credit_ledger (enrollment_id, competency_id);

create or replace function public.credit_award(
    p_enrollment_id uuid,
    p_competency_id uuid,
    p_dasar public.credit_source default 'kelas',
    p_catatan text default null
) returns public.credit_ledger
language plpgsql security definer set search_path = public as $$
declare
    v_enr public.enrollments;
    v_skk numeric(5,2);
    v_baris public.credit_ledger;
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk memberi kredit' using errcode = '28000';
    end if;

    -- satu penulis pada satu waktu untuk (pendaftaran, kompetensi) yang sama
    perform pg_advisory_xact_lock(
        hashtextextended(p_enrollment_id::text || ':' || p_competency_id::text, 0)
    );

    select * into v_enr from public.enrollments e where e.id = p_enrollment_id;
    if not found then
        raise exception 'Pendaftaran % tidak ditemukan', p_enrollment_id using errcode = 'P0002';
    end if;
    if not public.is_staff_pkbm(v_enr.village_id) then
        raise exception 'Hanya staf PKBM yang boleh memberi kredit SKK' using errcode = '42501';
    end if;

    select cc.skk into v_skk
      from public.course_competencies cc
     where cc.course_id = v_enr.course_id and cc.competency_id = p_competency_id;
    if v_skk is null then
        raise exception 'Kompetensi itu tidak dipetakan ke kelas peserta' using errcode = '22023';
    end if;

    -- ditolak hanya bila masih ada entri asli yang BELUM dibalik.
    -- Entri yang sudah dibalik tidak menghalangi penerbitan ulang yang benar.
    if exists (select 1 from public.credit_ledger cl
               where cl.enrollment_id = p_enrollment_id
                 and cl.competency_id = p_competency_id
                 and cl.pembalik_dari is null
                 and not exists (select 1 from public.credit_ledger p
                                  where p.pembalik_dari = cl.id)) then
        raise exception 'Kredit aktif untuk kompetensi ini sudah ada; balik dulu bila ingin menerbitkan yang baru'
            using errcode = '23505';
    end if;

    if p_dasar = 'rpl' then
        if not exists (select 1 from public.rpl_claims c
                       where c.resident_id = v_enr.resident_id
                         and c.competency_id = p_competency_id
                         and c.status = 'diterima') then
            raise exception 'Kredit RPL butuh klaim yang sudah diterima penilai'
                using errcode = '55000';
        end if;
    else
        if not exists (select 1 from public.evidence v
                       join public.competency_verdicts d on d.evidence_id = v.id
                       where v.enrollment_id = p_enrollment_id
                         and v.competency_id = p_competency_id
                         and d.tercapai) then
            raise exception 'Belum ada bukti yang dinilai tercapai untuk kompetensi ini'
                using errcode = '55000';
        end if;
    end if;

    insert into public.credit_ledger (
        village_id, enrollment_id, competency_id, skk, dasar, diputuskan_oleh, catatan
    ) values (
        v_enr.village_id, p_enrollment_id, p_competency_id, v_skk, p_dasar,
        auth.uid(), nullif(btrim(p_catatan), '')
    )
    returning * into v_baris;

    return v_baris;
end $$;

grant execute on function public.credit_award(uuid, uuid, public.credit_source, text) to authenticated;

commit;
