-- Lentera Desa — v0.3
-- 1. Jalur posting jurnal (security definer) + jurnal pembalik.
-- 2. RPC warga: perbarui kontak sendiri tanpa bisa mengubah NIK.
-- 3. Verifikasi sertifikat publik dengan pembatasan laju.
-- Semua menutup celah yang tercatat di docs/rls-matrix.md.

-- ============================================================
-- 0. Skema privat untuk kunci PII dan log verifikasi
-- ============================================================
create schema if not exists private;
revoke all on schema private from public;
do $$ begin
    execute 'revoke all on schema private from anon, authenticated';
exception when undefined_object then null; end $$;

create table if not exists private.pii_key (
    id int primary key default 1 check (id = 1),
    kunci text not null,
    dibuat_at timestamptz not null default now()
);

insert into private.pii_key (id, kunci)
select 1, encode(extensions.gen_random_bytes(32), 'hex')
where not exists (select 1 from private.pii_key);

create or replace function private.pii_secret()
returns text language sql stable security definer set search_path = private as $$
    select kunci from private.pii_key where id = 1;
$$;

-- Log percobaan verifikasi (termasuk yang gagal), dipakai untuk pembatasan laju.
create table if not exists private.verification_log (
    id bigint generated always as identity primary key,
    ip_hash text,
    nomor text not null,
    hasil text not null,
    pada timestamptz not null default now()
);
create index if not exists verification_log_ip_waktu on private.verification_log (ip_hash, pada desc);

-- ============================================================
-- 1. Posting jurnal buku besar
-- ============================================================
-- Aturan:
--   * hanya transaksi berstatus 'disetujui' dan punya persetujuan 'setuju';
--   * satu transaksi hanya diposting sekali (idempoten, ditolak bila diulang);
--   * jurnal berpasangan: debit per mata anggaran, kredit ke kas;
--   * total debit harus sama dengan total kredit;
--   * tidak ada UPDATE/DELETE — koreksi lewat jurnal pembalik.
create or replace function public.post_ledger_entry(
    p_transaction_id uuid,
    p_kode_kas text default '1.1.02'
)
returns setof public.ledger_entries
language plpgsql security definer set search_path = public as $$
declare
    v_tx public.transactions;
    v_tahun int;
    v_debit numeric(18,2);
    v_baris int;
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk memposting jurnal' using errcode = '28000';
    end if;

    select * into v_tx from public.transactions t where t.id = p_transaction_id;
    if not found then
        raise exception 'Transaksi % tidak ditemukan', p_transaction_id using errcode = 'P0002';
    end if;

    if not public.has_village_role(v_tx.village_id,
            array['bendahara','sekretaris_desa','admin_desa']::public.village_role[]) then
        raise exception 'Peran Anda tidak berwenang memposting jurnal desa ini' using errcode = '42501';
    end if;

    if v_tx.status <> 'disetujui' then
        raise exception 'Transaksi berstatus %, harus disetujui dulu', v_tx.status using errcode = '55000';
    end if;

    if not exists (select 1 from public.approvals a
                   where a.transaction_id = v_tx.id and a.keputusan = 'setuju') then
        raise exception 'Belum ada persetujuan atas transaksi ini' using errcode = '55000';
    end if;

    if exists (select 1 from public.ledger_entries l
               where l.transaction_id = v_tx.id and l.reversal_of is null) then
        raise exception 'Transaksi ini sudah diposting ke buku besar' using errcode = '23505';
    end if;

    select by.tahun into v_tahun from public.budget_years by where by.id = v_tx.budget_year_id;
    if v_tahun is null then
        raise exception 'Tahun anggaran transaksi tidak ditemukan' using errcode = 'P0002';
    end if;

    select coalesce(sum(tl.jumlah), 0), count(*) into v_debit, v_baris
    from public.transaction_lines tl where tl.transaction_id = v_tx.id;

    if v_baris = 0 or v_debit <= 0 then
        raise exception 'Transaksi belum punya rincian anggaran' using errcode = '55000';
    end if;

    -- sisi debit: satu baris per mata anggaran
    insert into public.ledger_entries
        (village_id, fiscal_year, seq, transaction_id, kode_rekening, debit, kredit, keterangan, posted_at)
    select v_tx.village_id, v_tahun, 0, v_tx.id, bl.kode_rekening, tl.jumlah, 0,
           coalesce(v_tx.uraian, ''), now()
    from public.transaction_lines tl
    join public.budget_lines bl on bl.id = tl.budget_line_id
    where tl.transaction_id = v_tx.id
    order by bl.kode_rekening;

    -- sisi kredit: kas keluar sebesar total
    insert into public.ledger_entries
        (village_id, fiscal_year, seq, transaction_id, kode_rekening, debit, kredit, keterangan, posted_at)
    values (v_tx.village_id, v_tahun, 0, v_tx.id, p_kode_kas, 0, v_debit,
            'Kas keluar: ' || coalesce(v_tx.uraian, ''), now());

    return query
        select * from public.ledger_entries l where l.transaction_id = v_tx.id order by l.seq;
