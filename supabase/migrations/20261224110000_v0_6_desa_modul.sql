-- Lentera Desa — v0.6: modul tata kelola desa setara enterprise
-- Perangkat desa, aset & pemeliharaan, surat masuk/keluar bernomor, pengaduan warga
-- dengan alur tanggapan, serta perencanaan pembangunan (RPJM/RKP).

-- ------------------------------------------------------------
-- Perangkat desa (termasuk yang tidak memakai akun aplikasi)
-- ------------------------------------------------------------
create table if not exists public.village_officials (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    nama text not null,
    jabatan text not null,
    nipd text,
    mulai date,
    selesai date,
    aktif boolean not null default true,
    created_at timestamptz not null default now(),
    unique (village_id, nipd)
);

-- ------------------------------------------------------------
-- Aset desa
-- ------------------------------------------------------------
create table if not exists public.assets (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    kode text not null,
    nama text not null,
    kategori text not null check (kategori in ('tanah','bangunan','peralatan','kendaraan','jaringan','lainnya')),
    tahun_perolehan int check (tahun_perolehan between 1900 and 2100),
    nilai_perolehan numeric(18,2) not null default 0 check (nilai_perolehan >= 0),
    kondisi text not null default 'baik' check (kondisi in ('baik','rusak_ringan','rusak_berat')),
    status text not null default 'aktif' check (status in ('aktif','dipinjamkan','dihapusbukukan')),
    lokasi geography(point,4326),
    penanggung_jawab uuid references auth.users(id) on delete set null,
    created_at timestamptz not null default now(),
    unique (village_id, kode)
);

create table if not exists public.asset_logs (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    asset_id uuid not null references public.assets(id) on delete cascade,
    jenis text not null check (jenis in ('perawatan','mutasi','penghapusan','pemanfaatan')),
    tanggal date not null default current_date,
    biaya numeric(18,2) not null default 0 check (biaya >= 0),
    catatan text,
    oleh uuid references auth.users(id) on delete set null,
    created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- Surat masuk / keluar / keterangan
-- ------------------------------------------------------------
create table if not exists public.letters (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    jenis text not null default 'keterangan' check (jenis in ('masuk','keluar','keterangan')),
    nomor text,
    tanggal date not null default current_date,
    perihal text not null,
    pengirim text,
    penerima text,
    pemohon_id uuid references public.residents(id) on delete set null,
    isi text,
    status text not null default 'draf' check (status in ('draf','terbit','selesai','ditolak')),
    created_by uuid references auth.users(id) on delete set null,
    created_at timestamptz not null default now(),
    unique (village_id, nomor)
);

-- ------------------------------------------------------------
-- Pengaduan warga
-- ------------------------------------------------------------
create table if not exists public.complaints (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    resident_id uuid references public.residents(id) on delete set null,
    kategori text not null default 'layanan' check (kategori in ('layanan','infrastruktur','keuangan','pkbm','lainnya')),
    isi text not null,
    anonim boolean not null default false,
    status text not null default 'baru' check (status in ('baru','diproses','selesai','ditolak')),
    tanggapan text,
    ditangani_oleh uuid references auth.users(id) on delete set null,
    ditanggapi_pada timestamptz,
    created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- Perencanaan pembangunan (RPJM/RKP)
-- ------------------------------------------------------------
create table if not exists public.plan_items (
    id uuid primary key default gen_random_uuid(),
    village_id uuid not null references public.villages(id) on delete cascade,
    tahun int not null check (tahun between 2000 and 2100),
    bidang text not null,
    kegiatan text not null,
    pagu_indikatif numeric(18,2) not null default 0 check (pagu_indikatif >= 0),
    prioritas int not null default 3 check (prioritas between 1 and 5),
    status text not null default 'usulan' check (status in ('usulan','disetujui','dikerjakan','selesai','batal')),
    sumber text,
    created_at timestamptz not null default now()
);

-- ------------------------------------------------------------
-- RLS
-- ------------------------------------------------------------
alter table public.village_officials enable row level security;
alter table public.assets enable row level security;
alter table public.asset_logs enable row level security;
alter table public.letters enable row level security;
alter table public.complaints enable row level security;
alter table public.plan_items enable row level security;

create policy village_officials_select on public.village_officials for select
    using (public.can_access_village(village_id));
create policy village_officials_write on public.village_officials for all
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

-- aset: transparan untuk warga desa, dikelola sekretaris/admin
create policy assets_select on public.assets for select
    using (public.can_access_village(village_id));
create policy assets_write on public.assets for all
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

create policy asset_logs_select on public.asset_logs for select
    using (public.can_access_village(village_id));
create policy asset_logs_write on public.asset_logs for all
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));

-- surat: staf tata usaha + pihak yang mengajukan
create policy letters_select on public.letters for select
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa','bpd','auditor']::public.village_role[])
        or exists (select 1 from public.residents r
                   where r.id = letters.pemohon_id and r.user_id = auth.uid()));
create policy letters_insert on public.letters for insert
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa']::public.village_role[]));
create policy letters_update on public.letters for update
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa']::public.village_role[]));

