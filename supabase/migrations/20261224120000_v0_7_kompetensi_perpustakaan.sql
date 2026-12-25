-- v0.7 — Graf kompetensi, bukti belajar, kredit SKK, RPL, dan perpustakaan digital
-- Rujukan regulasi: PP 57/2021 (SNP pendidikan kesetaraan), Permendikbudristek 12/2024
-- sebagaimana diubah Permendikdasmen 13/2025 (fase A–F, struktur kurikulum),
-- BSKAP 046/H/KR/2025 (kerangka pembelajaran), SKK/SKKNI (satuan kredit kompetensi, RPL).
--
-- SIFAT MIGRASI: ADAPTIF.
-- Tabel `competencies`, `course_competencies`, dan `evidence` sudah ada sejak v0.3.
-- Migrasi ini MENAMBAH kolom pada tabel tersebut (tanpa membuat tabel kembar) dan
-- hanya membuat tabel baru untuk hal yang benar-benar belum ada.
-- Seluruh berkas berjalan dalam satu transaksi: gagal di titik mana pun = tidak ada perubahan.

begin;

-- =====================================================================
-- 1. ENUM TAMBAHAN
-- =====================================================================
create type public.credit_source as enum ('kelas', 'rpl', 'proyek');
create type public.library_kind as enum ('buku', 'ebook', 'audio', 'video');
create type public.rpl_status as enum ('diajukan', 'diterima', 'ditolak');
create type public.loan_status as enum ('dipinjam', 'kembali', 'terlambat');

-- =====================================================================
-- 2. KERANGKA KOMPETENSI (nasional vs. desa)
--    village_id null = kerangka acuan nasional (CP/BSKAP), berlaku untuk semua desa.
-- =====================================================================
create table public.competency_frameworks (
    id uuid primary key default gen_random_uuid(),
    village_id uuid references public.villages(id) on delete cascade,
    nama text not null,
    dasar_hukum text,
    versi text not null default '1',
    berlaku_dari date,
    created_by uuid default auth.uid(),
    created_at timestamptz not null default now(),
    unique (village_id, nama, versi)
);
create unique index competency_frameworks_nasional_unik
    on public.competency_frameworks (nama, versi) where village_id is null;

-- =====================================================================
-- 3. PERLUASAN TABEL LAMA (v0.3) — BUKAN tabel baru
-- =====================================================================
-- 3a. competencies: tambah kaitan kerangka + dimensi kurikulum (fase, mapel, elemen)
alter table public.competencies
    add column if not exists framework_id uuid
        references public.competency_frameworks(id) on delete set null,
    add column if not exists fase text,
    add column if not exists mapel text,
    add column if not exists elemen text,
    add column if not exists urutan int not null default 0;

alter table public.competencies
    add constraint competencies_fase_check
    check (fase is null or fase in ('A','B','C','D','E','F'));

-- kompetensi nasional (village_id null) tidak boleh berkode ganda;
-- unique (village_id, kode) bawaan tidak menahan duplikat saat village_id null.
create unique index competencies_kode_nasional_unik
    on public.competencies (kode) where village_id is null;
create index competencies_framework_idx on public.competencies (framework_id);

-- 3b. course_competencies: pemetaan kelas → kompetensi beserta beban SKK
--     1 SKK setara 1 jam pembelajaran tatap muka (40 menit) + 2 jam tutorial + 3 jam mandiri.
alter table public.course_competencies
    add column if not exists skk numeric(5,2) not null default 1,
    add column if not exists wajib boolean not null default true,
    add column if not exists created_at timestamptz not null default now();

alter table public.course_competencies
    add constraint course_competencies_skk_check check (skk > 0);

-- 3c. evidence: dari "bukti transaksi/proyek" menjadi "portofolio bukti belajar"
--     (enrollment + competency). Bukti teks tidak butuh berkas, jadi storage_path/sha256
--     dilonggarkan dan digantikan aturan: berkas lengkap ATAU catatan memadai.
alter table public.evidence
    add column if not exists enrollment_id uuid
        references public.enrollments(id) on delete cascade,
    add column if not exists competency_id uuid
        references public.competencies(id) on delete restrict,
    add column if not exists catatan text;

