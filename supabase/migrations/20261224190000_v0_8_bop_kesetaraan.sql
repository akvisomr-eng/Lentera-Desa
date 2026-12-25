-- v0.8 — BOP Kesetaraan: data penetapan, penyaluran, deteksi, verifikasi desa, dan laporan
-- Rujukan regulasi: Kepmendikdasmen 1/P/2026 (Reguler), 182/2026 (Kinerja), 61/2026 (Afirmasi),
-- Permendikdasmen 8/2026 (tata kelola BOSP: Pasal 17, 56–60), UU 14/2008 (keterbukaan informasi).
-- Sumber angka: lampiran Kepmen per NPSN + portal BOS Salur /rekap/status-pagu (publik, per kabupaten).
--
-- SIFAT MIGRASI: ADITIF. Tidak mengubah tabel v0.1–v0.7.
-- Seluruh berkas berjalan dalam satu transaksi: gagal di titik mana pun = tidak ada perubahan.
--
-- PENTING (batas data, jangan dilanggar di lapisan mana pun):
--   1. Penyaluran per satuan (NPSN) TIDAK terbuka untuk umum. Yang publik hanya agregat kabupaten.
--      Karena itu realisasi per satuan disimpan sebagai `bop_verifikasi_desa` (hasil konfirmasi
--      desa/satuan), bukan dikarang di `bop_satuan`.
--   2. Angka portal BOS Salur pada kolom "Alokasi Kepmen" 4,5–9× lebih besar daripada Kepmen untuk
--      daerah yang sama. `bop_penyaluran` menyimpan DUA basis (portal & kepmen) dan memberikan
--      penanda `basis_berbeda`; rupiah keduanya tidak boleh dijumlahkan.

begin;

-- unaccent dipakai untuk mencocokkan nama wilayah antar dokumen ("KAB. ACEH BARAT"
-- vs "Kabupaten Aceh Barat") tanpa mengubah data aslinya.
create extension if not exists unaccent;

-- =====================================================================
-- 1. ENUM
-- =====================================================================
create type public.bop_scope_level as enum ('nasional','provinsi','kabupaten','kecamatan','desa','warga');
create type public.bop_scope_role as enum ('super_admin','admin_wilayah','pengawas','auditor','operator');
create type public.bop_temuan_status as enum ('terbuka','ditindaklanjuti','selesai','dikesampingkan');
create type public.bop_verifikasi_status as enum ('menunggu','cocok','tidak_cocok','tidak_ditemukan');

-- =====================================================================
-- 2. CAKUPAN KEWENANGAN BERLAPIS (nasional → warga)
--    Satu pengguna boleh punya beberapa cakupan (mis. admin kab + warga desa).
-- =====================================================================
create table public.bop_scope_members (
    id uuid primary key default gen_random_uuid(),
    user_id uuid not null references auth.users(id) on delete cascade,
    level public.bop_scope_level not null,
    provinsi text,
    kabupaten text,
    kecamatan text,
    village_id uuid references public.villages(id) on delete cascade,
    role public.bop_scope_role not null default 'operator',
    active boolean not null default true,
    valid_until timestamptz,
    created_at timestamptz not null default now(),
    constraint bop_scope_lengkap check (
        (level = 'nasional')
        or (level = 'provinsi' and provinsi is not null)
        or (level = 'kabupaten' and kabupaten is not null)
        or (level = 'kecamatan' and kabupaten is not null and kecamatan is not null)
        or (level in ('desa','warga') and village_id is not null)
    )
);
create unique index bop_scope_unik on public.bop_scope_members
    (user_id, level, coalesce(provinsi,''), coalesce(kabupaten,''), coalesce(kecamatan,''), coalesce(village_id, '00000000-0000-0000-0000-000000000000'::uuid));
create index bop_scope_user on public.bop_scope_members (user_id, active);

-- =====================================================================
-- 3. PERIODE, PENETAPAN PER SATUAN, PENYALURAN PER DAERAH, TEMUAN
-- =====================================================================
create table public.bop_periode (
    tahun int not null,
    tahap int not null check (tahap between 1 and 2),
    catatan text,
    mulai date,
    selesai date,
    primary key (tahun, tahap)
);

