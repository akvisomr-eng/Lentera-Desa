-- Uji v0.4: transaksi lewat RPC, sertifikat, peran bpd
-- Cara pakai: psql "$DATABASE_URL" -f tests/transaction_rpc_test.sql
-- Berjalan dalam satu transaksi yang DIBATALKAN di akhir.

begin;

create table public._v4_hasil (uji text, harusnya text, hasil text);
grant insert, select on public._v4_hasil to authenticated;

-- ===== data uji =====
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at) values
 ('22222222-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000000','authenticated','authenticated','admin@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000000','authenticated','authenticated','bendahara@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000003','00000000-0000-0000-0000-000000000000','authenticated','authenticated','verifikator@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000004','00000000-0000-0000-0000-000000000000','authenticated','authenticated','tutor@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000005','00000000-0000-0000-0000-000000000000','authenticated','authenticated','warga@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000007','00000000-0000-0000-0000-000000000000','authenticated','authenticated','bpd@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000008','00000000-0000-0000-0000-000000000000','authenticated','authenticated','pkbm@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now());

insert into public.villages (id, kode_wilayah, nama) values ('33333333-0000-0000-0000-000000000001','UJI-004','Desa Uji Empat');
insert into public.village_members (village_id, user_id, role) values
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000001','admin_desa'),
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000002','bendahara'),
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000003','verifikator'),
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000004','tutor'),
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000007','bpd'),
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000008','kepala_pkbm');
insert into public.residents (id, village_id, user_id, nik_hash, nama) values
 ('44444444-0000-0000-0000-000000000005','33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000005','uint-nik-5','Warga Uji Lima');
insert into public.budget_years (id, village_id, tahun) values ('55555555-0000-0000-0000-000000000001','33333333-0000-0000-0000-000000000001',2026);
insert into public.budget_lines (id, village_id, budget_year_id, kode_rekening, uraian, pagu) values
 ('55555555-0000-0000-0000-000000000002','33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','1.1.01','Honor tutor', 10000000),
 ('55555555-0000-0000-0000-000000000003','33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','1.1.02','ATK', 5000000);
insert into public.courses (id, village_id, nama) values ('66666666-0000-0000-0000-000000000001','33333333-0000-0000-0000-000000000001','Paket B Uji');
insert into public.enrollments (id, village_id, resident_id, course_id, status) values
 ('77777777-0000-0000-0000-000000000001','33333333-0000-0000-0000-000000000001','44444444-0000-0000-0000-000000000005','66666666-0000-0000-0000-000000000001','aktif');

-- ===== bendahara =====
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000002","role":"authenticated"}';
set local role authenticated;

do $$ declare v uuid; begin
  v := public.transaction_create_draft('55555555-0000-0000-0000-000000000001','TU-UJI-1','Honor tutor Desember',1200000);
  insert into public._v4_hasil values ('B1. bendahara membuat draf lewat RPC','OK', 'OK ('||v||')');
exception when others then insert into public._v4_hasil values ('B1. bendahara membuat draf lewat RPC','OK','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.transaction_set_lines((select id from public.transactions where nomor_dokumen='TU-UJI-1'),
      '[{"budget_line_id":"55555555-0000-0000-0000-000000000002","jumlah":1150000}]'::jsonb);
  perform public.transaction_submit((select id from public.transactions where nomor_dokumen='TU-UJI-1'));
  insert into public._v4_hasil values ('B2. ajukan dengan rincian tidak sama nilai','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('B2. ajukan dengan rincian tidak sama nilai','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ declare s text; begin
  perform public.transaction_set_lines((select id from public.transactions where nomor_dokumen='TU-UJI-1'),
      '[{"budget_line_id":"55555555-0000-0000-0000-000000000002","jumlah":1200000}]'::jsonb);
  s := public.transaction_submit((select id from public.transactions where nomor_dokumen='TU-UJI-1'));
  insert into public._v4_hasil values ('B3. ajukan dengan rincian benar','diajukan','OK ('||s||')');
exception when others then insert into public._v4_hasil values ('B3. ajukan dengan rincian benar','diajukan','GAGAL: '||sqlerrm); end $$;

do $$ declare n int; begin
  update public.transactions set nilai = 999 where nomor_dokumen='TU-UJI-1';
  get diagnostics n = row_count;
  insert into public._v4_hasil values ('B4. bendahara mengubah transaksi langsung (jalur ditutup)','0 baris','OK ('||n||' baris)');
exception when others then insert into public._v4_hasil values ('B4. bendahara mengubah transaksi langsung (jalur ditutup)','0 baris','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  perform public.transaction_decide((select id from public.transactions where nomor_dokumen='TU-UJI-1'),'setuju',null);
  insert into public._v4_hasil values ('B5. bendahara memutuskan transaksi sendiri','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('B5. bendahara memutuskan transaksi sendiri','DITOLAK','DITOLAK: '||sqlerrm); end $$;

-- pagu: 10 juta pagu, minta 12 juta
do $$ begin
  perform public.transaction_create_draft('55555555-0000-0000-0000-000000000001','TU-UJI-2','Renovasi ruang kelas',12000000);
  perform public.transaction_set_lines((select id from public.transactions where nomor_dokumen='TU-UJI-2'),
      '[{"budget_line_id":"55555555-0000-0000-0000-000000000002","jumlah":12000000}]'::jsonb);
  perform public.transaction_submit((select id from public.transactions where nomor_dokumen='TU-UJI-2'));
  insert into public._v4_hasil values ('B6. ajukan melebihi sisa pagu tanpa alasan','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('B6. ajukan melebihi sisa pagu tanpa alasan','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ declare s text; begin
  perform public.transaction_create_draft('55555555-0000-0000-0000-000000000001','TU-UJI-3','Renovasi ruang kelas (darurat)',12000000, current_date, null, 'Darurat banjir, disetujui lisan kepala desa');
  perform public.transaction_set_lines((select id from public.transactions where nomor_dokumen='TU-UJI-3'),
      '[{"budget_line_id":"55555555-0000-0000-0000-000000000002","jumlah":12000000}]'::jsonb);
  s := public.transaction_submit((select id from public.transactions where nomor_dokumen='TU-UJI-3'));
  insert into public._v4_hasil values ('B7. ajukan melebihi pagu dengan alasan tertulis','diajukan','OK ('||s||')');
exception when others then insert into public._v4_hasil values ('B7. ajukan melebihi pagu dengan alasan tertulis','diajukan','GAGAL: '||sqlerrm); end $$;

-- ===== verifikator =====
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000003","role":"authenticated"}';

do $$ begin
  perform public.transaction_decide((select id from public.transactions where nomor_dokumen='TU-UJI-1'),'tolak',null);
  insert into public._v4_hasil values ('V1. tolak tanpa catatan','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('V1. tolak tanpa catatan','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ declare s text; begin
  s := public.transaction_decide((select id from public.transactions where nomor_dokumen='TU-UJI-1'),'setuju','Nota lengkap');
  insert into public._v4_hasil values ('V2. verifikator menyetujui','disetujui','OK ('||s||')');
exception when others then insert into public._v4_hasil values ('V2. verifikator menyetujui','disetujui','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.transaction_decide((select id from public.transactions where nomor_dokumen='TU-UJI-1'),'setuju',null);
  insert into public._v4_hasil values ('V3. memutuskan dua kali','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('V3. memutuskan dua kali','DITOLAK','DITOLAK: '||sqlerrm); end $$;

-- ===== bendahara lagi: posting & pembatalan =====
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000002","role":"authenticated"}';

do $$ declare n int; begin
  select count(*) into n from public.post_ledger_entry((select id from public.transactions where nomor_dokumen='TU-UJI-1'));
  insert into public._v4_hasil values ('P1. posting jurnal transaksi yang disetujui','2 baris','OK ('||n||' baris)');
exception when others then insert into public._v4_hasil values ('P1. posting jurnal transaksi yang disetujui','2 baris','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.transaction_cancel((select id from public.transactions where nomor_dokumen='TU-UJI-1'),'Salah input');
  insert into public._v4_hasil values ('P2. batalkan transaksi yang sudah diposting','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('P2. batalkan transaksi yang sudah diposting','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ declare n int; begin
  perform public.transaction_cancel((select id from public.transactions where nomor_dokumen='TU-UJI-3'),'Batal, dana dialihkan');
  select count(*) into n from public.transactions where status='dibatalkan';
  insert into public._v4_hasil values ('P3. batalkan transaksi yang belum diposting','dibatalkan','OK ('||n||' transaksi dibatalkan)');
exception when others then insert into public._v4_hasil values ('P3. batalkan transaksi yang belum diposting','dibatalkan','GAGAL: '||sqlerrm); end $$;

-- ===== bpd: pengawas, bukan pelaku =====
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000007","role":"authenticated"}';

do $$ declare n int; begin
  select count(*) into n from public.transactions;
  insert into public._v4_hasil values ('D1. bpd membaca daftar transaksi','>= 1 baris','OK ('||n||' baris)');
exception when others then insert into public._v4_hasil values ('D1. bpd membaca daftar transaksi','>= 1 baris','GAGAL: '||sqlerrm); end $$;

do $$ declare n int; begin
  select count(*) into n from public.ledger_entries;
  insert into public._v4_hasil values ('D2. bpd membaca buku besar','>= 1 baris','OK ('||n||' baris)');
exception when others then insert into public._v4_hasil values ('D2. bpd membaca buku besar','>= 1 baris','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.transaction_create_draft('55555555-0000-0000-0000-000000000001','TU-BPD-1','Usulan bpd',100000);
  insert into public._v4_hasil values ('D3. bpd membuat transaksi','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('D3. bpd membuat transaksi','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  perform public.transaction_decide((select id from public.transactions where nomor_dokumen='TU-UJI-1'),'setuju',null);
  insert into public._v4_hasil values ('D4. bpd memutuskan transaksi','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('D4. bpd memutuskan transaksi','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ declare n int; begin
  update public.transactions set nilai = 1 where nomor_dokumen='TU-UJI-1';
  get diagnostics n = row_count;
  insert into public._v4_hasil values ('D5. bpd mengubah transaksi','0 baris','OK ('||n||' baris)');
exception when others then insert into public._v4_hasil values ('D5. bpd mengubah transaksi','0 baris','DITOLAK: '||sqlerrm); end $$;

-- ===== sertifikat =====
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000008","role":"authenticated"}';

do $$ begin
  perform public.issue_credential('77777777-0000-0000-0000-000000000001','Sertifikat Paket B');
  insert into public._v4_hasil values ('G1. terbitkan sertifikat untuk peserta belum lulus','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('G1. terbitkan sertifikat untuk peserta belum lulus','DITOLAK','DITOLAK: '||sqlerrm); end $$;

reset role;
update public.enrollments set status='lulus' where id='77777777-0000-0000-0000-000000000001';
insert into public.assessments (id, village_id, enrollment_id, judul, created_by)
values ('88888888-0000-0000-0000-0000000000aa','33333333-0000-0000-0000-000000000001','77777777-0000-0000-0000-000000000001','Penilaian akhir','22222222-0000-0000-0000-000000000004');
insert into public.assessment_scores (assessment_id, competency_id, skor)
select '88888888-0000-0000-0000-0000000000aa', id, 85 from public.competencies where kode='LIT-01' and village_id is null;
set local role authenticated;

do $$ declare c public.credentials; begin
  c := public.issue_credential('77777777-0000-0000-0000-000000000001','Sertifikat Paket B');
  insert into public._v4_hasil values ('G2. terbitkan sertifikat peserta lulus','nomor LD/2026/xxxx','OK ('||c.nomor||', '||c.status||', '||jsonb_array_length(c.payload_json->'kompetensi')||' kompetensi)');
exception when others then insert into public._v4_hasil values ('G2. terbitkan sertifikat peserta lulus','nomor LD/2026/xxxx','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.issue_credential('77777777-0000-0000-0000-000000000001','Sertifikat ganda');
  insert into public._v4_hasil values ('G3. terbitkan sertifikat kedua untuk pendaftaran sama','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('G3. terbitkan sertifikat kedua untuk pendaftaran sama','DITOLAK','DITOLAK: '||sqlerrm); end $$;

set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000004","role":"authenticated"}';
do $$ begin
  perform public.issue_credential('77777777-0000-0000-0000-000000000001','Sertifikat oleh tutor');
  insert into public._v4_hasil values ('G4. tutor menerbitkan sertifikat','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('G4. tutor menerbitkan sertifikat','DITOLAK','DITOLAK: '||sqlerrm); end $$;

set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000008","role":"authenticated"}';
do $$ declare c public.credentials; begin
  c := public.revoke_credential((select id from public.credentials where enrollment_id='77777777-0000-0000-0000-000000000001'),'Data nilai keliru');
  insert into public._v4_hasil values ('G5. cabut sertifikat','dicabut','OK ('||c.status||')');
exception when others then insert into public._v4_hasil values ('G5. cabut sertifikat','dicabut','GAGAL: '||sqlerrm); end $$;

set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000005","role":"authenticated"}';
do $$ declare n int; begin
  select count(*) into n from public.credentials;
  insert into public._v4_hasil values ('G6. warga membaca sertifikat miliknya','1 baris','OK ('||n||' baris)');
exception when others then insert into public._v4_hasil values ('G6. warga membaca sertifikat miliknya','1 baris','GAGAL: '||sqlerrm); end $$;

do $$ declare n int; begin
  insert into public.credentials (village_id, resident_id, nomor, judul, issued_by)
  values ('33333333-0000-0000-0000-000000000001','44444444-0000-0000-0000-000000000005','LD/PALSU/0001','Sertifikat palsu','22222222-0000-0000-0000-000000000005');
  insert into public._v4_hasil values ('G7. warga menulis sertifikat langsung','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v4_hasil values ('G7. warga menulis sertifikat langsung','DITOLAK','DITOLAK: '||sqlerrm); end $$;

-- ===== verifikasi publik melihat status cabut =====
-- nomor diambil sebagai postgres: anon memang tidak boleh membaca tabel credentials.
reset role;
select set_config('uji.nomor', (select nomor from public.credentials
        where enrollment_id='77777777-0000-0000-0000-000000000001'), true);
set local role anon;
set local request.jwt.claims = '{"role":"anon"}';
do $$ declare r record; begin
  select * into r from public.verify_credential(current_setting('uji.nomor'),'uji-ip',null);
  insert into public._v4_hasil values ('G8. anon memverifikasi sertifikat yang dicabut','status dicabut','OK ('||r.status||', '||r.pesan||')');
exception when others then insert into public._v4_hasil values ('G8. anon memverifikasi sertifikat yang dicabut','status dicabut','GAGAL: '||sqlerrm); end $$;

reset role;

select uji, harusnya, hasil,
       case when hasil like 'OK%' and harusnya not like 'DITOLAK%' then 'LULUS'
            when hasil like 'DITOLAK%' and harusnya like 'DITOLAK%' then 'LULUS'
            else 'PERIKSA' end as status
from public._v4_hasil;

rollback;
