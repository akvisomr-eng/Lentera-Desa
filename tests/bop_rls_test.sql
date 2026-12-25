-- Uji RLS & RPC modul BOP Kesetaraan (v0.8) — 22 pemeriksaan, enam wajah
-- psql "$DATABASE_URL" -f tests/bop_rls_test.sql
--
-- Wajah yang diuji:
--   N  super admin nasional        (bop_scope level nasional)
--   K  admin kabupaten A           (level kabupaten)
--   C  admin kecamatan X di kab A  (level kecamatan)
--   D  admin desa A                (level desa + village_members)
--   W  warga desa A                (level warga)
--   Z  orang luar                  (tanpa cakupan sama sekali)
--
-- Yang dijaga berkas ini:
--   1. Cakupan wilayah memotong data (K tidak melihat kab B, C tidak melihat kec Y).
--   2. Warga/desa hanya melihat agregat, tidak boleh menulis apa pun langsung.
--   3. Satu-satunya jalur tulis adalah RPC, dan RPC memeriksa peran + keberadaan NPSN.
--   4. anon tidak bisa menyentuh tabel BOP sama sekali.
--   5. Angka portal dan Kepmen tidak pernah dijumlahkan dalam satu kolom.

\set ON_ERROR_STOP on

-- ===================== bersihkan sisa =====================
delete from public.bop_verifikasi_desa where npsn like 'RLSTEST%';
delete from public.bop_temuan where npsn like 'RLSTEST%' or subjek like '%RLS BOP%';
delete from public.bop_laporan where periode = 'UJI-2026';
delete from public.bop_satuan where npsn like 'RLSTEST%';
delete from public.bop_penyaluran where kabupaten like '%Uji BOP%';
delete from public.bop_scope_members where user_id in (select id from auth.users where email like '%@bopuji.test');
delete from public.village_members where village_id in (select id from public.villages where kode_wilayah like 'BOP-%');
delete from public.villages where kode_wilayah like 'BOP-%';
delete from auth.users where email like '%@bopuji.test';
drop table if exists public._bopuji;
drop function if exists public._uji_bop(text, text, text, text, text);

-- ===================== alat ukur =====================
create table public._bopuji (id serial primary key, uji text, peran text, harap text, dapat text);
grant insert, select on public._bopuji to authenticated;

create function public._uji_bop(p_uji text, p_peran text, p_harap text, p_sql text, p_mode text default 'hitung')
returns void language plpgsql security definer set search_path = public as $$
declare n int; hasil text;
begin
    begin
        if p_mode = 'tulis' then
            execute p_sql;
            get diagnostics n = row_count;
            hasil := n || ' baris terpengaruh';
        else
            execute 'select count(*) from (' || p_sql || ') t' into n;
            hasil := n || ' baris';
        end if;
    exception when others then
        hasil := 'DITOLAK ' || sqlstate;
    end;
    insert into public._bopuji (uji, peran, harap, dapat) values (p_uji, p_peran, p_harap, hasil);
end $$;
grant execute on function public._uji_bop(text, text, text, text, text) to authenticated;