-- Satu baris = satu NPSN per tahun (Reguler + Kinerja + Afirmasi dijumlahkan).
-- `kecamatan` sengaja nullable: lampiran Kepmen tidak memuat kecamatan. Biarkan kosong
-- sampai dinas/desa mengisi — jangan menebak dari nama satuan.
create table public.bop_satuan (
    id uuid primary key default gen_random_uuid(),
    npsn text not null,
    nama text not null,
    bentuk text,
    provinsi text not null,
    kabupaten text not null,
    kecamatan text,
    village_id uuid references public.villages(id) on delete set null,
    tahun int not null,
    peserta int not null default 0,
    alokasi_reguler bigint not null default 0,
    alokasi_kinerja bigint not null default 0,
    alokasi_afirmasi bigint not null default 0,
    alokasi_total bigint generated always as
        (alokasi_reguler + alokasi_kinerja + alokasi_afirmasi) stored,
    sumber text not null default 'Kepmendikdasmen 1/P/2026; 182/2026; 61/2026',
    created_at timestamptz not null default now(),
    unique (npsn, tahun)
);
create index bop_satuan_wilayah on public.bop_satuan (tahun, provinsi, kabupaten);
create index bop_satuan_kec on public.bop_satuan (provinsi, kabupaten, kecamatan);
create index bop_satuan_village on public.bop_satuan (village_id);

-- Agregat penyaluran yang benar-benar terbit (kabupaten/kota). Dua basis angka disimpan
-- terpisah: `pagu`/`tersalur` = basis portal; `pagu_kepmen` = basis dokumen penetapan.
create table public.bop_penyaluran (
    id uuid primary key default gen_random_uuid(),
    tahun int not null,
    tahap int not null check (tahap between 1 and 2),
    provinsi text not null,
    kabupaten text not null,
    satuan_pagu int not null default 0,       -- jumlah satuan menurut portal
    satuan_terima int not null default 0,     -- satuan yang sudah menerima
    pagu numeric(20,0) not null default 0,    -- basis portal
    tersalur numeric(20,0) not null default 0,
    pagu_kepmen numeric(20,0),                -- basis dokumen penetapan (bila diisi)
    sumber text not null,
    diambil_pada date not null,
    basis_berbeda boolean generated always as
        (case when pagu_kepmen is not null and pagu_kepmen > 0 and pagu > 3 * pagu_kepmen then true else false end) stored,
    created_at timestamptz not null default now(),
    unique (tahun, tahap, provinsi, kabupaten)
);
create index bop_penyaluran_wilayah on public.bop_penyaluran (tahun, provinsi, kabupaten);

-- Temuan pengawasan yang tidak bisa ditampung tabel satuan (mis. penerima Afirmasi
-- yang NPSN-nya tidak tercantum di dokumen).
create table public.bop_temuan (
    id uuid primary key default gen_random_uuid(),
    tahun int not null,
    jenis text not null,
    provinsi text,
    kabupaten text,
    kecamatan text,
    subjek text,
    npsn text,
    nilai bigint,
    keterangan text,
    status public.bop_temuan_status not null default 'terbuka',
    tindak_lanjut text,
    ditangani_oleh uuid references auth.users(id) on delete set null,
    ditangani_pada timestamptz,
    created_at timestamptz not null default now()
);
create index bop_temuan_jenis on public.bop_temuan (tahun, jenis, status);
create index bop_temuan_wilayah on public.bop_temuan (provinsi, kabupaten);

-- Konfirmasi dari desa/satuan: inilah satu-satunya sumber "dana sudah masuk" per satuan.
create table public.bop_verifikasi_desa (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    npsn text not null,
    tahun int not null,
    tahap int check (tahap between 1 and 2),
    peserta_terdaftar int,
    nominal_diterima bigint check (nominal_diterima is null or nominal_diterima >= 0),
    tanggal_terima date,
    status public.bop_verifikasi_status not null default 'menunggu',
    bukti_url text,
    catatan text,
    diperiksa_oleh uuid references auth.users(id) on delete set null,
    created_at timestamptz not null default now(),
    unique (village_id, npsn, tahun, tahap)
);
create index bop_verifikasi_npsn on public.bop_verifikasi_desa (npsn, tahun);
create index bop_verifikasi_desa on public.bop_verifikasi_desa (village_id, tahun);

