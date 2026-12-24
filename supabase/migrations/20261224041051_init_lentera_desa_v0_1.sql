-- Lentera Desa — skema awal v0.1
-- Dipulihkan dari supabase_migrations.schema_migrations (versi 20261224041051)
create extension if not exists pgcrypto;
create extension if not exists postgis;

create table if not exists public.villages (
    id uuid primary key default gen_random_uuid(),
    kode_wilayah text not null unique,
    nama text not null,
    kecamatan text,
    kabupaten text,
    provinsi text,
    tahun_aktif int not null default extract(year from now())::int,
    created_at timestamptz not null default now()
);

create type public.village_role as enum ('admin_desa','kepala_desa','sekretaris_desa','bendahara','verifikator','bpd','kepala_pkbm','tutor','kader','auditor');

create table if not exists public.village_members (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    user_id uuid not null references auth.users(id) on delete cascade,
    role public.village_role not null,
    active boolean not null default true,
    valid_until timestamptz,
    created_at timestamptz not null default now(),
    unique (village_id, user_id, role)
);

create or replace function public.has_village_role(p_village uuid, p_roles public.village_role[])
returns boolean language sql stable security definer set search_path = public as $$
    select exists (
        select 1 from public.village_members vm
        where vm.village_id = p_village and vm.user_id = auth.uid()
          and vm.role = any (p_roles) and vm.active
          and (vm.valid_until is null or vm.valid_until > now())
    );
$$;

create table if not exists public.households (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    no_kk_hash text,
    dusun text,
    created_at timestamptz not null default now()
);

create table if not exists public.residents (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    household_id uuid references public.households(id) on delete set null,
    user_id uuid references auth.users(id) on delete set null,
    nik_hash text not null,
    nik_enc bytea,
    nama text not null,
    tgl_lahir date,
    jenis_kelamin text check (jenis_kelamin in ('L','P')),
    no_hp_enc bytea,
    status text not null default 'aktif' check (status in ('aktif','pindah','meninggal','nonaktif')),
    created_at timestamptz not null default now(),
    updated_at timestamptz not null default now(),
    unique (village_id, nik_hash)
);