end $$;

-- Jurnal pembalik: menukar debit/kredit, tetap append-only.
create or replace function public.reverse_ledger_entry(p_entry_id uuid, p_alasan text)
returns public.ledger_entries
language plpgsql security definer set search_path = public as $$
declare
    v_asal public.ledger_entries;
    v_baru public.ledger_entries;
begin
    if auth.uid() is null then
        raise exception 'Harus login untuk membalik jurnal' using errcode = '28000';
    end if;
    if p_alasan is null or length(trim(p_alasan)) < 5 then
        raise exception 'Alasan pembalikan wajib diisi (min. 5 karakter)' using errcode = '22023';
    end if;

    select * into v_asal from public.ledger_entries l where l.id = p_entry_id;
    if not found then
        raise exception 'Entri jurnal tidak ditemukan' using errcode = 'P0002';
    end if;

    if not public.has_village_role(v_asal.village_id,
            array['bendahara','sekretaris_desa','admin_desa']::public.village_role[]) then
        raise exception 'Peran Anda tidak berwenang membalik jurnal desa ini' using errcode = '42501';
    end if;

    if exists (select 1 from public.ledger_entries l
               where l.reversal_of = v_asal.id and l.transaction_id = v_asal.transaction_id) then
        raise exception 'Entri ini sudah dibalik' using errcode = '23505';
    end if;

    insert into public.ledger_entries
        (village_id, fiscal_year, seq, transaction_id, reversal_of, kode_rekening, debit, kredit, keterangan, posted_at)
    values (v_asal.village_id, v_asal.fiscal_year, 0, v_asal.transaction_id, v_asal.id,
            v_asal.kode_rekening, v_asal.kredit, v_asal.debit,
            'Pembalik: ' || trim(p_alasan), now())
    returning * into v_baru;

    return v_baru;
end $$;

-- Pemeriksa rantai hash: memastikan tidak ada baris yang disisipkan/diubah diam-diam.
create or replace function public.ledger_check_chain(p_village uuid, p_tahun int)
returns table (seq bigint, hash_ok boolean, harap_hash text, tersimpan text)
language sql stable security definer set search_path = public as $$
    with rantai as (
        select l.seq, l.prev_hash, l.payload_hash, l.hash,
               lag(l.hash) over (order by l.seq) as prev_sebelumnya
        from public.ledger_entries l
        where l.village_id = p_village and l.fiscal_year = p_tahun
    )
    select r.seq,
           (r.prev_hash is not distinct from r.prev_sebelumnya
            and r.hash = encode(extensions.digest(
                coalesce(r.prev_hash,'') || '|' || r.payload_hash || '|' || r.seq::text, 'sha256'), 'hex')),
           encode(extensions.digest(
                coalesce(r.prev_hash,'') || '|' || r.payload_hash || '|' || r.seq::text, 'sha256'), 'hex'),
           r.hash
    from rantai r order by r.seq;
$$;

-- ============================================================
-- 2. RPC warga: kontak sendiri, data pribadi tidak ikut berubah
-- ============================================================
create or replace function public.update_my_contact(p_no_hp text)
returns void
language plpgsql security definer set search_path = public as $$
declare
    v_uid uuid := auth.uid();
    v_n int;