-- Arsip laporan yang dihasilkan aplikasi (jejak audit: siapa mencetak apa, kapan, hash berkas).
create table public.bop_laporan (
    id uuid primary key default gen_random_uuid(),
    jenis text not null,
    periode text not null,
    level public.bop_scope_level not null,
    wilayah text,
    berkas text,
    hash_sha256 text,
    dibuat_oleh uuid references auth.users(id) on delete set null,
    catatan text,
    created_at timestamptz not null default now()
);
create index bop_laporan_jenis on public.bop_laporan (jenis, periode);

-- =====================================================================
-- 4. HELPER: kunci wilayah & pemeriksaan cakupan
-- =====================================================================
create or replace function public.bop_kunci(p_teks text)
returns text language sql immutable as $$
    select regexp_replace(upper(unaccent(coalesce(p_teks,''))), '[^A-Z0-9]', '', 'g');
$$;

create or replace function public.bop_scope_aktif(p_user uuid default auth.uid())
returns table (level public.bop_scope_level, provinsi text, kabupaten text, kecamatan text,
               village_id uuid, role public.bop_scope_role)
language sql stable security definer set search_path = public as $$
    select m.level, m.provinsi, m.kabupaten, m.kecamatan, m.village_id, m.role
    from public.bop_scope_members m
    where m.user_id = p_user and m.active
      and (m.valid_until is null or m.valid_until > now());
$$;

create or replace function public.bop_level()
returns public.bop_scope_level language sql stable security definer set search_path = public as $$
    select s.level from public.bop_scope_aktif() s
    order by array_position(enum_range(null::public.bop_scope_level), s.level)
    limit 1;
$$;

-- Boleh baca data wilayah (provinsi, kabupaten, kecamatan) ini?
-- Warga & desa hanya melihat agregat daerahnya sendiri (transparansi), bukan satuan lain.
create or replace function public.bop_boleh_baca(p_provinsi text, p_kabupaten text, p_kecamatan text default null)
returns boolean language sql stable security definer set search_path = public as $$
    select exists (
        select 1 from public.bop_scope_aktif() s
        where case s.level
            when 'nasional'  then true
            when 'provinsi'  then public.bop_kunci(s.provinsi) = public.bop_kunci(p_provinsi)
            when 'kabupaten' then public.bop_kunci(s.kabupaten) = public.bop_kunci(p_kabupaten)
            -- baris tingkat kabupaten (p_kecamatan null) tetap boleh dibaca pengawas kecamatan;
            -- baris tingkat kecamatan hanya bila kecamatannya cocok.
            when 'kecamatan' then public.bop_kunci(s.kabupaten) = public.bop_kunci(p_kabupaten)
                                  and (p_kecamatan is null
                                       or public.bop_kunci(s.kecamatan) = public.bop_kunci(p_kecamatan))
            when 'desa'      then public.bop_kunci(s.kabupaten) = public.bop_kunci(p_kabupaten)
            when 'warga'     then public.bop_kunci(s.kabupaten) = public.bop_kunci(p_kabupaten)
        end
    );
$$;

create or replace function public.bop_boleh_verifikasi(p_village uuid)
returns boolean language sql stable security definer set search_path = public as $$
    select public.has_village_role(p_village,
        array['admin_desa','kepala_desa','kader']::public.village_role[])
        or exists (
            select 1 from public.bop_scope_aktif() s
            where s.level in ('nasional','kabupaten','kecamatan')
              and (s.level = 'nasional' or s.kabupaten is not null)
        );
$$;

-- =====================================================================
-- 5. TAMPILAN REKAP BERLAPIS
-- =====================================================================
create or replace view public.v_bop_nasional
with (security_invoker = on) as
select s.tahun,
       count(*)::int                          as jumlah_satuan,
       sum(s.peserta)::bigint                 as jumlah_peserta,
       sum(s.alokasi_reguler)::bigint         as alokasi_reguler,
       sum(s.alokasi_kinerja)::bigint         as alokasi_kinerja,
       sum(s.alokasi_afirmasi)::bigint        as alokasi_afirmasi,
       sum(s.alokasi_total)::bigint           as alokasi_total,
       count(distinct s.provinsi)::int        as jumlah_provinsi,
       count(distinct (s.provinsi, s.kabupaten))::int as jumlah_kabupaten
from public.bop_satuan s
group by s.tahun;