create table if not exists public.household_members (
    household_id uuid not null references public.households(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    hubungan text not null,
    primary key (household_id, resident_id)
);

create table if not exists public.learning_programs (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    jenis text not null check (jenis in ('paket_a','paket_b','paket_c','kesetaraan','keterampilan','literasi','lainnya')),
    nama text not null,
    deskripsi text,
    aktif boolean not null default true,
    created_at timestamptz not null default now()
);

create table if not exists public.competencies (
    id uuid primary key default gen_random_uuid(),
    village_id uuid references public.villages(id) on delete cascade,
    kode text not null,
    nama text not null,
    deskripsi text,
    unique (village_id, kode)
);

create table if not exists public.courses (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    program_id uuid references public.learning_programs(id) on delete set null,
    nama text not null,
    tutor_id uuid references public.village_members(id) on delete set null,
    kapasitas int check (kapasitas is null or kapasitas > 0),
    jadwal jsonb,
    created_at timestamptz not null default now()
);

create table if not exists public.course_competencies (
    course_id uuid not null references public.courses(id) on delete cascade,
    competency_id uuid not null references public.competencies(id) on delete cascade,
    primary key (course_id, competency_id)
);

create table if not exists public.enrollments (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    course_id uuid not null references public.courses(id) on delete cascade,
    status text not null default 'aktif' check (status in ('aktif','lulus','tidak_lulus','mengundurkan_diri','cuti')),
    risk_score numeric(4,2) not null default 0 check (risk_score between 0 and 1),
    created_at timestamptz not null default now(),
    unique (village_id, resident_id, course_id)
);

create table if not exists public.attendance_records (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    enrollment_id uuid not null references public.enrollments(id) on delete cascade,
    session_date date not null,
    status text not null check (status in ('hadir','izin','sakit','alpa')),
    recorded_by uuid references auth.users(id),
    client_id uuid,
    created_at timestamptz not null default now(),
    unique (enrollment_id, session_date)
);

create table if not exists public.assessments (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    enrollment_id uuid not null references public.enrollments(id) on delete cascade,
    judul text not null,
    tanggal date not null default current_date,
    created_by uuid references auth.users(id),
    created_at timestamptz not null default now()
);

create table if not exists public.assessment_scores (
    assessment_id uuid not null references public.assessments(id) on delete cascade,
    competency_id uuid not null references public.competencies(id) on delete cascade,
    skor numeric(5,2) not null check (skor between 0 and 100),
    catatan text,
    primary key (assessment_id, competency_id)
);

create table if not exists public.portfolio_items (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    judul text not null,
    deskripsi text,
    storage_path text,
    created_at timestamptz not null default now()
);

create table if not exists public.credentials (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    enrollment_id uuid references public.enrollments(id) on delete set null,
    nomor text not null unique,
    judul text not null,
    status text not null default 'aktif' check (status in ('aktif','dicabut')),
    issued_by uuid references auth.users(id),
    issued_at timestamptz not null default now(),
    revoked_at timestamptz,
    revoke_reason text,
    payload_json jsonb
);

create table if not exists public.verification_requests (
    id bigint generated always as identity primary key,
    credential_id uuid not null references public.credentials(id) on delete cascade,
    requested_at timestamptz not null default now(),
    ip_hash text,
    user_agent text
);

create table if not exists public.budget_years (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    tahun int not null check (tahun between 2000 and 2100),
    status text not null default 'draf' check (status in ('draf','ditetapkan','perubahan','ditutup')),
    total_pagu numeric(18,2) not null default 0 check (total_pagu >= 0),
    unique (village_id, tahun)
);

create table if not exists public.budget_lines (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    budget_year_id uuid not null references public.budget_years(id) on delete cascade,
    kode_rekening text not null,
    uraian text not null,
    pagu numeric(18,2) not null check (pagu >= 0),
    outcome_target text,
    unique (budget_year_id, kode_rekening)
);

create table if not exists public.vendors (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    nama text not null,
    npwp_hash text,
    alamat text,
    kontak text,
    created_at timestamptz not null default now()
);

create type public.tx_status as enum ('draf','diajukan','disetujui','ditolak','dibatalkan');

create table if not exists public.transactions (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    budget_year_id uuid not null references public.budget_years(id) on delete restrict,
    nomor_dokumen text not null,
    tanggal date not null default current_date,
    vendor_id uuid references public.vendors(id) on delete restrict,
    uraian text not null,
    nilai numeric(18,2) not null check (nilai > 0),
    status public.tx_status not null default 'draf',
    requested_by uuid not null references auth.users(id),
    alasan_lebih_pagu text,
    client_id uuid,
    created_at timestamptz not null default now(),
    unique (village_id, nomor_dokumen)
);

create table if not exists public.transaction_lines (
    id uuid primary key default gen_random_uuid(),
    transaction_id uuid not null references public.transactions(id) on delete cascade,
    budget_line_id uuid not null references public.budget_lines(id) on delete restrict,
    jumlah numeric(18,2) not null check (jumlah > 0)
);

create table if not exists public.transaction_attachments (
    id uuid primary key default gen_random_uuid(),
    transaction_id uuid not null references public.transactions(id) on delete cascade,
    jenis text not null check (jenis in ('nota','kuitansi','kontrak','berita_acara','foto','lainnya')),
    storage_path text not null,
    sha256 text not null,
    uploaded_by uuid references auth.users(id),
    uploaded_at timestamptz not null default now()
);

create table if not exists public.approvals (
    id uuid primary key default gen_random_uuid(),
    transaction_id uuid not null references public.transactions(id) on delete cascade,
    approver_id uuid not null references auth.users(id),
    keputusan text not null check (keputusan in ('setuju','tolak','minta_bukti')),
    catatan text,
    created_at timestamptz not null default now()
);

create or replace function public.enforce_separation_of_duty()
returns trigger language plpgsql as $$
begin
    if exists (select 1 from public.transactions t where t.id = new.transaction_id and t.requested_by = new.approver_id) then
        raise exception 'Pemohon tidak boleh menyetujui transaksi sendiri';
    end if;
    return new;
end $$;

create trigger trg_sod before insert on public.approvals
for each row execute function public.enforce_separation_of_duty();

create table if not exists public.ledger_entries (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete restrict,
    fiscal_year int not null,
    seq bigint not null,
    transaction_id uuid references public.transactions(id) on delete restrict,
    reversal_of uuid references public.ledger_entries(id) on delete restrict,
    kode_rekening text not null,
    debit numeric(18,2) not null default 0 check (debit >= 0),
    kredit numeric(18,2) not null default 0 check (kredit >= 0),
    keterangan text,
    posted_at timestamptz not null default now(),
    prev_hash text,
    payload_hash text not null,
    hash text not null,
    unique (village_id, fiscal_year, seq),
    check (debit = 0 or kredit = 0)
);

create or replace function public.ledger_before_insert()
returns trigger language plpgsql as $$
declare
    v_prev_hash text;
    v_seq bigint;
begin
    perform pg_advisory_xact_lock(hashtext(new.village_id::text || new.fiscal_year::text));
    select coalesce(max(seq), 0) + 1, (
        select hash from public.ledger_entries
        where village_id = new.village_id and fiscal_year = new.fiscal_year
        order by seq desc limit 1
    )
    into v_seq, v_prev_hash
    from public.ledger_entries
    where village_id = new.village_id and fiscal_year = new.fiscal_year;
    new.seq := v_seq;
    new.prev_hash := v_prev_hash;
    new.payload_hash := encode(extensions.digest(
        coalesce(new.transaction_id::text,'') || '|' || new.kode_rekening || '|' ||
        new.debit::text || '|' || new.kredit::text || '|' ||
        coalesce(new.keterangan,'') || '|' || new.posted_at::text, 'sha256'), 'hex');
    new.hash := encode(extensions.digest(
        coalesce(new.prev_hash,'') || '|' || new.payload_hash || '|' || new.seq::text, 'sha256'), 'hex');
    return new;
end $$;

create trigger trg_ledger_hash before insert on public.ledger_entries
for each row execute function public.ledger_before_insert();

create or replace function public.ledger_block_mutation()
returns trigger language plpgsql as $$
begin
    raise exception 'Buku besar bersifat append-only. Gunakan jurnal pembalik.';
end $$;

create trigger trg_ledger_no_update before update or delete on public.ledger_entries
for each row execute function public.ledger_block_mutation();

create table if not exists public.projects (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    budget_line_id uuid references public.budget_lines(id) on delete set null,
    proposal_id uuid,
    nama text not null,
    status text not null default 'direncanakan' check (status in ('direncanakan','dikontrakkan','dikerjakan','selesai','dihentikan')),
    lokasi geography(point, 4326),
    created_at timestamptz not null default now()
);

create table if not exists public.evidence (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    project_id uuid references public.projects(id) on delete cascade,
    transaction_id uuid references public.transactions(id) on delete set null,
    jenis text not null check (jenis in ('foto','dokumen','video','audio')),
    storage_path text not null,
    sha256 text not null,
    lokasi geography(point, 4326),
    captured_at timestamptz,
    uploaded_at timestamptz not null default now(),
    uploaded_by uuid references auth.users(id)
);

create table if not exists public.citizen_confirmations (
    id uuid primary key default gen_random_uuid(),
    project_id uuid not null references public.projects(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    catatan text,
    created_at timestamptz not null default now(),
    unique (project_id, resident_id)
);

create table if not exists public.proposals (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    proposer_id uuid not null references public.residents(id) on delete cascade,
    judul text not null,
    deskripsi text not null,
    kategori text,
    status text not null default 'diajukan' check (status in ('diajukan','didukung','dijadwalkan','disetujui','ditolak','dikerjakan','selesai')),
    created_at timestamptz not null default now()
);

alter table public.projects add constraint projects_proposal_fk foreign key (proposal_id) references public.proposals(id) on delete set null;

create table if not exists public.proposal_supports (
    proposal_id uuid not null references public.proposals(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    created_at timestamptz not null default now(),
    primary key (proposal_id, resident_id)
);

create table if not exists public.meetings (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    judul text not null,
    waktu timestamptz not null,
    lokasi text,
    created_by uuid references auth.users(id),
    created_at timestamptz not null default now()
);

create table if not exists public.votes (
    meeting_id uuid not null references public.meetings(id) on delete cascade,
    proposal_id uuid not null references public.proposals(id) on delete cascade,
    resident_id uuid not null references public.residents(id) on delete cascade,
    pilihan text not null check (pilihan in ('setuju','tolak','abstain')),
    created_at timestamptz not null default now(),
    primary key (meeting_id, proposal_id, resident_id)
);

create table if not exists public.minutes (
    id uuid primary key default gen_random_uuid(),
    meeting_id uuid not null references public.meetings(id) on delete cascade,
    versi int not null default 1,
    isi text not null,
    storage_path text,
    created_by uuid references auth.users(id),
    created_at timestamptz not null default now(),
    unique (meeting_id, versi)
);

create table if not exists public.anomaly_rules (
    id uuid primary key default gen_random_uuid(),
    village_id uuid references public.villages(id) on delete cascade,
    kode text not null,
    nama text not null,
    parameter jsonb not null default '{}'::jsonb,
    aktif boolean not null default true,
    unique (village_id, kode)
);

create table if not exists public.anomaly_flags (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    rule_id uuid references public.anomaly_rules(id) on delete set null,
    transaction_id uuid references public.transactions(id) on delete cascade,
    skor numeric(4,3) not null check (skor between 0 and 1),
    alasan text not null,
    status text not null default 'baru' check (status in ('baru','ditinjau','valid','salah_positif')),
    reviewed_by uuid references auth.users(id),
    created_at timestamptz not null default now()
);

create table if not exists public.ai_suggestions (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    jenis text not null check (jenis in ('ringkasan','rekomendasi','draf_dokumen','peringatan','tutor')),
    konteks jsonb,
    isi text not null,
    model_info text,
    status text not null default 'pending_review' check (status in ('pending_review','diterima','ditolak')),
    reviewed_by uuid references auth.users(id),
    created_at timestamptz not null default now()
);

create table if not exists public.indicators (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    tahun int not null,
    kode text not null,
    nilai numeric(18,4),
    sumber text,
    created_at timestamptz not null default now(),
    unique (village_id, tahun, kode)
);

create table if not exists public.audit_logs (
    id bigint generated always as identity primary key,
    village_id uuid,
    actor_id uuid,
    aksi text not null,
    entitas text not null,
    entitas_id uuid,
    detail jsonb,
    created_at timestamptz not null default now()
);

create table if not exists public.sync_events (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    device_id text not null,
    local_seq bigint not null,
    entitas text not null,
    payload jsonb not null,
    diterima_at timestamptz not null default now(),
    unique (device_id, local_seq)
);

create table if not exists public.notifications (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    user_id uuid not null references auth.users(id) on delete cascade,
    judul text not null,
    isi text,
    dibaca boolean not null default false,
    created_at timestamptz not null default now()
);

create table if not exists public.consent_records (
    id uuid primary key default gen_random_uuid(),
    resident_id uuid not null references public.residents(id) on delete cascade,
    tujuan text not null,
    diberikan boolean not null,
    versi_kebijakan text not null,
    created_at timestamptz not null default now()
);

create or replace function public.write_audit()
returns trigger language plpgsql security definer set search_path = public as $$
declare
    v_row jsonb := case when tg_op = 'DELETE' then to_jsonb(old) else to_jsonb(new) end;
begin
    insert into public.audit_logs(village_id, actor_id, aksi, entitas, entitas_id, detail)
    values (
        nullif(v_row->>'village_id', '')::uuid,
        auth.uid(),
        tg_op,
        tg_table_name,
        nullif(v_row->>'id', '')::uuid,
        jsonb_build_object('status', v_row->>'status')
    );
    return coalesce(new, old);
end $$;

create trigger trg_audit_transactions after insert or update or delete on public.transactions
for each row execute function public.write_audit();
create trigger trg_audit_approvals after insert on public.approvals
for each row execute function public.write_audit();
create trigger trg_audit_credentials after insert or update on public.credentials
for each row execute function public.write_audit();

create or replace view public.v_budget_realisasi as
select bl.id as budget_line_id, bl.village_id, bl.budget_year_id, bl.kode_rekening, bl.uraian, bl.pagu,
    coalesce(sum(tl.jumlah) filter (where t.status = 'disetujui'), 0) as realisasi,
    bl.pagu - coalesce(sum(tl.jumlah) filter (where t.status = 'disetujui'), 0) as sisa
from public.budget_lines bl
left join public.transaction_lines tl on tl.budget_line_id = bl.id
left join public.transactions t on t.id = tl.transaction_id
group by bl.id;

create or replace view public.v_credential_public as
select c.nomor, c.judul, c.status, c.issued_at, c.revoked_at, v.nama as nama_desa
from public.credentials c join public.villages v on v.id = c.village_id;

alter table public.villages enable row level security;
alter table public.village_members enable row level security;
alter table public.households enable row level security;
alter table public.residents enable row level security;
alter table public.household_members enable row level security;
alter table public.learning_programs enable row level security;
alter table public.competencies enable row level security;
alter table public.courses enable row level security;
alter table public.course_competencies enable row level security;
alter table public.enrollments enable row level security;
alter table public.attendance_records enable row level security;
alter table public.assessments enable row level security;
alter table public.assessment_scores enable row level security;
alter table public.portfolio_items enable row level security;
alter table public.credentials enable row level security;
alter table public.verification_requests enable row level security;
alter table public.budget_years enable row level security;
alter table public.budget_lines enable row level security;
alter table public.vendors enable row level security;
alter table public.transactions enable row level security;
alter table public.transaction_lines enable row level security;
alter table public.transaction_attachments enable row level security;
alter table public.approvals enable row level security;
alter table public.ledger_entries enable row level security;
alter table public.projects enable row level security;
alter table public.evidence enable row level security;
alter table public.citizen_confirmations enable row level security;
alter table public.proposals enable row level security;
alter table public.proposal_supports enable row level security;
alter table public.meetings enable row level security;
alter table public.votes enable row level security;
alter table public.minutes enable row level security;
alter table public.anomaly_rules enable row level security;
alter table public.anomaly_flags enable row level security;
alter table public.ai_suggestions enable row level security;
alter table public.indicators enable row level security;
alter table public.audit_logs enable row level security;
alter table public.sync_events enable row level security;
alter table public.notifications enable row level security;
alter table public.consent_records enable row level security;

create policy villages_select on public.villages for select
    using (public.has_village_role(id, array['admin_desa','kepala_desa','sekretaris_desa','bendahara','verifikator','bpd','kepala_pkbm','tutor','kader','auditor']::public.village_role[]));

create policy transactions_select on public.transactions for select
    using (public.has_village_role(village_id, array['bendahara','verifikator','kepala_desa','bpd','auditor','sekretaris_desa']::public.village_role[]));

create policy transactions_insert on public.transactions for insert
    with check (public.has_village_role(village_id, array['bendahara']::public.village_role[]) and requested_by = auth.uid());

create policy ledger_select on public.ledger_entries for select
    using (public.has_village_role(village_id, array['bendahara','verifikator','kepala_desa','bpd','auditor']::public.village_role[]));

create policy enrollments_select on public.enrollments for select
    using (public.has_village_role(village_id, array['kepala_pkbm','tutor','kader']::public.village_role[])
        or exists (select 1 from public.residents r where r.id = enrollments.resident_id and r.user_id = auth.uid()));

create policy residents_self_select on public.residents for select
    using (user_id = auth.uid() or public.has_village_role(village_id, array['admin_desa','kepala_pkbm','kader']::public.village_role[]));

create policy credentials_select on public.credentials for select
    using (exists (select 1 from public.residents r where r.id = credentials.resident_id and r.user_id = auth.uid())
        or public.has_village_role(village_id, array['kepala_pkbm','admin_desa']::public.village_role[]));

create policy proposals_select on public.proposals for select
    using (public.has_village_role(village_id, array['admin_desa','kepala_desa','sekretaris_desa','bpd','bendahara','verifikator']::public.village_role[])
        or exists (select 1 from public.residents r where r.village_id = proposals.village_id and r.user_id = auth.uid()));

create policy audit_select on public.audit_logs for select
    using (public.has_village_role(village_id, array['auditor','admin_desa']::public.village_role[]));

insert into public.competencies (village_id, kode, nama) values
    (null, 'LIT-01', 'Membaca teks sederhana'),
    (null, 'LIT-02', 'Menulis kalimat sederhana'),
    (null, 'NUM-01', 'Operasi hitung dasar'),
    (null, 'DIG-01', 'Menggunakan ponsel untuk layanan publik'),
    (null, 'FIN-01', 'Mencatat pemasukan dan pengeluaran rumah tangga')
on conflict do nothing;
