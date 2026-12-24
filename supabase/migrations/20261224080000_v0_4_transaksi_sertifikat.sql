-- Lentera Desa — v0.4
-- 1. Transaksi hanya bisa diubah lewat RPC, sehingga invarian yang tidak bisa
--    diungkapkan RLS (jumlah rincian = nilai, batas pagu, urutan status) ditegakkan server.
-- 2. Penerbitan dan pencabutan sertifikat lewat RPC, nomor dijamin unik.
-- Setelah migrasi ini tidak ada lagi jalur tulis langsung ke transactions,
-- transaction_lines, dan credentials.

-- ============================================================
-- 0. Kolom catatan status (alasan batal / alasan lebih pagu tidak lagi ditumpuk)
-- ============================================================
alter table public.transactions add column if not exists catatan_status text;

-- ============================================================
-- 1. Transaksi
-- ============================================================

-- Buat draf. Desa diturunkan dari tahun anggaran, bukan dari kiriman klien.
create or replace function public.transaction_create_draft(
    p_budget_year_id uuid,
    p_nomor_dokumen text,
    p_uraian text,
    p_nilai numeric,
    p_tanggal date default current_date,
    p_vendor_id uuid default null,
    p_alasan_lebih_pagu text default null
)
returns uuid
language plpgsql security definer set search_path = public as $$
declare
    v_village uuid;
    v_id uuid;
begin
    if auth.uid() is null then
        raise exception 'Harus login' using errcode = '28000';
    end if;

    select by.village_id into v_village from public.budget_years by where by.id = p_budget_year_id;
    if v_village is null then
        raise exception 'Tahun anggaran tidak ditemukan' using errcode = 'P0002';
    end if;
    if not public.has_village_role(v_village, array['bendahara']::public.village_role[]) then
        raise exception 'Hanya bendahara desa ini yang boleh membuat transaksi' using errcode = '42501';
    end if;

    if p_nilai is null or p_nilai <= 0 then
        raise exception 'Nilai transaksi harus lebih dari nol' using errcode = '22023';
    end if;
    if p_nomor_dokumen is null or length(trim(p_nomor_dokumen)) = 0 then
        raise exception 'Nomor dokumen wajib diisi' using errcode = '22023';
    end if;
    if p_uraian is null or length(trim(p_uraian)) < 3 then
        raise exception 'Uraian wajib diisi' using errcode = '22023';
    end if;
    if p_vendor_id is not null and not exists (
        select 1 from public.vendors v where v.id = p_vendor_id and v.village_id = v_village
    ) then
        raise exception 'Vendor bukan milik desa ini' using errcode = '42501';
    end if;

    insert into public.transactions
        (village_id, budget_year_id, nomor_dokumen, tanggal, vendor_id, uraian, nilai,
         status, requested_by, alasan_lebih_pagu)
    values (v_village, p_budget_year_id, trim(p_nomor_dokumen), coalesce(p_tanggal, current_date),
            p_vendor_id, trim(p_uraian), p_nilai, 'draf', auth.uid(), nullif(trim(p_alasan_lebih_pagu), ''))
    returning id into v_id;

    return v_id;
exception
    when unique_violation then
        raise exception 'Nomor dokumen % sudah dipakai di desa ini', p_nomor_dokumen using errcode = '23505';
end $$;

-- Ganti seluruh rincian anggaran sebuah draf. Ditolak bila transaksi bukan draf milik pemanggil.
create or replace function public.transaction_set_lines(p_transaction_id uuid, p_lines jsonb)
returns int
language plpgsql security definer set search_path = public as $$
declare
    v_tx public.transactions;
    v_n int := 0;
    v_baris jsonb;
    v_bl_id uuid;
    v_jumlah numeric;
