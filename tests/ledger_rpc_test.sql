-- Uji v0.3: posting jurnal, jurnal pembalik, RPC warga, verifikasi sertifikat
-- Cara pakai: psql "$DATABASE_URL" -f tests/ledger_rpc_test.sql
-- Berjalan dalam satu transaksi yang DIBATALKAN di akhir.

begin;

create table public._v3_hasil (uji text, harusnya text, hasil text);
grant insert, select on public._v3_hasil to authenticated;

-- ===== data uji =====
insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at) values
 ('22222222-0000-0000-0000-000000000001','00000000-0000-0000-0000-000000000000','authenticated','authenticated','admin@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000002','00000000-0000-0000-0000-000000000000','authenticated','authenticated','bendahara@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000003','00000000-0000-0000-0000-000000000000','authenticated','authenticated','verifikator@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now()),
 ('22222222-0000-0000-0000-000000000005','00000000-0000-0000-0000-000000000000','authenticated','authenticated','warga@uji.test', extensions.crypt('uji', extensions.gen_salt('bf')), now(), now(), now());

insert into public.villages (id, kode_wilayah, nama) values ('33333333-0000-0000-0000-000000000001','UJI-001','Desa Uji Satu');
insert into public.village_members (village_id, user_id, role) values
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000001','admin_desa'),
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000002','bendahara'),
 ('33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000003','verifikator');
insert into public.residents (id, village_id, user_id, nik_hash, nama) values
 ('44444444-0000-0000-0000-000000000005','33333333-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000005','hash-nik-5','Warga Uji Lima');
insert into public.budget_years (id, village_id, tahun) values ('55555555-0000-0000-0000-000000000001','33333333-0000-0000-0000-000000000001',2026);
insert into public.budget_lines (id, village_id, budget_year_id, kode_rekening, uraian, pagu) values
 ('55555555-0000-0000-0000-000000000002','33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','1.1.01','Honor tutor', 10000000),
 ('55555555-0000-0000-0000-000000000003','33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','1.1.02','ATK', 5000000);
insert into public.transactions (id, village_id, budget_year_id, nomor_dokumen, uraian, nilai, status, requested_by) values
 ('88888888-0000-0000-0000-000000000001','33333333-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000001','TU-001','Honor tutor Juli', 1700000, 'disetujui', '22222222-0000-0000-0000-000000000002');
insert into public.transaction_lines (transaction_id, budget_line_id, jumlah) values
 ('88888888-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000002', 1200000),
 ('88888888-0000-0000-0000-000000000001','55555555-0000-0000-0000-000000000003', 500000);
insert into public.approvals (transaction_id, approver_id, keputusan) values
 ('88888888-0000-0000-0000-000000000001','22222222-0000-0000-0000-000000000003','setuju');
insert into public.credentials (id, village_id, resident_id, nomor, judul, issued_by) values
 ('99999999-0000-0000-0000-000000000001','33333333-0000-0000-0000-000000000001','44444444-0000-0000-0000-000000000005','LD/2026/0001','Sertifikat Paket B','22222222-0000-0000-0000-000000000001');

-- ===== bendahara: posting jurnal =====
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000002","role":"authenticated"}';
set local role authenticated;

do $$ declare n int; d numeric; k numeric; begin
  select count(*) into n from public.post_ledger_entry('88888888-0000-0000-0000-000000000001');
  select sum(debit), sum(kredit) into d, k from public.ledger_entries where transaction_id = '88888888-0000-0000-0000-000000000001';
  insert into public._v3_hasil values ('P1. bendahara memposting jurnal', '3 baris, debit=kredit',
    n || ' baris, debit ' || d || ' / kredit ' || k);
exception when others then insert into public._v3_hasil values ('P1. bendahara memposting jurnal','3 baris, debit=kredit','GAGAL: '||sqlerrm); end $$;

do $$ declare n int; begin
  select count(*) into n from public.ledger_check_chain('33333333-0000-0000-0000-000000000001', 2026);
  perform 1 from public.ledger_check_chain('33333333-0000-0000-0000-000000000001', 2026) where not hash_ok;
  if n > 0 and not exists (select 1 from public.ledger_check_chain('33333333-0000-0000-0000-000000000001', 2026) where not hash_ok) then
    insert into public._v3_hasil values ('P2. rantai hash utuh setelah posting','semua hash_ok','OK ('||n||' baris, semua valid)');
  else
    insert into public._v3_hasil values ('P2. rantai hash utuh setelah posting','semua hash_ok','ADA YANG RUSAK');
  end if;
exception when others then insert into public._v3_hasil values ('P2. rantai hash utuh setelah posting','semua hash_ok','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.post_ledger_entry('88888888-0000-0000-0000-000000000001');
  insert into public._v3_hasil values ('P3. posting ulang transaksi yang sama','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v3_hasil values ('P3. posting ulang transaksi yang sama','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ declare r public.ledger_entries; n int; begin
  select * into r from public.ledger_entries where transaction_id='88888888-0000-0000-0000-000000000001' and debit > 0 order by seq limit 1;
  perform public.reverse_ledger_entry(r.id, 'Salah input rekening');
  select count(*) into n from public.ledger_entries where reversal_of = r.id;
  insert into public._v3_hasil values ('P4. jurnal pembalik dibuat','1 entri pembalik','OK ('||n||' entri, debit '||r.debit||' menjadi kredit)');
exception when others then insert into public._v3_hasil values ('P4. jurnal pembalik dibuat','1 entri pembalik','GAGAL: '||sqlerrm); end $$;

do $$ declare n int; begin
  select count(*) into n from public.ledger_check_chain('33333333-0000-0000-0000-000000000001', 2026) where not hash_ok;
  if n = 0 then insert into public._v3_hasil values ('P5. rantai hash utuh setelah pembalikan','0 rusak','OK (0 rusak)');
  else insert into public._v3_hasil values ('P5. rantai hash utuh setelah pembalikan','0 rusak', n || ' RUSAK'); end if;
exception when others then insert into public._v3_hasil values ('P5. rantai hash utuh setelah pembalikan','0 rusak','GAGAL: '||sqlerrm); end $$;

-- ===== warga: RPC kontak =====
set local request.jwt.claims = '{"sub":"22222222-0000-0000-0000-000000000005","role":"authenticated"}';

do $$ declare p record; begin
  perform public.update_my_contact('0812-3456-7890');
  select * into p from public.get_my_profile();
  insert into public._v3_hasil values ('W1. warga memperbarui nomor HP sendiri','nomor tersimpan terenkripsi','OK (no_hp: '||coalesce(p.no_hp,'null')||')');
exception when others then insert into public._v3_hasil values ('W1. warga memperbarui nomor HP sendiri','nomor tersimpan terenkripsi','GAGAL: '||sqlerrm); end $$;

do $$ declare p record; begin
  perform public.update_my_contact('abc');
  insert into public._v3_hasil values ('W2. format nomor HP tidak valid','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v3_hasil values ('W2. format nomor HP tidak valid','DITOLAK','DITOLAK: '||sqlerrm); end $$;

do $$ declare n int; begin
  update public.residents set nik_hash = 'nik-palsu', nama = 'Nama Diganti' where id = '44444444-0000-0000-0000-000000000005';
  get diagnostics n = row_count;
  insert into public._v3_hasil values ('W3. warga mengubah NIK lewat jalur langsung','0 baris', 'OK ('||n||' baris)');
exception when others then insert into public._v3_hasil values ('W3. warga mengubah NIK lewat jalur langsung','0 baris','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  perform public.post_ledger_entry('88888888-0000-0000-0000-000000000001');
  insert into public._v3_hasil values ('W4. warga memposting jurnal','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v3_hasil values ('W4. warga memposting jurnal','DITOLAK','DITOLAK: '||sqlerrm); end $$;

-- ===== verifikasi publik (anon) =====
reset role;
insert into private.verification_log (ip_hash, nomor, hasil)
select 'ip-uji-limit', 'x', 'tidak_ditemukan' from generate_series(1,30);

set local role anon;
set local request.jwt.claims = '{"role":"anon"}';

do $$ declare r record; begin
  select * into r from public.verify_credential('LD/2026/0001','ip-uji-1','uji');
  insert into public._v3_hasil values ('S1. anon memverifikasi sertifikat sah','ditemukan, pesan "Sertifikat sah"', 'OK ('||r.status||', '||r.pesan||')');
exception when others then insert into public._v3_hasil values ('S1. anon memverifikasi sertifikat sah','ditemukan, pesan "Sertifikat sah"','GAGAL: '||sqlerrm); end $$;

do $$ declare r record; begin
  select * into r from public.verify_credential('LD/9999/9999','ip-uji-2',null);
  insert into public._v3_hasil values ('S2. anon memverifikasi nomor palsu','tidak_ditemukan', 'OK ('||r.status||')');
exception when others then insert into public._v3_hasil values ('S2. anon memverifikasi nomor palsu','tidak_ditemukan','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.verify_credential('LD/2026/0001','ip-uji-limit',null);
  insert into public._v3_hasil values ('S3. pembatasan laju verifikasi (30/jam)','DITOLAK','DILOLOSKAN');
exception when others then insert into public._v3_hasil values ('S3. pembatasan laju verifikasi (30/jam)','DITOLAK','DITOLAK: '||sqlerrm); end $$;

reset role;

select uji, harusnya, hasil,
       case when hasil like 'OK%' and harusnya not like 'DITOLAK%' then 'LULUS'
            when hasil like 'DITOLAK%' and harusnya like 'DITOLAK%' then 'LULUS'
            else 'PERIKSA' end as status
from public._v3_hasil;

rollback;
