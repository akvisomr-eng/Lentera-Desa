-- Uji matriks RLS Lentera Desa
-- Cara pakai: psql "$DATABASE_URL" -f tests/rls_matrix.sql
-- Semua objek dibuat di dalam satu transaksi dan DIBATALKAN di akhir.
-- Hasil yang diharapkan ada di kolom "harusnya".

begin;

create table public._rls_hasil (uji text, harusnya text, hasil text);
grant insert, select on public._rls_hasil to authenticated;

-- ============ data uji ============
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at) values
 ('22222222-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000000','authenticated','authenticated','admin@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000000','authenticated','authenticated','bendahara@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000003','00000000-0000-0000-0000-000000000000','authenticated','authenticated','verifikator@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000004','00000000-0000-0000-0000-000000000000','authenticated','authenticated','tutor@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000005','00000000-0000-0000-0000-000000000000','authenticated','authenticated','warga@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000006','00000000-0000-0000-0000-000000000000','authenticated','authenticated','bendahara2@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now());

insert into public.villages (id, kode_wilayah, nama) values
 ('33333333-0000-0000-0000-000000000001','UJI-001','Desa Uji Satu'),
 ('33333333-0000-0000-0000-000000000002','UJI-002','Desa Uji Dua');

insert into public.village_members (village_id, user_id, role) values
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000001','admin_desa'),
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000002','bendahara'),
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000003','verifikator'),
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000004','tutor'),
 ('33333333-0000-0000-0000-000000000002','22222222-0000-0000-0000-000000000006','bendahara');

insert into public.residents (id, village_id, user_id, nik_hash, nama) values
 ('44444444-0000-0000-0000-000000000005','33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000005','hash-nik-5','Warga Uji Lima'),
 ('44444444-0000-0000-0000-000000000009','33333333-0000-0000-0000-000000000001',null,'hash-nik-9','Warga Uji Sembilan');

insert into public.budget_years (id, village_id, tahun) values ('55555555-0000-0000-0000-000000000001','33333333-0000-0000-0000-000000000001',2026);
insert into public.budget_lines (id, village_id, budget_year_id, kode_rekening, uraian, pagu) values ('55555555-0000-0000-0000-000000000002','33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','1.1.01','Honor tutor', 10000000);
insert into public.courses (id, village_id, nama) values ('66666666-0000-0000-0000-000000000001','33333333-0000-0000-0000-000000000001','Paket B Kejar');
insert into public.enrollments (id, village_id, resident_id, course_id) values ('77777777-0000-0000-0000-000000000001','33333333-0000-0000-0000-000000000001','44444444-0000-0000-0000-000000000005','66666666-0000-0000-0000-000000000001');

-- ============ bendahara ============
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000002","role":"authenticated"}';
set local role authenticated;

do $$ begin
  insert into public.transactions (id, village_id, budget_year_id, nomor_dokumen, uraian, nilai, requested_by)
  values ('88888888-0000-0000-0000-000000000001','33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','TU-001-UJI','Honor tutor Juli', 1200000, '22222222-0000-0000-0000-000000000002');
  insert into public._rls_hasil values ('B1. bendahara membuat draf transaksi','OK','OK');
exception when others then insert into public._rls_hasil values ('B1. bendahara membuat draf transaksi','OK','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.approvals (transaction_id, approver_id, keputusan)
  values ('88888888-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000002','setuju');
  insert into public._rls_hasil values ('B2. bendahara menyetujui transaksi sendiri','DITOLAK','DILOLOSKAN');
exception when others then insert into public._rls_hasil values ('B2. bendahara menyetujui transaksi sendiri','DITOLAK','DITOLAK: '||sqlerrm); end $$;

-- sejak v0.4 tidak ada jalur UPDATE langsung pada transactions; perbaikan draf lewat RPC
do $$ declare t public.transactions; n int; begin
  t := public.transaction_update_draft('88888888-0000-0000-0000-000000000001','Honor tutor Juli (revisi)',1250000);
  perform public.transaction_set_lines('88888888-0000-0000-0000-000000000001',
      '[{"budget_line_id":"55555555-0000-0000-0000-000000000002","jumlah":1250000}]'::jsonb);
  update public.transactions set nilai = 999 where id = '88888888-0000-0000-0000-000000000001';
  get diagnostics n = row_count;
  insert into public._rls_hasil values ('B3. bendahara memperbaiki draf sendiri','nilai 1250000, UPDATE langsung 0 baris','OK (nilai '||t.nilai||', '||n||' baris)');
exception when others then insert into public._rls_hasil values ('B3. bendahara memperbaiki draf sendiri','nilai 1250000, UPDATE langsung 0 baris','GAGAL: '||sqlerrm); end $$;

do $$ declare s public.tx_status; begin
  s := public.transaction_submit('88888888-0000-0000-0000-000000000001');
  insert into public._rls_hasil values ('B4. bendahara mengajukan transaksi','diajukan','OK ('||s||')');
exception when others then insert into public._rls_hasil values ('B4. bendahara mengajukan transaksi','diajukan','GAGAL: '||sqlerrm); end $$;

do $$ declare n int; begin
  update public.transactions set nilai = 999 where id = '88888888-0000-0000-0000-000000000001';
  get diagnostics n = row_count;
  insert into public._rls_hasil values ('B5. bendahara mengubah setelah diajukan','OK (0 baris)','OK ('||n||' baris)');
exception when others then insert into public._rls_hasil values ('B5. bendahara mengubah setelah diajukan','OK (0 baris)','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.ledger_entries (village_id, fiscal_year, seq, transaction_id, kode_rekening, debit, kredit, payload_hash, hash)
  values ('33333333-0000-0000-0000-000000000001', 2026, 1, '88888888-0000-0000-0000-000000000001','1.1.01', 1250000, 0, 'x','y');
  insert into public._rls_hasil values ('B6. bendahara menulis jurnal buku besar langsung','DITOLAK','DILOLOSKAN');
exception when others then insert into public._rls_hasil values ('B6. bendahara menulis jurnal buku besar langsung','DITOLAK','DITOLAK: '||sqlerrm); end $$;

-- ============ verifikator ============
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000003","role":"authenticated"}';

do $$ begin
  insert into public.transactions (village_id, budget_year_id, nomor_dokumen, uraian, nilai, requested_by)
  values ('33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','TU-002-UJI','Palsu', 1000, '22222222-0000-0000-0000-000000000003');
  insert into public._rls_hasil values ('V1. verifikator membuat transaksi','DITOLAK','DILOLOSKAN');
exception when others then insert into public._rls_hasil values ('V1. verifikator membuat transaksi','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.approvals (transaction_id, approver_id, keputusan)
  values ('88888888-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000003','setuju');
  insert into public._rls_hasil values ('V2. verifikator menyetujui transaksi bendahara','OK','OK');
exception when others then insert into public._rls_hasil values ('V2. verifikator menyetujui transaksi bendahara','OK','DITOLAK: '||sqlerrm); end $$;

-- ============ tutor ============
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000004","role":"authenticated"}';

do $$ begin
  insert into public.attendance_records (village_id, enrollment_id, session_date, status, recorded_by)
  values ('33333333-0000-0000-0000-000000000001','77777777-0000-0000-0000-000000000001','2026-12-24','hadir','22222222-0000-0000-0000-000000000004');
  insert into public._rls_hasil values ('T1. tutor mencatat kehadiran','OK','OK');
exception when others then insert into public._rls_hasil values ('T1. tutor mencatat kehadiran','OK','DITOLAK: '||sqlerrm); end $$;

do $$ declare n int; begin
  select count(*) into n from public.residents;
  insert into public._rls_hasil values ('T2. tutor membaca data induk warga','OK (0 baris)','OK ('||n||' baris)');
exception when others then insert into public._rls_hasil values ('T2. tutor membaca data induk warga','OK (0 baris)','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.budget_lines (village_id, budget_year_id, kode_rekening, uraian, pagu)
  values ('33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','1.1.99','Nakal', 5000000);
  insert into public._rls_hasil values ('T3. tutor menambah mata anggaran','DITOLAK','DILOLOSKAN');
exception when others then insert into public._rls_hasil values ('T3. tutor menambah mata anggaran','DITOLAK','DITOLAK: '||sqlerrm); end $$;

-- ============ warga ============
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000005","role":"authenticated"}';

do $$ declare n int; begin
  select count(*) into n from public.residents;
  insert into public._rls_hasil values ('W1. warga membaca data induk warga','OK (1 baris)','OK ('||n||' baris)');
exception when others then insert into public._rls_hasil values ('W1. warga membaca data induk warga','OK (1 baris)','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.transactions (village_id, budget_year_id, nomor_dokumen, uraian, nilai, requested_by)
  values ('33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','TU-003-UJI','Nakal', 1000, '22222222-0000-0000-0000-000000000005');
  insert into public._rls_hasil values ('W2. warga membuat transaksi','DITOLAK','DILOLOSKAN');
exception when others then insert into public._rls_hasil values ('W2. warga membuat transaksi','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.attendance_records (village_id, enrollment_id, session_date, status, recorded_by)
  values ('33333333-0000-0000-0000-000000000001','77777777-0000-0000-0000-000000000001','2026-12-25','hadir','22222222-0000-0000-0000-000000000005');
  insert into public._rls_hasil values ('W3. warga mencatat kehadiran sendiri','DITOLAK','DILOLOSKAN');
exception when others then insert into public._rls_hasil values ('W3. warga mencatat kehadiran sendiri','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.proposals (village_id, proposer_id, judul, deskripsi)
  values ('33333333-0000-0000-0000-000000000001','44444444-0000-0000-0000-000000000005','Usulan lampu jalan','Dusun Krajan');
  insert into public._rls_hasil values ('W4. warga mengusulkan atas namanya','OK','OK');
exception when others then insert into public._rls_hasil values ('W4. warga mengusulkan atas namanya','OK','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.proposals (village_id, proposer_id, judul, deskripsi)
  values ('33333333-0000-0000-0000-000000000001','44444444-0000-0000-0000-000000000009','Usulan palsu','Atas nama orang lain');
  insert into public._rls_hasil values ('W5. warga mengusulkan atas nama orang lain','DITOLAK','DILOLOSKAN');
exception when others then insert into public._rls_hasil values ('W5. warga mengusulkan atas nama orang lain','DITOLAK','DITOLAK: '||sqlerrm); end $$;

-- ============ bendahara desa lain (isolasi antar desa) ============
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000006","role":"authenticated"}';

do $$ declare n int; begin
  select count(*) into n from public.transactions;
  insert into public._rls_hasil values ('X1. bendahara desa lain membaca transaksi','OK (0 baris)','OK ('||n||' baris)');
exception when others then insert into public._rls_hasil values ('X1. bendahara desa lain membaca transaksi','OK (0 baris)','DITOLAK: '||sqlerrm); end $$;

do $$ declare n int; begin
  select count(*) into n from public.budget_lines;
  insert into public._rls_hasil values ('X2. bendahara desa lain membaca anggaran','OK (0 baris)','OK ('||n||' baris)');
exception when others then insert into public._rls_hasil values ('X2. bendahara desa lain membaca anggaran','OK (0 baris)','DITOLAK: '||sqlerrm); end $$;

-- ============ admin desa ============
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000001","role":"authenticated"}';

do $$ begin
  insert into public.village_members (village_id, user_id, role)
  values ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000006','auditor');
  insert into public._rls_hasil values ('A1. admin mengangkat auditor','DITOLAK','DILOLOSKAN');
exception when others then insert into public._rls_hasil values ('A1. admin mengangkat auditor','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.village_members (village_id, user_id, role)
  values ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000006','kader');
  insert into public._rls_hasil values ('A2. admin mengangkat kader','OK','OK');
exception when others then insert into public._rls_hasil values ('A2. admin mengangkat kader','OK','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.budget_lines (village_id, budget_year_id, kode_rekening, uraian, pagu)
  values ('33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','1.1.02','ATK', 2500000);
  insert into public._rls_hasil values ('A3. admin menambah mata anggaran','OK','OK');
exception when others then insert into public._rls_hasil values ('A3. admin menambah mata anggaran','OK','DITOLAK: '||sqlerrm); end $$;

do $$ declare n int; begin
  select count(*) into n from public.audit_logs;
  insert into public._rls_hasil values ('A4. admin membaca jejak audit','OK (>=1 baris)','OK ('||n||' baris)');
exception when others then insert into public._rls_hasil values ('A4. admin membaca jejak audit','OK (>=1 baris)','DITOLAK: '||sqlerrm); end $$;

-- ============ hasil ============
reset role;

select
    uji,
    harusnya,
    hasil,
    case when hasil like harusnya || '%' then 'LULUS' else 'PERIKSA' end as status
from public._rls_hasil;

rollback;