-- ===================== persiapan data uji =====================
insert into auth.users (id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data) values
 ('a0000000-0000-0000-0000-00000000b001','authenticated','authenticated','nasional@bopuji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('a0000000-0000-0000-0000-00000000b002','authenticated','authenticated','kabupaten@bopuji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('a0000000-0000-0000-0000-00000000b003','authenticated','authenticated','kecamatan@bopuji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('a0000000-0000-0000-0000-00000000b004','authenticated','authenticated','desa@bopuji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('a0000000-0000-0000-0000-00000000b005','authenticated','authenticated','warga@bopuji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('a0000000-0000-0000-0000-00000000b006','authenticated','authenticated','luar@bopuji.test','x',now(),'{}'::jsonb,'{}'::jsonb);

insert into public.villages (id, kode_wilayah, nama, kecamatan, kabupaten, provinsi) values
 ('b0000000-0000-0000-0000-00000000c001','BOP-A','Desa Uji BOP A','Kecamatan X','Kabupaten Uji BOP A','Provinsi Uji'),
 ('b0000000-0000-0000-0000-00000000c002','BOP-B','Desa Uji BOP B','Kecamatan Y','Kabupaten Uji BOP B','Provinsi Uji');

insert into public.village_members (village_id, user_id, role) values
 ('b0000000-0000-0000-0000-00000000c001','a0000000-0000-0000-0000-00000000b004','admin_desa');

insert into public.bop_scope_members (user_id, level, role) values
 ('a0000000-0000-0000-0000-00000000b001','nasional','super_admin');
insert into public.bop_scope_members (user_id, level, provinsi, kabupaten, role) values
 ('a0000000-0000-0000-0000-00000000b002','kabupaten','Provinsi Uji','Kabupaten Uji BOP A','admin_wilayah');
insert into public.bop_scope_members (user_id, level, provinsi, kabupaten, kecamatan, role) values
 ('a0000000-0000-0000-0000-00000000b003','kecamatan','Provinsi Uji','Kabupaten Uji BOP A','Kecamatan X','pengawas');
insert into public.bop_scope_members (user_id, level, village_id, role) values
 ('a0000000-0000-0000-0000-00000000b004','desa','b0000000-0000-0000-0000-00000000c001','operator'),
 ('a0000000-0000-0000-0000-00000000b005','warga','b0000000-0000-0000-0000-00000000c001','operator');

-- tiga satuan: dua di kabupaten A (kec X dan kec Y), satu di kabupaten B
insert into public.bop_satuan (npsn, nama, bentuk, provinsi, kabupaten, kecamatan, tahun, peserta,
                               alokasi_reguler, alokasi_kinerja, alokasi_afirmasi) values
 ('RLSTEST01','PKBM Uji Satu','PKBM','Provinsi Uji','Kabupaten Uji BOP A','Kecamatan X',2026,120,180000000,45000000,0),
 ('RLSTEST02','PKBM Uji Dua','PKBM','Provinsi Uji','Kabupaten Uji BOP A','Kecamatan Y',2026,60,90000000,0,45000000),
 ('RLSTEST03','SKB Uji Tiga','SKB','Provinsi Uji','Kabupaten Uji BOP B','Kecamatan Y',2026,30,45000000,0,0);

-- penyaluran: basis portal jauh lebih besar daripada basis kepmen (penanda basis_berbeda)
insert into public.bop_penyaluran (tahun, tahap, provinsi, kabupaten, satuan_pagu, satuan_terima,
                                   pagu, tersalur, pagu_kepmen, sumber, diambil_pada) values
 (2026, 1, 'Provinsi Uji', 'Kabupaten Uji BOP A', 178, 177, 29738200000, 14579600000, 6795200000, 'uji', '2026-12-24'),
 (2026, 1, 'Provinsi Uji', 'Kabupaten Uji BOP B', 13, 13, 987970000, 510110000, 162130000, 'uji', '2026-12-24');

insert into public.bop_temuan (tahun, jenis, provinsi, kabupaten, subjek, npsn, nilai, keterangan) values
 (2026, 'afirmasi_tanpa_npsn', 'Provinsi Uji', 'Kabupaten Uji BOP A', 'PKBM RLS BOP Tanpa NPSN', 'RLSTEST99', 45000000, 'Uji');

-- ===================== N — super admin nasional =====================
set role authenticated;
set request.jwt.claims = '{"sub":"a0000000-0000-0000-0000-00000000b001","role":"authenticated"}';
select public._uji_bop('N1','nasional','3 baris','select 1 from public.bop_satuan where npsn like ''RLSTEST%''');
select public._uji_bop('N2','nasional','2 baris','select 1 from public.bop_penyaluran where kabupaten like ''%Uji BOP%''');
select public._uji_bop('N3','nasional','1 baris','select 1 from public.v_bop_deteksi where kabupaten like ''%Uji BOP%'' and jenis = ''afirmasi_tanpa_npsn''');
select public._uji_bop('N4','nasional','DITOLAK','update public.bop_satuan set alokasi_reguler = 1 where npsn = ''RLSTEST01''','tulis');
select public._uji_bop('N5','nasional','DITOLAK','insert into public.bop_satuan (npsn,nama,provinsi,kabupaten,tahun) values (''RLSTEST77'',''Selundupan'',''Provinsi Uji'',''Kabupaten Uji BOP A'',2026)','tulis');

-- ===================== K — admin kabupaten A =====================
set request.jwt.claims = '{"sub":"a0000000-0000-0000-0000-00000000b002","role":"authenticated"}';
select public._uji_bop('K1','kabupaten','2 baris','select 1 from public.bop_satuan where npsn like ''RLSTEST%''');
select public._uji_bop('K2','kabupaten','0 baris','select 1 from public.bop_satuan where npsn = ''RLSTEST03''');
select public._uji_bop('K3','kabupaten','1 baris','select 1 from public.bop_penyaluran where kabupaten like ''%Uji BOP%''');
select public._uji_bop('K4','kabupaten','1 baris','select * from public.bop_temuan_tindak((select id from public.bop_temuan where npsn = ''RLSTEST99''), ''ditindaklanjuti'', ''Diteruskan ke dinas'')');
select public._uji_bop('K5','kabupaten','DITOLAK','select * from public.bop_temuan_tindak((select id from public.bop_temuan where npsn = ''RLSTEST99''), ''selesai'', repeat(''x'',4000))');
select public._uji_bop('K6','kabupaten','1 baris','select * from public.bop_laporan_catat(''uji-bop'',''UJI-2026'',''kabupaten'',''Kabupaten Uji BOP A'',null,''abc'')');

-- ===================== C — admin kecamatan X =====================
set request.jwt.claims = '{"sub":"a0000000-0000-0000-0000-00000000b003","role":"authenticated"}';
select public._uji_bop('C1','kecamatan','1 baris','select 1 from public.bop_satuan where npsn like ''RLSTEST%''');
select public._uji_bop('C2','kecamatan','0 baris','select 1 from public.bop_satuan where npsn = ''RLSTEST02''');
select public._uji_bop('C3','kecamatan','1 baris','select 1 from public.bop_penyaluran where kabupaten like ''%Uji BOP A%''');
select public._uji_bop('C4','kecamatan','0 baris','select 1 from public.bop_penyaluran where kabupaten like ''%Uji BOP B%''');

-- ===================== D — admin desa A =====================
set request.jwt.claims = '{"sub":"a0000000-0000-0000-0000-00000000b004","role":"authenticated"}';
select public._uji_bop('D1','desa','2 baris','select 1 from public.bop_satuan where npsn like ''RLSTEST%''');
select public._uji_bop('D2','desa','1 baris','select * from public.bop_verifikasi_desa_catat(''b0000000-0000-0000-0000-00000000c001'',''RLSTEST01'',2026,1,120,90000000,current_date,''cocok'',''Dana tahap I masuk'')');
select public._uji_bop('D3','desa','DITOLAK','select * from public.bop_verifikasi_desa_catat(''b0000000-0000-0000-0000-00000000c001'',''RLSTEST99'',2026,1,1,1,current_date,''cocok'',null)');
select public._uji_bop('D4','desa','DITOLAK','select * from public.bop_verifikasi_desa_catat(''b0000000-0000-0000-0000-00000000c002'',''RLSTEST03'',2026,1,1,1,current_date,''cocok'',null)');

-- ===================== W — warga desa A =====================
set request.jwt.claims = '{"sub":"a0000000-0000-0000-0000-00000000b005","role":"authenticated"}';
select public._uji_bop('W1','warga','2 baris','select 1 from public.bop_satuan where npsn like ''RLSTEST%''');
select public._uji_bop('W2','warga','DITOLAK','insert into public.bop_verifikasi_desa (village_id,npsn,tahun,status) values (''b0000000-0000-0000-0000-00000000c001'',''RLSTEST01'',2026,''cocok'')','tulis');
select public._uji_bop('W3','warga','DITOLAK','update public.bop_temuan set status = ''selesai'' where npsn = ''RLSTEST99''','tulis');
select public._uji_bop('W4','warga','DITOLAK','select * from public.bop_temuan_tindak((select id from public.bop_temuan where npsn = ''RLSTEST99''), ''selesai'', null)');
select public._uji_bop('W5','warga','DITOLAK','select * from public.bop_laporan_catat(''uji-bop'',''UJI-2026'',''warga'',null,null,null)');

-- ===================== Z — orang luar =====================
set request.jwt.claims = '{"sub":"a0000000-0000-0000-0000-00000000b006","role":"authenticated"}';
select public._uji_bop('Z1','luar','0 baris','select 1 from public.bop_satuan where npsn like ''RLSTEST%''');
select public._uji_bop('Z2','luar','0 baris','select 1 from public.bop_penyaluran where kabupaten like ''%Uji BOP%''');
select public._uji_bop('Z3','luar','0 baris','select 1 from public.v_bop_kabupaten where kabupaten like ''%Uji BOP%''');
select public._uji_bop('Z4','luar','DITOLAK','select * from public.bop_rekap(2026)');

-- ===================== anon =====================
reset role;
set role anon;
select public._uji_bop('A1','anon','DITOLAK','select 1 from public.bop_satuan where npsn like ''RLSTEST%''');
select public._uji_bop('A2','anon','DITOLAK','select 1 from public.v_bop_kabupaten where kabupaten like ''%Uji BOP%''');
reset role;

-- ===================== penanda basis angka =====================
select public._uji_bop('B1','sistem','1 baris','select 1 from public.bop_penyaluran where basis_berbeda and kabupaten like ''%Uji BOP A%''');
select public._uji_bop('B2','sistem','1 baris','select 1 from public.v_bop_deteksi where jenis = ''rekonsiliasi_basis'' and kabupaten like ''%Uji BOP A%''');

-- ===================== hasil =====================
select uji, peran, harap, dapat,
       case when dapat like harap || '%' then 'OK' else 'SALAH' end as putusan
from public._bopuji order by id;

select count(*) filter (where dapat like harap || '%') as sesuai,
       count(*) as total,
       string_agg(uji, ', ') filter (where dapat not like harap || '%') as menyimpang
from public._bopuji;

-- ===================== bersihkan =====================
delete from public.bop_verifikasi_desa where npsn like 'RLSTEST%';
delete from public.bop_temuan where npsn like 'RLSTEST%' or subjek like '%RLS BOP%';
delete from public.bop_laporan where periode = 'UJI-2026';
delete from public.bop_satuan where npsn like 'RLSTEST%';
delete from public.bop_penyaluran where kabupaten like '%Uji BOP%';
delete from public.bop_scope_members where user_id in (select id from auth.users where email like '%@bopuji.test');
delete from public.village_members where village_id in (select id from public.villages where kode_wilayah like 'BOP-%');
delete from public.villages where kode_wilayah like 'BOP-%';
delete from auth.users where email like '%@bopuji.test';
drop table if exists public._bopuji;
drop function if exists public._uji_bop(text, text, text, text, text);