-- pengaduan: pelapor melihat miliknya, staf melihat yang relevan; tanggapan lewat RPC
create policy complaints_select on public.complaints for select
    using (public.is_my_resident(resident_id)
        or public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa','bpd','auditor']::public.village_role[]));
create policy complaints_insert on public.complaints for insert
    with check (resident_id is null or public.is_my_resident(resident_id)
        or public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kader']::public.village_role[]));

create policy plan_items_select on public.plan_items for select
    using (public.can_access_village(village_id));
create policy plan_items_write on public.plan_items for all
    using (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa']::public.village_role[]))
    with check (public.has_village_role(village_id, array['admin_desa','sekretaris_desa','kepala_desa']::public.village_role[]));

-- ------------------------------------------------------------
-- RPC: penomoran surat (satu-satunya jalan menerbitkan nomor)
-- ------------------------------------------------------------
create or replace function public.letter_issue(p_letter_id uuid)
returns public.letters
language plpgsql security definer set search_path = public as $$
declare
    v_l public.letters;
    v_seq int;
begin
    select * into v_l from public.letters l where l.id = p_letter_id;
    if not found then
        raise exception 'Surat tidak ditemukan' using errcode = 'P0002';
    end if;
    if not public.has_village_role(v_l.village_id,
            array['admin_desa','sekretaris_desa']::public.village_role[]) then
        raise exception 'Hanya sekretaris atau admin desa yang boleh menerbitkan nomor surat' using errcode = '42501';
    end if;
    if v_l.status <> 'draf' then
        raise exception 'Surat berstatus % tidak bisa diterbitkan lagi', v_l.status using errcode = '55000';
    end if;

    perform pg_advisory_xact_lock(hashtext('lentera_nomor_surat_' || v_l.village_id::text));
    select count(*) + 1 into v_seq from public.letters l
    where l.village_id = v_l.village_id and l.nomor is not null
      and l.nomor like '%/' || to_char(now(), 'YYYY');

    update public.letters
       set nomor = coalesce(nullif(upper(left(v_l.jenis, 1)), ''), 'X') || '-'
                   || lpad(v_seq::text, 3, '0') || '/' || to_char(now(), 'YYYY'),
           status = 'terbit'
     where id = p_letter_id
    returning * into v_l;

    return v_l;
end $$;

-- ------------------------------------------------------------
-- RPC: tanggapi pengaduan
-- ------------------------------------------------------------
create or replace function public.complaint_respond(
    p_complaint_id uuid,
    p_tanggapan text,
    p_status text default 'selesai'
)
returns public.complaints
language plpgsql security definer set search_path = public as $$
declare
    v_c public.complaints;
begin
    select * into v_c from public.complaints c where c.id = p_complaint_id;
    if not found then
        raise exception 'Pengaduan tidak ditemukan' using errcode = 'P0002';
    end if;
    if not public.has_village_role(v_c.village_id,
            array['admin_desa','sekretaris_desa','kepala_desa']::public.village_role[]) then
        raise exception 'Hanya staf berwenang yang boleh menanggapi' using errcode = '42501';
    end if;
    if p_status not in ('diproses','selesai','ditolak') then
        raise exception 'Status tanggapan harus diproses, selesai, atau ditolak' using errcode = '22023';
    end if;
    if p_status = 'ditolak' and length(trim(coalesce(p_tanggapan,''))) < 10 then
        raise exception 'Penolakan wajib disertai alasan (min. 10 karakter)' using errcode = '22023';
    end if;

    update public.complaints
       set tanggapan = trim(coalesce(p_tanggapan, '')),
           status = p_status,
           ditangani_oleh = auth.uid(),
           ditanggapi_pada = now()
     where id = p_complaint_id
    returning * into v_c;

    return v_c;
end $$;

-- ------------------------------------------------------------
-- RPC: hapus buku aset (tidak ada DELETE; aset pensiun dengan jejak)
-- ------------------------------------------------------------
create or replace function public.asset_dispose(p_asset_id uuid, p_alasan text)
returns public.assets
language plpgsql security definer set search_path = public as $$
declare
    v_a public.assets;
begin
    select * into v_a from public.assets a where a.id = p_asset_id;
    if not found then
        raise exception 'Aset tidak ditemukan' using errcode = 'P0002';
    end if;
    if not public.has_village_role(v_a.village_id,
            array['admin_desa','sekretaris_desa']::public.village_role[]) then
        raise exception 'Hanya sekretaris atau admin desa yang boleh menghapusbukukan aset' using errcode = '42501';
    end if;
    if length(trim(coalesce(p_alasan,''))) < 5 then
        raise exception 'Alasan penghapusan wajib diisi (min. 5 karakter)' using errcode = '22023';
    end if;
    if v_a.status = 'dihapusbukukan' then
        raise exception 'Aset ini sudah dihapusbukukan' using errcode = '55000';
    end if;

    update public.assets set status = 'dihapusbukukan' where id = p_asset_id returning * into v_a;

    insert into public.asset_logs (village_id, asset_id, jenis, catatan, oleh)
    values (v_a.village_id, p_asset_id, 'penghapusan', trim(p_alasan), auth.uid());

    return v_a;
end $$;

-- ------------------------------------------------------------
-- Ringkasan aset untuk dasbor
-- ------------------------------------------------------------
create or replace view public.v_asset_summary as
select village_id,
       kategori,
       count(*) as jumlah,
       count(*) filter (where status = 'aktif') as jumlah_aktif,
       sum(nilai_perolehan) as nilai_perolehan,
       count(*) filter (where kondisi <> 'baik') as perlu_perhatian
from public.assets
group by village_id, kategori;

grant execute on function public.letter_issue(uuid) to authenticated;
grant execute on function public.complaint_respond(uuid, text, text) to authenticated;
grant execute on function public.asset_dispose(uuid, text) to authenticated;