begin
    if v_uid is null then
        raise exception 'Harus login' using errcode = '28000';
    end if;
    if p_no_hp is null or trim(p_no_hp) !~ '^[0-9+][0-9 \-]{6,19}$' then
        raise exception 'Format nomor HP tidak valid' using errcode = '22023';
    end if;

    update public.residents r
       set no_hp_enc = extensions.pgp_sym_encrypt(trim(p_no_hp), private.pii_secret()),
           updated_at = now()
     where r.user_id = v_uid;
    get diagnostics v_n = row_count;
    if v_n = 0 then
        raise exception 'Akun ini belum tertaut ke data warga desa' using errcode = 'P0002';
    end if;

    insert into public.audit_logs (village_id, actor_id, aksi, entitas, entitas_id, detail)
    select r.village_id, v_uid, 'UPDATE', 'residents', r.id, jsonb_build_object('field', 'no_hp')
    from public.residents r where r.user_id = v_uid;
end $$;

create or replace function public.get_my_profile()
returns table (id uuid, nama text, desa text, no_hp text, status text)
language sql stable security definer set search_path = public as $$
    select r.id, r.nama, v.nama,
           case when r.no_hp_enc is null then null
                else extensions.pgp_sym_decrypt(r.no_hp_enc, private.pii_secret()) end,
           r.status
    from public.residents r
    join public.villages v on v.id = r.village_id
    where r.user_id = auth.uid();
$$;

-- ============================================================
-- 3. Verifikasi sertifikat publik (anon) dengan batas laju
-- ============================================================
create or replace function public.verify_credential(
    p_nomor text,
    p_ip_hash text default null,
    p_user_agent text default null
)
returns table (nomor text, judul text, status text, issued_at timestamptz,
               revoked_at timestamptz, nama_desa text, pesan text)
language plpgsql security definer set search_path = public as $$
declare
    v_dipakai int;
    v_kred public.credentials;
    v_ketemu boolean;
begin
    if p_nomor is null or length(trim(p_nomor)) < 4 then
        raise exception 'Nomor sertifikat tidak valid' using errcode = '22023';
    end if;

    -- batas laju: 30 percobaan per IP hash per jam
    if p_ip_hash is not null then
        select count(*) into v_dipakai from private.verification_log l
        where l.ip_hash = p_ip_hash and l.pada > now() - interval '1 hour';
        if v_dipakai >= 30 then
            raise exception 'Terlalu banyak percobaan verifikasi. Coba lagi nanti.' using errcode = '53400';
        end if;
    end if;

    select * into v_kred from public.credentials c where c.nomor = trim(p_nomor);
    v_ketemu := found;

    insert into private.verification_log (ip_hash, nomor, hasil)
    values (p_ip_hash, trim(p_nomor), case when v_ketemu then 'ditemukan' else 'tidak_ditemukan' end);

    if not v_ketemu then
        return query select trim(p_nomor), null::text, 'tidak_ditemukan'::text,
                            null::timestamptz, null::timestamptz, null::text,
                            'Sertifikat dengan nomor tersebut tidak ditemukan'::text;
        return;
    end if;

    insert into public.verification_requests (credential_id, ip_hash, user_agent)
    values (v_kred.id, p_ip_hash, left(p_user_agent, 300));

    return query
        select v_kred.nomor, v_kred.judul, v_kred.status, v_kred.issued_at, v_kred.revoked_at,
               v.nama,
               case when v_kred.status = 'dicabut'
                    then 'Sertifikat ini sudah dicabut' else 'Sertifikat sah' end
        from public.villages v where v.id = v_kred.village_id;
end $$;

-- Verifikasi tidak lagi lewat INSERT langsung: hanya lewat RPC di atas.
drop policy if exists verification_requests_insert on public.verification_requests;
create policy verification_requests_insert_staff on public.verification_requests for insert
    with check (auth.uid() is not null
        and exists (select 1 from public.credentials c
                    where c.id = verification_requests.credential_id
                      and public.has_village_role(c.village_id,
                          array['kepala_pkbm','admin_desa','auditor']::public.village_role[])));

-- ============================================================
-- 4. Hak eksekusi
-- ============================================================
grant execute on function public.post_ledger_entry(uuid, text) to authenticated;
grant execute on function public.reverse_ledger_entry(uuid, text) to authenticated;
grant execute on function public.ledger_check_chain(uuid, int) to authenticated;
grant execute on function public.update_my_contact(text) to authenticated;
grant execute on function public.get_my_profile() to authenticated;
grant execute on function public.verify_credential(text, text, text) to anon, authenticated;

revoke all on function private.pii_secret() from public;
revoke all on schema private from public;