alter table public.evidence alter column storage_path drop not null;
alter table public.evidence alter column sha256 drop not null;

alter table public.evidence drop constraint if exists evidence_jenis_check;
alter table public.evidence
    add constraint evidence_jenis_check
    check (jenis in ('foto', 'dokumen', 'video', 'audio', 'teks', 'proyek', 'sensor'));

alter table public.evidence
    add constraint evidence_berkas_atau_catatan
    check (
        (storage_path is not null and sha256 is not null)
        or (catatan is not null and length(btrim(catatan)) >= 10)
    );

create index evidence_enrollment_idx on public.evidence (enrollment_id);
create index evidence_competency_idx on public.evidence (competency_id);

-- =====================================================================
-- 4. INDIKATOR KETERCAKAPAN
-- =====================================================================
create table public.competency_indicators (
    id uuid primary key default gen_random_uuid(),
    competency_id uuid not null references public.competencies(id) on delete cascade,
    urutan int not null default 0,
    indikator text not null check (length(btrim(indikator)) >= 5),
    level int not null default 3 check (level between 1 and 4),
    unique (competency_id, urutan)
);
create index competency_indicators_kompetensi_idx
    on public.competency_indicators (competency_id);

-- =====================================================================
-- 5. RUBRIK 4 LEVEL
-- =====================================================================
create table public.rubrics (
    id uuid primary key default gen_random_uuid(),
    competency_id uuid not null references public.competencies(id) on delete cascade,
    nama text not null,
    created_by uuid default auth.uid(),
    created_at timestamptz not null default now(),
    unique (competency_id, nama)
);

create table public.rubric_levels (
    id uuid primary key default gen_random_uuid(),
    rubric_id uuid not null references public.rubrics(id) on delete cascade,
    level int not null check (level between 1 and 4),
    deskriptor text not null check (length(btrim(deskriptor)) >= 10),
    unique (rubric_id, level)
);

-- =====================================================================
-- 6. VERDICT PENILAI
--    Satu bukti dinilai tepat satu kali; nilai ulang = unggah bukti baru.
--    tercapai bila level rubrik >= 3 (cakap/mahir).
-- =====================================================================
create table public.competency_verdicts (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    evidence_id uuid not null references public.evidence(id) on delete cascade,
    rubric_level int not null check (rubric_level between 1 and 4),
    tercapai boolean not null default false,
    penilai_id uuid not null default auth.uid(),
    catatan text,
    diputuskan_pada timestamptz not null default now(),
    unique (evidence_id)
);
create index competency_verdicts_penilai_idx
    on public.competency_verdicts (penilai_id);

-- =====================================================================
-- 7. BUKU KREDIT SKK — APPEND ONLY
-- =====================================================================
create table public.credit_ledger (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    enrollment_id uuid not null references public.enrollments(id) on delete cascade,
    competency_id uuid not null references public.competencies(id) on delete restrict,
    skk numeric(5,2) not null check (skk > 0),
    dasar public.credit_source not null,
    diputuskan_oleh uuid not null default auth.uid(),
    diputuskan_pada timestamptz not null default now(),
    catatan text
);
create unique index credit_ledger_unik
    on public.credit_ledger (enrollment_id, competency_id);
create index credit_ledger_enrollment_idx on public.credit_ledger (enrollment_id);

create or replace function public.credit_ledger_block_mutation()
returns trigger
language plpgsql
as $$
begin
    raise exception 'Buku kredit bersifat append-only: terbitkan entri pembalik, jangan ubah atau hapus'
        using errcode = '42501';
end $$;

create trigger credit_ledger_no_mutation
    before update or delete on public.credit_ledger
    for each row execute function public.credit_ledger_block_mutation();