create or replace view public.v_bop_provinsi
with (security_invoker = on) as
select s.tahun, s.provinsi,
       count(*)::int as jumlah_satuan,
       count(distinct s.kabupaten)::int as jumlah_kabupaten,
       sum(s.peserta)::bigint as jumlah_peserta,
       sum(s.alokasi_reguler + s.alokasi_kinerja + s.alokasi_afirmasi)::bigint as alokasi,
       coalesce(p.satuan_pagu, 0) as portal_satuan_pagu,
       coalesce(p.satuan_terima, 0) as portal_satuan_terima,
       coalesce(p.pagu, 0) as portal_pagu,
       coalesce(p.tersalur, 0) as portal_tersalur,
       case when coalesce(p.satuan_pagu,0) > 0
            then round(100.0 * p.satuan_terima / p.satuan_pagu, 2) end as portal_persen_satuan
from public.bop_satuan s
left join (
    select tahun, provinsi, sum(satuan_pagu) satuan_pagu, sum(satuan_terima) satuan_terima,
           sum(pagu) pagu, sum(tersalur) tersalur
    from public.bop_penyaluran group by tahun, provinsi
) p on p.tahun = s.tahun and public.bop_kunci(p.provinsi) = public.bop_kunci(s.provinsi)
group by s.tahun, s.provinsi, p.satuan_pagu, p.satuan_terima, p.pagu, p.tersalur;

create or replace view public.v_bop_kabupaten
with (security_invoker = on) as
select s.tahun, s.provinsi, s.kabupaten,
       count(*)::int as jumlah_satuan,
       sum(s.peserta)::bigint as jumlah_peserta,
       sum(s.alokasi_reguler)::bigint as alokasi_reguler,
       sum(s.alokasi_kinerja)::bigint as alokasi_kinerja,
       sum(s.alokasi_afirmasi)::bigint as alokasi_afirmasi,
       sum(s.alokasi_total)::bigint as alokasi,
       coalesce(p.satuan_pagu, 0) as portal_satuan_pagu,
       coalesce(p.satuan_terima, 0) as portal_satuan_terima,
       coalesce(p.pagu, 0) as portal_pagu,
       coalesce(p.tersalur, 0) as portal_tersalur,
       case when coalesce(p.satuan_pagu,0) > 0
            then round(100.0 * p.satuan_terima / p.satuan_pagu, 2) end as portal_persen_satuan,
       case when coalesce(p.pagu,0) > 0
            then round(100.0 * p.tersalur / p.pagu, 2) end as portal_persen_dana,
       coalesce(p.basis_berbeda, false) as basis_berbeda,
       (coalesce(p.satuan_pagu,0) - coalesce(p.satuan_terima,0)) as satuan_belum_terima
from public.bop_satuan s
left join public.bop_penyaluran p
       on p.tahun = s.tahun
      and public.bop_kunci(p.provinsi) = public.bop_kunci(s.provinsi)
      and public.bop_kunci(p.kabupaten) = public.bop_kunci(s.kabupaten)
group by s.tahun, s.provinsi, s.kabupaten, p.satuan_pagu, p.satuan_terima, p.pagu,
         p.tersalur, p.basis_berbeda;

-- Kecamatan hanya terisi bila `bop_satuan.kecamatan` sudah diisi dinas/desa.
create or replace view public.v_bop_kecamatan
with (security_invoker = on) as
select s.tahun, s.provinsi, s.kabupaten, s.kecamatan,
       count(*)::int as jumlah_satuan,
       sum(s.peserta)::bigint as jumlah_peserta,
       sum(s.alokasi_total)::bigint as alokasi,
       count(v.id)::int as jumlah_verifikasi,
       count(v.id) filter (where v.status = 'cocok')::int as verifikasi_cocok
from public.bop_satuan s
left join public.bop_verifikasi_desa v on v.npsn = s.npsn and v.tahun = s.tahun
where s.kecamatan is not null
group by s.tahun, s.provinsi, s.kabupaten, s.kecamatan;