begin
    select * into v_tx from public.transactions t where t.id = p_transaction_id;
    if not found then
        raise exception 'Transaksi tidak ditemukan' using errcode = 'P0002';
    end if;
    if v_tx.requested_by <> auth.uid() or v_tx.status <> 'draf' then
        raise exception 'Rincian hanya bisa diubah oleh pemohon selama berstatus draf' using errcode = '42501';
    end if;
    if p_lines is null or jsonb_typeof(p_lines) <> 'array' or jsonb_array_length(p_lines) = 0 then
        raise exception 'Rincian anggaran wajib diisi' using errcode = '22023';
    end if;

    delete from public.transaction_lines where transaction_id = p_transaction_id;

    for v_baris in select * from jsonb_array_elements(p_lines) loop
        v_bl_id := (v_baris ->> 'budget_line_id')::uuid;
        v_jumlah := (v_baris ->> 'jumlah')::numeric;
        if v_jumlah is null or v_jumlah <= 0 then
            raise exception 'Jumlah rincian harus lebih dari nol' using errcode = '22023';
        end if;
        if not exists (
            select 1 from public.budget_lines bl
            where bl.id = v_bl_id
              and bl.village_id = v_tx.village_id
              and bl.budget_year_id = v_tx.budget_year_id
        ) then
            raise exception 'Mata anggaran % bukan milik desa/tahun anggaran transaksi ini', v_bl_id
                using errcode = '42501';
        end if;

        insert into public.transaction_lines (transaction_id, budget_line_id, jumlah)
        values (p_transaction_id, v_bl_id, v_jumlah);
        v_n := v_n + 1;
    end loop;

    return v_n;
end $$;

-- Ajukan untuk verifikasi. Menegakkan dua invarian: jumlah rincian = nilai, dan batas pagu.
create or replace function public.transaction_submit(p_transaction_id uuid)
returns public.tx_status
language plpgsql security definer set search_path = public as $$
declare
    v_tx public.transactions;
    v_total numeric;
    v_baris int;
    v_lebih text;
begin
    select * into v_tx from public.transactions t where t.id = p_transaction_id;
    if not found then
        raise exception 'Transaksi tidak ditemukan' using errcode = 'P0002';
    end if;
    if v_tx.requested_by <> auth.uid() then
        raise exception 'Hanya pemohon yang boleh mengajukan transaksi ini' using errcode = '42501';
    end if;
    if v_tx.status <> 'draf' then
        raise exception 'Transaksi berstatus %, hanya draf yang bisa diajukan', v_tx.status
            using errcode = '55000';
    end if;

    select coalesce(sum(tl.jumlah), 0), count(*) into v_total, v_baris
    from public.transaction_lines tl where tl.transaction_id = p_transaction_id;

    if v_baris = 0 then
        raise exception 'Transaksi belum punya rincian anggaran' using errcode = '55000';
    end if;
    if v_total <> v_tx.nilai then
        raise exception 'Total rincian (%) tidak sama dengan nilai transaksi (%)', v_total, v_tx.nilai
            using errcode = '55000';
    end if;

    select string_agg(bl.kode_rekening, ', ' order by bl.kode_rekening) into v_lebih
    from public.transaction_lines tl
    join public.budget_lines bl on bl.id = tl.budget_line_id
    where tl.transaction_id = p_transaction_id
      and tl.jumlah > bl.pagu - coalesce((
            select sum(tl2.jumlah)
            from public.transaction_lines tl2
            join public.transactions t2 on t2.id = tl2.transaction_id
            where tl2.budget_line_id = bl.id and t2.status = 'disetujui'), 0);

    if v_lebih is not null
       and (v_tx.alasan_lebih_pagu is null or length(trim(v_tx.alasan_lebih_pagu)) < 10) then
        raise exception 'Melebihi sisa pagu pada rekening %. Isi alasan lebih pagu (min. 10 karakter).', v_lebih
            using errcode = '55000';
    end if;

    update public.transactions set status = 'diajukan' where id = p_transaction_id;
    return 'diajukan'::public.tx_status;
end $$;

-- Keputusan verifikator/kepala desa. Pemisahan tugas dijaga di sini dan di trigger.
create or replace function public.transaction_decide(
    p_transaction_id uuid,
    p_keputusan text,
    p_catatan text default null
)
returns public.tx_status
language plpgsql security definer set search_path = public as $$
declare
    v_tx public.transactions;
    v_status public.tx_status;