-- =====================================================================
-- 8. RPL — REKOGNISI PEMBELAJARAN LAMPAU
-- =====================================================================
create table public.rpl_claims (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    competency_id uuid not null references public.competencies(id) on delete restrict,
    sumber text not null check (length(btrim(sumber)) >= 5),
    bukti_evidence_id uuid references public.evidence(id) on delete set null,
    status public.rpl_status not null default 'diajukan',
    penilai_id uuid,
    catatan text,
    diajukan_pada timestamptz not null default now(),
    diputuskan_pada timestamptz
);
create index rpl_claims_warga_idx on public.rpl_claims (resident_id);
create index rpl_claims_kompetensi_idx on public.rpl_claims (competency_id);

-- =====================================================================
-- 9. PERPUSTAKAAN DIGITAL
-- =====================================================================
create table public.library_items (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    judul text not null,
    penulis text,
    isbn text,
    jenis public.library_kind not null default 'buku',
    lisensi text,
    bahasa text not null default 'id',
    tingkat text,
    aksesibilitas text[] not null default '{}',
    berkas_uri text,
    sha256 text check (sha256 is null or sha256 ~* '^[0-9a-f]{64}$'),
    halaman int check (halaman is null or halaman > 0),
    stok_fisik int not null default 0 check (stok_fisik >= 0),
    created_by uuid default auth.uid(),
    created_at timestamptz not null default now()
);
create index library_items_desa_idx on public.library_items (village_id);

