-- v0.7.2 — Pembalik kredit SKK (koreksi tanpa merusak sifat append-only)
--
-- Masalah yang diperbaiki: buku kredit menolak UPDATE dan DELETE (itu benar),
-- tetapi `credit_award` juga menolak entri kedua untuk kompetensi yang sama.
-- Akibatnya SKK yang keliru terbit tidak bisa dikoreksi dengan cara apa pun.
--
-- Jalan keluar yang dipakai standar akuntansi: **entri pembalik**. Baris asli
-- tidak pernah diubah; koreksi adalah baris baru bernilai negatif yang menunjuk
-- ke baris asli lewat `pembalik_dari`, disertai alasan wajib.
--
-- Invarian sesudah migrasi ini:
--   * satu kompetensi hanya boleh punya satu entri ASLI per pendaftaran
--     (indeks unik parsial `where pembalik_dari is null`);
--   * satu entri asli hanya boleh dibalik satu kali
--     (indeks unik parsial `where pembalik_dari is not null`);
--   * nilai negatif hanya sah pada baris pembalik;
--   * rapor dan progres menjumlahkan nilai bertanda, sehingga koreksi langsung
--     terlihat tanpa menghapus jejak.

begin;

alter table public.credit_ledger
    add column if not exists pembalik_dari uuid
        references public.credit_ledger(id) on delete restrict;

comment on column public.credit_ledger.pembalik_dari is
    'Null = entri asli. Terisi = entri pembalik yang membatalkan entri tersebut.';

create index if not exists credit_ledger_pembalik_idx
    on public.credit_ledger (pembalik_dari);

-- ---------------------------------------------------------------- aturan nilai
alter table public.credit_ledger drop constraint if exists credit_ledger_skk_check;

alter table public.credit_ledger
    add constraint credit_ledger_skk_tanda
    check (
        (pembalik_dari is null and skk > 0)
        or (pembalik_dari is not null and skk < 0)
    );

-- ---------------------------------------------------------------- keunikan
drop index if exists public.credit_ledger_unik;

create unique index credit_ledger_asli_unik
    on public.credit_ledger (enrollment_id, competency_id)
    where pembalik_dari is null;

create unique index credit_ledger_pembalik_unik
    on public.credit_ledger (pembalik_dari)
    where pembalik_dari is not null;

-- ---------------------------------------------------------------- RPC pembalik
create or replace function public.credit_reverse(
    p_ledger_id uuid,
    p_alasan text
) returns public.credit_ledger
language plpgsql security definer set search_path = public as $$
declare
    v_asli public.credit_ledger;
    v_baris public.credit_ledger;
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk membalik kredit' using errcode = '28000';
    end if;
    if length(btrim(coalesce(p_alasan, ''))) < 10 then
        raise exception 'Pembalik kredit wajib disertai alasan (min. 10 karakter)'
            using errcode = '22023';
    end if;

    select * into v_asli from public.credit_ledger cl where cl.id = p_ledger_id;
    if not found then
        raise exception 'Entri kredit % tidak ditemukan', p_ledger_id using errcode = 'P0002';
    end if;
    if v_asli.pembalik_dari is not null then
        raise exception 'Entri ini sendiri adalah pembalik; tidak bisa dibalik lagi'
            using errcode = '22023';
    end if;
    if not public.is_staff_pkbm(v_asli.village_id) then
        raise exception 'Hanya staf PKBM yang boleh membalik kredit SKK'
            using errcode = '42501';
    end if;
    if exists (select 1 from public.credit_ledger cl where cl.pembalik_dari = p_ledger_id) then
        raise exception 'Entri ini sudah dibalik sebelumnya' using errcode = '23505';
    end if;

    insert into public.credit_ledger (
        village_id, enrollment_id, competency_id, skk, dasar,
        diputuskan_oleh, catatan, pembalik_dari
    ) values (
        v_asli.village_id, v_asli.enrollment_id, v_asli.competency_id,
        -v_asli.skk, v_asli.dasar, auth.uid(), btrim(p_alasan), p_ledger_id
    )
    returning * into v_baris;

    return v_baris;
end $$;

grant execute on function public.credit_reverse(uuid, text) to authenticated;

-- ---------------------------------------------------------------- view rapor
-- Kolom `skk_diperoleh` kini menjumlahkan nilai bertanda, dan rapor tidak lagi
-- menggandakan baris kompetensi ketika ada pembalik.
drop view if exists public.v_competency_progress;
drop view if exists public.v_competency_report;

create view public.v_competency_progress
with (security_invoker = true) as
select e.village_id,
       e.id as enrollment_id,
       r.nama as peserta,
       c.nama as kelas,
       coalesce(sum(cl.skk), 0)::numeric(8,2) as skk_diperoleh,
       (count(distinct cl.competency_id) filter (where cl.skk > 0))::int as kompetensi_tercapai,
       (select count(*) from public.course_competencies cc
         where cc.course_id = e.course_id)::int as kompetensi_kelas,
       (select coalesce(sum(cc.skk), 0) from public.course_competencies cc
         where cc.course_id = e.course_id)::numeric(8,2) as skk_kelas
  from public.enrollments e
  join public.residents r on r.id = e.resident_id
  join public.courses c on c.id = e.course_id
  left join public.credit_ledger cl on cl.enrollment_id = e.id
 group by e.village_id, e.id, r.nama, c.nama, e.course_id;

create view public.v_competency_report
with (security_invoker = true) as
select e.village_id,
       e.id as enrollment_id,
       r.nama as peserta,
       cm.kode,
       cm.nama as kompetensi,
       cm.fase,
       cc.skk,
       cc.wajib,
       n.skk as skk_diperoleh,
       dt.level_rubrik,
       dt.tercapai,
       dt.penilai_id,
       dt.diputuskan_pada
  from public.enrollments e
  join public.residents r on r.id = e.resident_id
  join public.course_competencies cc on cc.course_id = e.course_id
  join public.competencies cm on cm.id = cc.competency_id
  left join lateral (
      select sum(cl.skk) as skk
        from public.credit_ledger cl
       where cl.enrollment_id = e.id and cl.competency_id = cc.competency_id
  ) n on true
  left join lateral (
      select d.rubric_level as level_rubrik, d.tercapai, d.penilai_id, d.diputuskan_pada
        from public.evidence v
        join public.competency_verdicts d on d.evidence_id = v.id
       where v.enrollment_id = e.id and v.competency_id = cc.competency_id
       order by d.tercapai desc, d.rubric_level desc, d.diputuskan_pada desc
       limit 1
  ) dt on true;

grant select on public.v_competency_progress, public.v_competency_report to authenticated;

commit;