-- Rekap per desa: konteks wilayah + satuan yang melayani kecamatan itu + hasil verifikasi desa.
create or replace view public.v_bop_desa
with (security_invoker = on) as
select d.id as village_id, d.nama as desa, d.kecamatan, d.kabupaten, d.provinsi,
       coalesce(k.jumlah_satuan, 0) as satuan_di_kecamatan,
       coalesce(k.alokasi, 0) as alokasi_di_kecamatan,
       coalesce(v.satuan_diverifikasi, 0) as satuan_diverifikasi,
       coalesce(v.satuan_cocok, 0) as satuan_cocok,
       coalesce(v.peserta_terdaftar, 0) as peserta_terdaftar,
       coalesce(v.nominal_diterima, 0) as nominal_diterima
from public.villages d
left join public.v_bop_kecamatan k
       on k.kecamatan = d.kecamatan and public.bop_kunci(k.kabupaten) = public.bop_kunci(d.kabupaten)
left join (
    select village_id, count(*)::int satuan_diverifikasi,
           count(*) filter (where status = 'cocok')::int satuan_cocok,
           sum(peserta_terdaftar)::int peserta_terdaftar,
           sum(nominal_diterima)::bigint nominal_diterima
    from public.bop_verifikasi_desa group by village_id
) v on v.village_id = d.id;

-- =====================================================================
-- 6. MESIN DETEKSI (aturan, bukan karangan)
-- =====================================================================
create or replace view public.v_bop_deteksi
with (security_invoker = on) as
select 'daerah_belum_lengkap'::text as jenis,
       'tinggi'::text as bobot,
       p.tahun, p.provinsi, p.kabupaten, null::text as subjek,
       (p.satuan_pagu - p.satuan_terima)::bigint as nilai,
       format('Portal: %s dari %s satuan sudah menerima; %s satuan belum',
              p.satuan_terima, p.satuan_pagu, p.satuan_pagu - p.satuan_terima) as keterangan
from public.bop_penyaluran p
where p.satuan_terima < p.satuan_pagu
union all
select 'afirmasi_tanpa_npsn', 'tinggi', t.tahun, t.provinsi, t.kabupaten,
       coalesce(t.subjek, t.npsn, '(tanpa nama)'), t.nilai, t.keterangan
from public.bop_temuan t
where t.jenis = 'afirmasi_tanpa_npsn' and t.status <> 'selesai'
union all
select 'alokasi_di_atas_ambang', 'sedang', s.tahun, s.provinsi, s.kabupaten, s.nama,
       s.alokasi_total, 'Alokasi per satuan di atas Rp500 juta — perlu uji petik bukti kinerja'
from public.bop_satuan s
where s.alokasi_total > 500000000
union all
select 'alokasi_di_bawah_ambang', 'rendah', s.tahun, s.provinsi, s.kabupaten, s.nama,
       s.alokasi_total, 'Alokasi di bawah Rp50 juta — cek kelayakan jumlah peserta'
from public.bop_satuan s
where s.alokasi_total > 0 and s.alokasi_total < 50000000
union all
select 'rekonsiliasi_basis', 'tinggi', p.tahun, p.provinsi, p.kabupaten, null,
       p.pagu, format('Pagu portal %s vs pagu Kepmen %s (%.1f×) — jangan dijumlahkan',
              to_char(p.pagu, 'FM999G999G999G999G999'), to_char(p.pagu_kepmen, 'FM999G999G999G999G999'),
              p.pagu::numeric / nullif(p.pagu_kepmen, 0))
from public.bop_penyaluran p
where p.basis_berbeda
union all
select 'satuan_tanpa_peserta', 'sedang', s.tahun, s.provinsi, s.kabupaten, s.nama,
       s.alokasi_total, 'Alokasi ada tetapi jumlah peserta tercatat 0'
from public.bop_satuan s
where s.peserta = 0 and s.alokasi_total > 0;

-- =====================================================================
-- 7. RLS
-- =====================================================================
alter table public.bop_scope_members  enable row level security;
alter table public.bop_periode        enable row level security;
alter table public.bop_satuan         enable row level security;
alter table public.bop_penyaluran     enable row level security;
alter table public.bop_temuan         enable row level security;
alter table public.bop_verifikasi_desa enable row level security;
alter table public.bop_laporan        enable row level security;

-- cakupan: pengguna melihat cakupannya sendiri; pengelola nasional melihat semua
create policy bop_scope_baca_diri on public.bop_scope_members for select
    using (user_id = auth.uid()
           or exists (select 1 from public.bop_scope_aktif() s where s.level = 'nasional'));