begin
    if p_keputusan not in ('setuju', 'tolak', 'minta_bukti') then
        raise exception 'Keputusan harus setuju, tolak, atau minta_bukti' using errcode = '22023';
    end if;

    select * into v_tx from public.transactions t where t.id = p_transaction_id;
    if not found then
        raise exception 'Transaksi tidak ditemukan' using errcode = 'P0002';
    end if;

    if not public.has_village_role(v_tx.village_id,
            array['verifikator','kepala_desa']::public.village_role[]) then
        raise exception 'Hanya verifikator atau kepala desa yang boleh memutuskan' using errcode = '42501';
    end if;
    if v_tx.requested_by = auth.uid() then
        raise exception 'Pemohon tidak boleh menyetujui transaksi sendiri' using errcode = '42501';
    end if;
    if v_tx.status <> 'diajukan' then
        raise exception 'Transaksi berstatus %, bukan diajukan', v_tx.status using errcode = '55000';
    end if;
    if p_keputusan = 'tolak' and (p_catatan is null or length(trim(p_catatan)) < 5) then
        raise exception 'Penolakan wajib disertai catatan (min. 5 karakter)' using errcode = '22023';
    end if;

    insert into public.approvals (transaction_id, approver_id, keputusan, catatan)
    values (p_transaction_id, auth.uid(), p_keputusan, nullif(trim(p_catatan), ''));

    v_status := case p_keputusan
                    when 'setuju' then 'disetujui'
                    when 'tolak' then 'ditolak'
                    else 'diajukan'
                end::public.tx_status;

    if v_status <> v_tx.status then
        update public.transactions set status = v_status where id = p_transaction_id;
    end if;
    return v_status;
end $$;

-- Pembatalan menggantikan penghapusan.
create or replace function public.transaction_cancel(p_transaction_id uuid, p_alasan text)
returns void
language plpgsql security definer set search_path = public as $$
declare
    v_tx public.transactions;
begin
    select * into v_tx from public.transactions t where t.id = p_transaction_id;
    if not found then
        raise exception 'Transaksi tidak ditemukan' using errcode = 'P0002';
    end if;
    if p_alasan is null or length(trim(p_alasan)) < 5 then
        raise exception 'Alasan pembatalan wajib diisi (min. 5 karakter)' using errcode = '22023';
    end if;
    if not (v_tx.requested_by = auth.uid()
            or public.has_village_role(v_tx.village_id, array['admin_desa']::public.village_role[])) then
        raise exception 'Hanya pemohon atau admin desa yang boleh membatalkan' using errcode = '42501';
    end if;
    if v_tx.status not in ('draf', 'diajukan') then
        raise exception 'Transaksi berstatus % tidak bisa dibatalkan', v_tx.status using errcode = '55000';
    end if;
    if exists (select 1 from public.ledger_entries l where l.transaction_id = p_transaction_id) then
        raise exception 'Transaksi sudah masuk buku besar; gunakan jurnal pembalik' using errcode = '55000';
    end if;

    update public.transactions
       set status = 'dibatalkan',
           catatan_status = 'Batal: ' || trim(p_alasan)
     where id = p_transaction_id;
end $$;

-- Setelah RPC di atas, tidak ada lagi jalur tulis langsung.
drop policy if exists transactions_update on public.transactions;
drop policy if exists transaction_lines_insert on public.transaction_lines;
drop policy if exists transaction_lines_update on public.transaction_lines;
drop policy if exists transaction_lines_delete on public.transaction_lines;

-- ============================================================
-- 2. Sertifikat
-- ============================================================

create or replace function public.issue_credential(
    p_enrollment_id uuid,
    p_judul text default null
)
returns public.credentials
language plpgsql security definer set search_path = public as $$
declare
    v_e record;
    v_nomor text;
    v_seq int;
    v_hasil public.credentials;
    v_kompetensi jsonb;