create table public.library_loans (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    item_id uuid not null references public.library_items(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    mulai date not null default current_date,
    jatuh_tempo date not null default current_date + 14,
    dikembalikan_pada date,
    status public.loan_status not null default 'dipinjam',
    created_at timestamptz not null default now(),
    check (jatuh_tempo >= mulai)
);
create unique index library_loans_aktif_unik
    on public.library_loans (item_id, resident_id) where status = 'dipinjam';
create index library_loans_warga_idx on public.library_loans (resident_id);

create table public.reading_progress (
    id uuid primary key default gen_random_uuid(),
    item_id uuid not null references public.library_items(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    posisi int not null default 0 check (posisi >= 0),
    persen numeric(5,2) not null default 0 check (persen between 0 and 100),
    terakhir timestamptz not null default now(),
    unique (item_id, resident_id)
);

-- =====================================================================
-- 10. PENOLONG OTORISASI KOMPETENSI
--     Satu sumber kebenaran untuk "boleh baca" dan "boleh kelola" sebuah
--     kompetensi; dipakai ulang oleh RLS indikator, rubrik, dan level rubrik
--     sehingga aturan tidak tersebar dalam belasan policy yang mudah menyimpang.
-- =====================================================================
create or replace function public.can_read_competency(p_competency uuid)
returns boolean language sql stable security invoker set search_path = public as $$
    select exists (
        select 1 from public.competencies c
         where c.id = p_competency
           and (c.village_id is null or public.can_access_village(c.village_id))
    );
$$;

create or replace function public.can_manage_competency(p_competency uuid)
returns boolean language sql stable security invoker set search_path = public as $$
    select exists (
        select 1 from public.competencies c
         where c.id = p_competency
           and public.has_village_role(c.village_id,
               array['kepala_pkbm','admin_desa','tutor']::public.village_role[])
    );
$$;

grant execute on function public.can_read_competency(uuid) to authenticated;
grant execute on function public.can_manage_competency(uuid) to authenticated;

-- =====================================================================
-- 11. RLS
-- =====================================================================
alter table public.competency_frameworks    enable row level security;
alter table public.competency_indicators    enable row level security;
alter table public.rubrics                  enable row level security;
alter table public.rubric_levels            enable row level security;
alter table public.competency_verdicts      enable row level security;
alter table public.credit_ledger            enable row level security;
alter table public.rpl_claims               enable row level security;
alter table public.library_items            enable row level security;
alter table public.library_loans            enable row level security;
alter table public.reading_progress         enable row level security;

-- Catatan: competencies, course_competencies, dan evidence sudah ber-RLS sejak v0.2.
-- Kebijakannya (village_id null = nasional, can_access_village, has_village_role)
-- dipakai apa adanya dan tidak ditimpa.

create policy competency_frameworks_select on public.competency_frameworks
    for select to authenticated
    using (village_id is null or public.can_access_village(village_id));

create policy competency_frameworks_insert on public.competency_frameworks
    for insert to authenticated
    with check (village_id is not null
        and public.has_village_role(village_id,
            array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy competency_frameworks_update on public.competency_frameworks
    for update to authenticated
    using (village_id is not null
        and public.has_village_role(village_id,
            array['kepala_pkbm','admin_desa']::public.village_role[]))
    with check (village_id is not null
        and public.has_village_role(village_id,
            array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy competency_frameworks_delete on public.competency_frameworks
    for delete to authenticated
    using (village_id is not null
        and public.has_village_role(village_id,
            array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy competency_indicators_select on public.competency_indicators
    for select to authenticated
    using (public.can_read_competency(competency_id));

create policy competency_indicators_write on public.competency_indicators
    for all to authenticated
    using (public.can_manage_competency(competency_id))
    with check (public.can_manage_competency(competency_id));

-- Rubrik sengaja TERBACA peserta: penilaian harus transparan dan bisa dibantah.
create policy rubrics_select on public.rubrics
    for select to authenticated
    using (public.can_read_competency(competency_id));

create policy rubrics_write on public.rubrics
    for all to authenticated
    using (public.can_manage_competency(competency_id))
    with check (public.can_manage_competency(competency_id));

create policy rubric_levels_select on public.rubric_levels
    for select to authenticated
    using (exists (select 1 from public.rubrics r
                   where r.id = rubric_levels.rubric_id
                     and public.can_read_competency(r.competency_id)));

create policy rubric_levels_write on public.rubric_levels
    for all to authenticated
    using (exists (select 1 from public.rubrics r
                   where r.id = rubric_levels.rubric_id
                     and public.can_manage_competency(r.competency_id)))
    with check (exists (select 1 from public.rubrics r
                        where r.id = rubric_levels.rubric_id
                          and public.can_manage_competency(r.competency_id)));

create policy evidence_belajar_select on public.evidence
    for select to authenticated
    using ((enrollment_id is null and public.can_access_village(village_id))
           or (enrollment_id is not null
               and (public.is_staff_pkbm(village_id)
                    or exists (select 1 from public.enrollments e
                               join public.residents r on r.id = e.resident_id
                               where e.id = evidence.enrollment_id
                                 and r.user_id = auth.uid()))));

create policy competency_verdicts_select on public.competency_verdicts
    for select to authenticated
    using (public.is_staff_pkbm(village_id)
           or exists (select 1 from public.evidence v
                      join public.enrollments e on e.id = v.enrollment_id
                      join public.residents r on r.id = e.resident_id
                      where v.id = competency_verdicts.evidence_id
                        and r.user_id = auth.uid()));

create policy credit_ledger_select on public.credit_ledger
    for select to authenticated
    using (public.is_staff_pkbm(village_id)
           or exists (select 1 from public.enrollments e
                      join public.residents r on r.id = e.resident_id
                      where e.id = credit_ledger.enrollment_id
                        and r.user_id = auth.uid()));

create policy rpl_claims_select on public.rpl_claims
    for select to authenticated
    using (public.is_staff_pkbm(village_id)
           or exists (select 1 from public.residents r
                      where r.id = rpl_claims.resident_id and r.user_id = auth.uid()));

create policy library_items_select on public.library_items
    for select to authenticated
    using (public.can_access_village(village_id));

create policy library_items_insert on public.library_items
    for insert to authenticated
    with check (public.has_village_role(village_id,
        array['kepala_pkbm','admin_desa','sekretaris_desa','tutor']::public.village_role[]));

create policy library_items_update on public.library_items
    for update to authenticated
    using (public.has_village_role(village_id,
        array['kepala_pkbm','admin_desa','sekretaris_desa','tutor']::public.village_role[]))
    with check (public.has_village_role(village_id,
        array['kepala_pkbm','admin_desa','sekretaris_desa','tutor']::public.village_role[]));

create policy library_items_delete on public.library_items
    for delete to authenticated
    using (public.has_village_role(village_id,
        array['kepala_pkbm','admin_desa','sekretaris_desa','tutor']::public.village_role[]));

create policy library_loans_select on public.library_loans
    for select to authenticated
    using (public.is_staff_pkbm(village_id)
           or exists (select 1 from public.residents r
                      where r.id = library_loans.resident_id and r.user_id = auth.uid()));

create policy reading_progress_select on public.reading_progress
    for select to authenticated
    using (exists (select 1 from public.residents r
                   where r.id = reading_progress.resident_id and r.user_id = auth.uid())
           or exists (select 1 from public.library_items i
                      where i.id = reading_progress.item_id
                        and public.is_staff_pkbm(i.village_id)));

create policy reading_progress_write on public.reading_progress
    for all to authenticated
    using (exists (select 1 from public.residents r
                   where r.id = reading_progress.resident_id and r.user_id = auth.uid()))
    with check (exists (select 1 from public.residents r
                        where r.id = reading_progress.resident_id and r.user_id = auth.uid()));

-- =====================================================================
-- 12. RPC — jalur tulis resmi (security definer + validasi peran di dalam)
-- =====================================================================

-- 12a. Unggah bukti belajar
create or replace function public.evidence_submit(
    p_enrollment_id uuid,
    p_competency_id uuid,
    p_jenis text,
    p_uri text default null,
    p_sha256 text default null,
    p_catatan text default null
) returns public.evidence
language plpgsql security definer set search_path = public as $$
declare
    v_enr public.enrollments;
    v_jenis text := btrim(lower(coalesce(p_jenis, '')));
    v_sha text := nullif(btrim(lower(coalesce(p_sha256, ''))), '');
    v_ev public.evidence;
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk mengunggah bukti' using errcode = '28000';
    end if;

    if v_jenis not in ('foto','dokumen','video','audio','teks','proyek','sensor') then
        raise exception 'Jenis bukti % tidak dikenal', p_jenis using errcode = '22023';
    end if;

    select * into v_enr from public.enrollments e where e.id = p_enrollment_id;
    if not found then
        raise exception 'Pendaftaran % tidak ditemukan', p_enrollment_id using errcode = 'P0002';
    end if;

    if not public.is_staff_pkbm(v_enr.village_id)
       and not exists (select 1 from public.residents r
                       where r.id = v_enr.resident_id and r.user_id = auth.uid()) then
        raise exception 'Hanya peserta itu atau staf PKBM yang boleh mengunggah bukti'
            using errcode = '42501';
    end if;

    if not exists (select 1 from public.course_competencies cc
                   where cc.course_id = v_enr.course_id
                     and cc.competency_id = p_competency_id) then
        raise exception 'Kompetensi itu tidak dipetakan ke kelas yang diikuti peserta'
            using errcode = '22023';
    end if;

    if v_jenis = 'teks' then
        if length(btrim(coalesce(p_catatan, ''))) < 10 then
            raise exception 'Bukti teks wajib berisi catatan minimal 10 karakter'
                using errcode = '22023';
        end if;
    else
        if coalesce(btrim(p_uri), '') = '' then
            raise exception 'Bukti % wajib menyertakan berkas', v_jenis using errcode = '22023';
        end if;
        if v_sha is null or v_sha !~* '^[0-9a-f]{64}$' then
            raise exception 'Berkas bukti wajib disertai sha256 (64 heksadesimal)'
                using errcode = '22023';
        end if;
    end if;

    insert into public.evidence (
        village_id, enrollment_id, competency_id, jenis, storage_path, sha256,
        catatan, captured_at, uploaded_by
    ) values (
        v_enr.village_id, p_enrollment_id, p_competency_id, v_jenis,
        nullif(btrim(p_uri), ''), v_sha,
        nullif(btrim(p_catatan), ''), now(), auth.uid()
    )
    returning * into v_ev;

    return v_ev;
end $$;

-- 12b. Penilaian bukti dengan rubrik
create or replace function public.verdict_record(
    p_evidence_id uuid,
    p_rubric_level int,
    p_catatan text default null
) returns public.competency_verdicts
language plpgsql security definer set search_path = public as $$
declare
    v_ev public.evidence;
    v_rubrik uuid;
    v_verdict public.competency_verdicts;
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk menilai' using errcode = '28000';
    end if;

    select * into v_ev from public.evidence e where e.id = p_evidence_id;
    if not found then
        raise exception 'Bukti % tidak ditemukan', p_evidence_id using errcode = 'P0002';
    end if;
    if v_ev.competency_id is null then
        raise exception 'Bukti ini bukan bukti belajar (tanpa kompetensi)'
            using errcode = '22023';
    end if;

    if not public.is_staff_pkbm(v_ev.village_id) then
        raise exception 'Hanya staf PKBM yang boleh menilai bukti' using errcode = '42501';
    end if;

    if p_rubric_level not between 1 and 4 then
        raise exception 'Level rubrik harus 1 sampai 4' using errcode = '22023';
    end if;

    select r.id into v_rubrik
      from public.rubrics r
     where r.competency_id = v_ev.competency_id
     order by r.created_at
     limit 1;

    if v_rubrik is null then
        raise exception 'Kompetensi ini belum punya rubrik' using errcode = '55000';
    end if;

    if not exists (select 1 from public.rubric_levels rl
                   where rl.rubric_id = v_rubrik and rl.level = p_rubric_level) then
        raise exception 'Level % belum punya deskriptor pada rubrik ini', p_rubric_level
            using errcode = '22023';
    end if;

    if exists (select 1 from public.competency_verdicts d where d.evidence_id = p_evidence_id) then
        raise exception 'Bukti ini sudah dinilai; unggah bukti baru bila perlu dinilai ulang'
            using errcode = '23505';
    end if;

    insert into public.competency_verdicts (
        village_id, evidence_id, rubric_level, tercapai, penilai_id, catatan
    ) values (
        v_ev.village_id, p_evidence_id, p_rubric_level, p_rubric_level >= 3,
        auth.uid(), nullif(btrim(p_catatan), '')
    )
    returning * into v_verdict;

    return v_verdict;
end $$;

-- 12c. Pemberian kredit SKK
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

    if exists (select 1 from public.credit_ledger cl
               where cl.enrollment_id = p_enrollment_id
                 and cl.competency_id = p_competency_id) then
        raise exception 'Kredit untuk kompetensi ini sudah pernah diberikan' using errcode = '23505';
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

-- 12d. Klaim RPL oleh warga
create or replace function public.rpl_claim_submit(
    p_competency_id uuid,
    p_sumber text,
    p_village uuid
) returns public.rpl_claims
language plpgsql security definer set search_path = public as $$
declare
    v_resident uuid;
    v_klaim public.rpl_claims;
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk mengajukan klaim' using errcode = '28000';
    end if;

    v_resident := public.my_resident_id(p_village);
    if v_resident is null then
        raise exception 'Anda tidak terdaftar sebagai warga desa ini' using errcode = '42501';
    end if;
    if length(btrim(coalesce(p_sumber, ''))) < 5 then
        raise exception 'Sumber pengalaman wajib dijelaskan (min. 5 karakter)'
            using errcode = '22023';
    end if;

    if not exists (select 1 from public.competencies c
                   where c.id = p_competency_id
                     and (c.village_id is null or c.village_id = p_village)) then
        raise exception 'Kompetensi % tidak berlaku di desa ini', p_competency_id
            using errcode = '22023';
    end if;

    insert into public.rpl_claims (village_id, resident_id, competency_id, sumber)
    values (p_village, v_resident, p_competency_id, btrim(p_sumber))
    returning * into v_klaim;

    return v_klaim;
end $$;

-- 12e. Keputusan klaim RPL
create or replace function public.rpl_decide(
    p_claim_id uuid,
    p_keputusan text,
    p_catatan text default null
) returns public.rpl_claims
language plpgsql security definer set search_path = public as $$
declare
    v_klaim public.rpl_claims;
    v_putusan text := btrim(lower(coalesce(p_keputusan, '')));
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk memutuskan klaim' using errcode = '28000';
    end if;
    if v_putusan not in ('terima', 'tolak') then
        raise exception 'Keputusan harus terima atau tolak' using errcode = '22023';
    end if;

    select * into v_klaim from public.rpl_claims c where c.id = p_claim_id;
    if not found then
        raise exception 'Klaim % tidak ditemukan', p_claim_id using errcode = 'P0002';
    end if;
    if not public.is_staff_pkbm(v_klaim.village_id) then
        raise exception 'Hanya staf PKBM yang boleh memutuskan klaim RPL' using errcode = '42501';
    end if;
    if v_klaim.status <> 'diajukan' then
        raise exception 'Klaim ini sudah diputuskan' using errcode = '55000';
    end if;
    if v_putusan = 'tolak' and length(btrim(coalesce(p_catatan, ''))) < 10 then
        raise exception 'Penolakan wajib disertai alasan (min. 10 karakter)'
            using errcode = '22023';
    end if;

    update public.rpl_claims
       set status = case when v_putusan = 'terima' then 'diterima' else 'ditolak' end::public.rpl_status,
           penilai_id = auth.uid(),
           catatan = nullif(btrim(p_catatan), ''),
           diputuskan_pada = now()
     where id = p_claim_id
    returning * into v_klaim;

    return v_klaim;
end $$;

-- 12f. Pinjam koleksi fisik
create or replace function public.library_borrow(p_item_id uuid)
returns public.library_loans
language plpgsql security definer set search_path = public as $$
declare
    v_item public.library_items;
    v_resident uuid;
    v_pinjam public.library_loans;
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk meminjam' using errcode = '28000';
    end if;

    select * into v_item from public.library_items i where i.id = p_item_id for update;
    if not found then
        raise exception 'Koleksi % tidak ditemukan', p_item_id using errcode = 'P0002';
    end if;
    if v_item.jenis <> 'buku' then
        raise exception 'Koleksi digital tidak perlu dipinjam; langsung dibaca'
            using errcode = '22023';
    end if;
    if v_item.stok_fisik <= 0 then
        raise exception 'Stok fisik habis' using errcode = '55000';
    end if;

    v_resident := public.my_resident_id(v_item.village_id);
    if v_resident is null then
        raise exception 'Hanya warga desa ini yang boleh meminjam' using errcode = '42501';
    end if;

    if exists (select 1 from public.library_loans l
               where l.item_id = p_item_id and l.resident_id = v_resident
                 and l.status = 'dipinjam') then
        raise exception 'Anda masih memegang satu salinan koleksi ini' using errcode = '23505';
    end if;

    update public.library_items set stok_fisik = stok_fisik - 1 where id = p_item_id;

    insert into public.library_loans (village_id, item_id, resident_id)
    values (v_item.village_id, p_item_id, v_resident)
    returning * into v_pinjam;

    return v_pinjam;
end $$;

-- 12g. Kembalikan koleksi
create or replace function public.library_return(p_loan_id uuid)
returns public.library_loans
language plpgsql security definer set search_path = public as $$
declare
    v_pinjam public.library_loans;
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk mengembalikan' using errcode = '28000';
    end if;

    select * into v_pinjam from public.library_loans l where l.id = p_loan_id for update;
    if not found then
        raise exception 'Peminjaman % tidak ditemukan', p_loan_id using errcode = 'P0002';
    end if;
    if v_pinjam.status <> 'dipinjam' then
        raise exception 'Peminjaman ini sudah dikembalikan' using errcode = '55000';
    end if;
    if not public.is_staff_pkbm(v_pinjam.village_id)
       and not exists (select 1 from public.residents r
                       where r.id = v_pinjam.resident_id and r.user_id = auth.uid()) then
        raise exception 'Hanya peminjam atau staf PKBM yang boleh mengembalikan'
            using errcode = '42501';
    end if;

    update public.library_items set stok_fisik = stok_fisik + 1 where id = v_pinjam.item_id;
    update public.library_loans
       set status = 'kembali', dikembalikan_pada = current_date
     where id = p_loan_id
    returning * into v_pinjam;

    return v_pinjam;
end $$;

-- =====================================================================
-- 13. VIEW RAPOR
-- =====================================================================
-- 13a. Rekap per pendaftaran
create or replace view public.v_competency_progress
with (security_invoker = true) as
select e.village_id,
       e.id as enrollment_id,
       r.nama as peserta,
       c.nama as kelas,
       coalesce(sum(cl.skk), 0)::numeric(8,2) as skk_diperoleh,
       count(distinct cl.competency_id)::int as kompetensi_tercapai,
       (select count(*) from public.course_competencies cc
         where cc.course_id = e.course_id)::int as kompetensi_kelas,
       (select coalesce(sum(cc.skk), 0) from public.course_competencies cc
         where cc.course_id = e.course_id)::numeric(8,2) as skk_kelas
  from public.enrollments e
  join public.residents r on r.id = e.resident_id
  join public.courses c on c.id = e.course_id
  left join public.credit_ledger cl on cl.enrollment_id = e.id
 group by e.village_id, e.id, r.nama, c.nama, e.course_id;

-- 13b. Baris rapor per kompetensi (bahan cetak rapor kompetensi)
create or replace view public.v_competency_report
with (security_invoker = true) as
select e.village_id,
       e.id as enrollment_id,
       r.nama as peserta,
       cm.kode,
       cm.nama as kompetensi,
       cm.fase,
       cc.skk,
       cc.wajib,
       cl.skk as skk_diperoleh,
       dt.level_rubrik,
       dt.tercapai,
       dt.penilai_id,
       dt.diputuskan_pada
  from public.enrollments e
  join public.residents r on r.id = e.resident_id
  join public.course_competencies cc on cc.course_id = e.course_id
  join public.competencies cm on cm.id = cc.competency_id
  left join public.credit_ledger cl
         on cl.enrollment_id = e.id and cl.competency_id = cc.competency_id
  left join lateral (
      select d.rubric_level as level_rubrik, d.tercapai, d.penilai_id, d.diputuskan_pada
        from public.evidence v
        join public.competency_verdicts d on d.evidence_id = v.id
       where v.enrollment_id = e.id and v.competency_id = cc.competency_id
       order by d.tercapai desc, d.rubric_level desc, d.diputuskan_pada desc
       limit 1
  ) dt on true;

-- =====================================================================
-- 14. HAK AKSES
-- =====================================================================
grant select on public.competency_frameworks, public.competency_indicators,
                public.rubrics, public.rubric_levels, public.competency_verdicts,
                public.credit_ledger, public.rpl_claims, public.library_items,
                public.library_loans, public.reading_progress,
                public.v_competency_progress, public.v_competency_report
    to authenticated;

grant insert, update, delete on public.competency_frameworks,
                               public.competency_indicators,
                               public.rubrics, public.rubric_levels,
                               public.library_items
    to authenticated;

grant insert, update, delete on public.reading_progress to authenticated;

grant execute on function public.evidence_submit(uuid, uuid, text, text, text, text) to authenticated;
grant execute on function public.verdict_record(uuid, int, text) to authenticated;
grant execute on function public.credit_award(uuid, uuid, public.credit_source, text) to authenticated;
grant execute on function public.rpl_claim_submit(uuid, text, uuid) to authenticated;
grant execute on function public.rpl_decide(uuid, text, text) to authenticated;
grant execute on function public.library_borrow(uuid) to authenticated;
grant execute on function public.library_return(uuid) to authenticated;

commit;