-- data penetapan & penyaluran: baca sesuai cakupan; tidak ada jalur tulis dari API
create policy bop_satuan_baca on public.bop_satuan for select
    using (public.bop_boleh_baca(provinsi, kabupaten, kecamatan));
create policy bop_penyaluran_baca on public.bop_penyaluran for select
    using (public.bop_boleh_baca(provinsi, kabupaten, null));
create policy bop_periode_baca on public.bop_periode for select using (true);
create policy bop_temuan_baca on public.bop_temuan for select
    using (public.bop_boleh_baca(provinsi, kabupaten, kecamatan));

-- verifikasi desa: staf desa terkait + pengawas wilayah; tulis hanya lewat RPC
create policy bop_verifikasi_baca on public.bop_verifikasi_desa for select
    using (public.has_village_role(village_id,
              array['admin_desa','kepala_desa','kader','auditor','bpd']::public.village_role[])
           or exists (select 1 from public.villages v
                      where v.id = village_id
                        and public.bop_boleh_baca(v.provinsi, v.kabupaten, v.kecamatan)));

create policy bop_laporan_baca on public.bop_laporan for select
    using (dibuat_oleh = auth.uid()
           or exists (select 1 from public.bop_scope_aktif() s
                      where s.level in ('nasional','provinsi','kabupaten')));

-- anon tidak boleh menyentuh tabel ini sama sekali
revoke all on public.bop_satuan, public.bop_penyaluran, public.bop_temuan,
              public.bop_verifikasi_desa, public.bop_laporan, public.bop_scope_members,
              public.bop_periode from anon;
grant select on public.bop_satuan, public.bop_penyaluran, public.bop_temuan,
                public.bop_periode, public.bop_laporan, public.bop_scope_members,
                public.bop_verifikasi_desa to authenticated;
grant select on public.v_bop_nasional, public.v_bop_provinsi, public.v_bop_kabupaten,
                public.v_bop_kecamatan, public.v_bop_desa, public.v_bop_deteksi to authenticated;

-- =====================================================================
-- 8. RPC (satu-satunya jalur tulis)
-- =====================================================================
create or replace function public.bop_temuan_tindak(
    p_id uuid, p_status public.bop_temuan_status, p_tindak_lanjut text default null)
returns public.bop_temuan language plpgsql security definer set search_path = public as $$
declare v_row public.bop_temuan; v_level public.bop_scope_level;
begin
    select * into v_row from public.bop_temuan where id = p_id;
    if not found then raise exception 'temuan tidak ditemukan'; end if;
    v_level := public.bop_level();
    if v_level is null or v_level not in ('nasional','provinsi','kabupaten') then
        raise exception 'hanya pengawas wilayah yang boleh menindaklanjuti temuan';
    end if;
    if not public.bop_boleh_baca(v_row.provinsi, v_row.kabupaten, v_row.kecamatan) then
        raise exception 'temuan di luar cakupan kewenangan';
    end if;
    update public.bop_temuan
       set status = p_status,
           tindak_lanjut = coalesce(nullif(trim(p_tindak_lanjut), ''), tindak_lanjut),
           ditangani_oleh = auth.uid(), ditangani_pada = now()
     where id = p_id
     returning * into v_row;
    return v_row;
end $$;

create or replace function public.bop_verifikasi_desa_catat(
    p_village uuid, p_npsn text, p_tahun int, p_tahap int default null,
    p_peserta int default null, p_nominal bigint default null, p_tanggal date default null,
    p_status public.bop_verifikasi_status default 'cocok',
    p_catatan text default null, p_bukti_url text default null)