begin
    if auth.uid() is null then
        raise exception 'Harus login' using errcode = '28000';
    end if;

    select e.*, r.nama as nama_warga into v_e
    from public.enrollments e
    join public.residents r on r.id = e.resident_id
    where e.id = p_enrollment_id;

    if not found then
        raise exception 'Pendaftaran kelas tidak ditemukan' using errcode = 'P0002';
    end if;
    if not public.has_village_role(v_e.village_id,
            array['kepala_pkbm','admin_desa']::public.village_role[]) then
        raise exception 'Hanya kepala PKBM atau admin desa yang boleh menerbitkan sertifikat' using errcode = '42501';
    end if;
    if v_e.status <> 'lulus' then
        raise exception 'Peserta belum berstatus lulus (status sekarang: %)', v_e.status using errcode = '55000';
    end if;
    if exists (select 1 from public.credentials c
               where c.enrollment_id = p_enrollment_id and c.status = 'aktif') then
        raise exception 'Sertifikat aktif untuk pendaftaran ini sudah ada' using errcode = '23505';
    end if;

    -- nomor unik: LD/<tahun>/<urut>, dilindungi kunci agar dua penerbitan tidak bertabrakan
    perform pg_advisory_xact_lock(hashtext('lentera_nomor_sertifikat'));
    select count(*) + 1 into v_seq
    from public.credentials c
    where c.nomor like 'LD/' || to_char(now(), 'YYYY') || '/%';
    v_nomor := 'LD/' || to_char(now(), 'YYYY') || '/' || lpad(v_seq::text, 4, '0');

    select coalesce(jsonb_agg(jsonb_build_object('kode', c.kode, 'nama', c.nama) order by c.kode), '[]'::jsonb)
    into v_kompetensi
    from (
        select distinct comp.kode, comp.nama
        from public.assessments a
        join public.assessment_scores s on s.assessment_id = a.id
        join public.competencies comp on comp.id = s.competency_id
        where a.enrollment_id = p_enrollment_id and s.skor >= 70
    ) c;

    insert into public.credentials
        (village_id, resident_id, enrollment_id, nomor, judul, status, issued_by, payload_json)
    values (v_e.village_id, v_e.resident_id, p_enrollment_id, v_nomor,
            coalesce(nullif(trim(p_judul), ''), 'Sertifikat kompetensi'),
            'aktif', auth.uid(),
            jsonb_build_object(
                'enrollment_id', p_enrollment_id,
                'kompetensi', v_kompetensi,
                'nama_warga', v_e.nama_warga,
                'diterbitkan_pada', now(),
                'versi', 1
            ))
    returning * into v_hasil;

    return v_hasil;
end $$;

create or replace function public.revoke_credential(p_credential_id uuid, p_alasan text)
returns public.credentials
language plpgsql security definer set search_path = public as $$
declare
    v_c public.credentials;
begin
    select * into v_c from public.credentials c where c.id = p_credential_id;
    if not found then
        raise exception 'Sertifikat tidak ditemukan' using errcode = 'P0002';
    end if;
    if not public.has_village_role(v_c.village_id,
            array['kepala_pkbm','admin_desa']::public.village_role[]) then
        raise exception 'Hanya kepala PKBM atau admin desa yang boleh mencabut sertifikat' using errcode = '42501';
    end if;
    if p_alasan is null or length(trim(p_alasan)) < 5 then
        raise exception 'Alasan pencabutan wajib diisi (min. 5 karakter)' using errcode = '22023';
    end if;
    if v_c.status = 'dicabut' then
        raise exception 'Sertifikat ini sudah dicabut' using errcode = '55000';
    end if;

    update public.credentials
       set status = 'dicabut', revoked_at = now(), revoke_reason = trim(p_alasan)
     where id = p_credential_id
    returning * into v_c;

    return v_c;
end $$;

drop policy if exists credentials_insert on public.credentials;
drop policy if exists credentials_update on public.credentials;

-- ============================================================
-- 3. Hak eksekusi
-- ============================================================
grant execute on function public.transaction_create_draft(uuid, text, text, numeric, date, uuid, text) to authenticated;
grant execute on function public.transaction_set_lines(uuid, jsonb) to authenticated;
grant execute on function public.transaction_submit(uuid) to authenticated;
grant execute on function public.transaction_decide(uuid, text, text) to authenticated;
grant execute on function public.transaction_cancel(uuid, text) to authenticated;
grant execute on function public.issue_credential(uuid, text) to authenticated;
grant execute on function public.revoke_credential(uuid, text) to authenticated;