returns public.bop_verifikasi_desa language plpgsql security definer set search_path = public as $$
declare v_row public.bop_verifikasi_desa; v_ada boolean; v_kab text;
begin
    if not public.bop_boleh_verifikasi(p_village) then
        raise exception 'tidak berhak mencatat verifikasi untuk desa ini';
    end if;
    select exists(select 1 from public.bop_satuan s where s.npsn = p_npsn and s.tahun = p_tahun),
           (select kabupaten from public.bop_satuan s where s.npsn = p_npsn and s.tahun = p_tahun limit 1)
      into v_ada, v_kab;
    if not v_ada then
        raise exception 'NPSN % tidak tercantum sebagai penerima tahun %', p_npsn, p_tahun;
    end if;
    if p_nominal is not null and p_nominal > 0 and p_status = 'cocok' and p_tahap is null then
        raise exception 'verifikasi bernominal wajib menyebut tahap (1 atau 2)';
    end if;
    insert into public.bop_verifikasi_desa
        (village_id, npsn, tahun, tahap, peserta_terdaftar, nominal_diterima, tanggal_terima,
         status, catatan, bukti_url, diperiksa_oleh)
    values (p_village, p_npsn, p_tahun, p_tahap, p_peserta, p_nominal, p_tanggal,
            p_status, nullif(trim(p_catatan), ''), p_bukti_url, auth.uid())
    on conflict (village_id, npsn, tahun, tahap) do update
        set peserta_terdaftar = coalesce(excluded.peserta_terdaftar, public.bop_verifikasi_desa.peserta_terdaftar),
            nominal_diterima  = coalesce(excluded.nominal_diterima, public.bop_verifikasi_desa.nominal_diterima),
            tanggal_terima    = coalesce(excluded.tanggal_terima, public.bop_verifikasi_desa.tanggal_terima),
            status            = excluded.status,
            catatan           = coalesce(excluded.catatan, public.bop_verifikasi_desa.catatan),
            bukti_url         = coalesce(excluded.bukti_url, public.bop_verifikasi_desa.bukti_url),
            diperiksa_oleh    = auth.uid()
    returning * into v_row;
    return v_row;
end $$;

create or replace function public.bop_laporan_catat(
    p_jenis text, p_periode text, p_level public.bop_scope_level, p_wilayah text default null,
    p_berkas text default null, p_hash text default null, p_catatan text default null)
returns public.bop_laporan language plpgsql security definer set search_path = public as $$
declare v_row public.bop_laporan;
begin
    if public.bop_level() is null then
        raise exception 'pengguna tidak punya cakupan BOP';
    end if;
    insert into public.bop_laporan (jenis, periode, level, wilayah, berkas, hash_sha256, dibuat_oleh, catatan)
    values (p_jenis, p_periode, p_level, p_wilayah, p_berkas, p_hash, auth.uid(), p_catatan)
    returning * into v_row;
    return v_row;
end $$;

-- Rekap siap-pakai untuk dasbor (dipakai Edge Function / aplikasi).
create or replace function public.bop_rekap(p_tahun int default null)
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare v_tahun int := coalesce(p_tahun, extract(year from now())::int); v_hasil jsonb;
begin
    select jsonb_build_object(
        'tahun', v_tahun,
        'level', public.bop_level(),
        'nasional', (select to_jsonb(n) from public.v_bop_nasional n where n.tahun = v_tahun),
        'deteksi', coalesce((select jsonb_agg(to_jsonb(d))
                             from public.v_bop_deteksi d
                             where d.tahun = v_tahun
                               and public.bop_boleh_baca(d.provinsi, d.kabupaten, null)), '[]'::jsonb),
        'kabupaten', coalesce((select jsonb_agg(to_jsonb(k) order by k.alokasi desc)
                               from public.v_bop_kabupaten k
                               where k.tahun = v_tahun
                                 and public.bop_boleh_baca(k.provinsi, k.kabupaten, null)), '[]'::jsonb)
    ) into v_hasil;
    return v_hasil;
end $$;

grant execute on function public.bop_temuan_tindak(uuid, public.bop_temuan_status, text) to authenticated;
grant execute on function public.bop_verifikasi_desa_catat(uuid, text, int, int, int, bigint, date,
        public.bop_verifikasi_status, text, text) to authenticated;
grant execute on function public.bop_laporan_catat(text, text, public.bop_scope_level, text, text, text, text) to authenticated;
grant execute on function public.bop_rekap(int) to authenticated;

-- =====================================================================
-- 9. JEJAK AUDIT
-- =====================================================================
create trigger trg_audit_bop_temuan after insert or update on public.bop_temuan
for each row execute function public.write_audit();
create trigger trg_audit_bop_verifikasi after insert or update on public.bop_verifikasi_desa
for each row execute function public.write_audit();
create trigger trg_audit_bop_laporan after insert on public.bop_laporan
for each row execute function public.write_audit();

commit;
