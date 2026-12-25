-- Uji v0.7.2–v0.7.4 — pembalik kredit SKK (koreksi tanpa merusak append-only)
-- psql "$DATABASE_URL" -f tests/v07_2_pembalik_test.sql
--
-- Menguji rantai koreksi yang sebelumnya MUSTAHIL:
--   SKK terbit 2,00 → salah → dibalik (-2,00) → rapor turun ke 0,00
--   → SKK benar terbit ulang (2,00) → rapor kembali 2,00, jejak tetap utuh.
--
-- Juga menguji penjagaan di tingkat TABEL (bukan hanya di RPC):
--   Q11 nilai negatif tanpa penanda pembalik      → ditolak check constraint
--   Q12 pembalik menunjuk entri pembalik          → ditolak trigger
--   Q13 pembalik menunjuk pendaftaran orang lain  → ditolak trigger
--   Q14 nilai pembalik tidak seimbang             → ditolak trigger
--
-- Perhatian: berkas ini menulis data lalu membersihkannya di bagian akhir.
-- Jalankan pada database uji, bukan produksi.

\set ON_ERROR_STOP on

-- ===================== bersihkan sisa jalan sebelumnya =====================
alter table public.credit_ledger disable trigger credit_ledger_no_mutation;
delete from public.villages where kode_wilayah = 'UJI-PBL';
delete from public.rubrics where nama = 'Rubrik Uji Pembalik';
delete from public.competencies where kode = 'UJI-PBL-1';
delete from auth.users where email like '%pbl2@uji.test';
drop table if exists public._uji_pbl;
alter table public.credit_ledger enable trigger credit_ledger_no_mutation;

-- ===================== persiapan =====================
create table public._uji_pbl (id serial primary key, uji text, hasil text);
grant insert, select on public._uji_pbl to authenticated;

insert into auth.users (id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data) values
 ('90000000-0000-0000-0000-0000000000c1','authenticated','authenticated','tutorpbl2@uji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('90000000-0000-0000-0000-0000000000c2','authenticated','authenticated','pesertapbl2@uji.test','x',now(),'{}'::jsonb,'{}'::jsonb);

insert into public.villages (id, kode_wilayah, nama)
values ('91000000-0000-0000-0000-000000000003','UJI-PBL','Desa Uji Pembalik');
insert into public.village_members (village_id, user_id, role)
values ('91000000-0000-0000-0000-000000000003','90000000-0000-0000-0000-0000000000c1','tutor');
insert into public.residents (id, village_id, user_id, nik_hash, nama)
values ('92000000-0000-0000-0000-000000000003','91000000-0000-0000-0000-000000000003','90000000-0000-0000-0000-0000000000c2','nik-pbl2','Peserta Uji Pembalik');
insert into public.learning_programs (id, village_id, jenis, nama)
values ('93000000-0000-0000-0000-000000000003','91000000-0000-0000-0000-000000000003','kesetaraan','Paket B Pembalik');
insert into public.courses (id, village_id, program_id, nama, tutor_id)
values ('94000000-0000-0000-0000-000000000003','91000000-0000-0000-0000-000000000003','93000000-0000-0000-0000-000000000003','Paket B Pembalik A',
        (select id from public.village_members where user_id = '90000000-0000-0000-0000-0000000000c1'));
insert into public.courses (id, village_id, program_id, nama)
values ('94000000-0000-0000-0000-000000000004','91000000-0000-0000-0000-000000000003','93000000-0000-0000-0000-000000000003','Paket B Pembalik B');
insert into public.enrollments (id, village_id, resident_id, course_id, status) values
 ('95000000-0000-0000-0000-000000000003','91000000-0000-0000-0000-000000000003','92000000-0000-0000-0000-000000000003','94000000-0000-0000-0000-000000000003','aktif'),
 ('95000000-0000-0000-0000-000000000004','91000000-0000-0000-0000-000000000003','92000000-0000-0000-0000-000000000003','94000000-0000-0000-0000-000000000004','aktif');
insert into public.competencies (id, village_id, kode, nama, fase)
values ('96000000-0000-0000-0000-000000000004', null, 'UJI-PBL-1', 'Kompetensi uji pembalik', 'D');
insert into public.course_competencies (course_id, competency_id, skk) values
 ('94000000-0000-0000-0000-000000000003','96000000-0000-0000-0000-000000000004', 2.00),
 ('94000000-0000-0000-0000-000000000004','96000000-0000-0000-0000-000000000004', 2.00);
insert into public.rubrics (id, competency_id, nama)
values ('97000000-0000-0000-0000-000000000003','96000000-0000-0000-0000-000000000004','Rubrik Uji Pembalik');
insert into public.rubric_levels (rubric_id, level, deskriptor)
values ('97000000-0000-0000-0000-000000000003',3,'Menguasai kompetensi uji dengan tepat');
insert into public.evidence (id, village_id, enrollment_id, competency_id, jenis, catatan, uploaded_by)
values ('97500000-0000-0000-0000-000000000002','91000000-0000-0000-0000-000000000003','95000000-0000-0000-0000-000000000003',
        '96000000-0000-0000-0000-000000000004','teks','Bukti uji untuk penerbitan SKK yang akan dibalik',
        '90000000-0000-0000-0000-0000000000c2');
insert into public.competency_verdicts (village_id, evidence_id, rubric_level, tercapai, penilai_id)
values ('91000000-0000-0000-0000-000000000003','97500000-0000-0000-0000-000000000002',3,true,
        '90000000-0000-0000-0000-0000000000c1');

-- ===================== tutor: terbit, tolak ganda, balik =====================
set role authenticated;
set request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000c1","role":"authenticated"}';

do $$ declare b public.credit_ledger; begin
  b := public.credit_award('95000000-0000-0000-0000-000000000003','96000000-0000-0000-0000-000000000004','kelas','Bukti level 3');
  insert into public._uji_pbl (uji, hasil) values ('Q1. terbitkan SKK','OK ('||b.skk||' SKK)');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q1. terbitkan SKK','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.credit_award('95000000-0000-0000-0000-000000000003','96000000-0000-0000-0000-000000000004','kelas','ulang');
  insert into public._uji_pbl (uji, hasil) values ('Q2. terbitkan lagi tanpa membalik','DILOLOSKAN');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q2. terbitkan lagi tanpa membalik','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  perform public.credit_reverse((select id from public.credit_ledger where enrollment_id='95000000-0000-0000-0000-000000000003' and pembalik_dari is null), 'salah');
  insert into public._uji_pbl (uji, hasil) values ('Q3. balik tanpa alasan memadai','DILOLOSKAN');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q3. balik tanpa alasan memadai','DITOLAK: '||sqlerrm); end $$;

do $$ declare b public.credit_ledger; begin
  b := public.credit_reverse((select id from public.credit_ledger where enrollment_id='95000000-0000-0000-0000-000000000003' and pembalik_dari is null),
        'SKK keliru: peserta belum menuntaskan asesmen akhir');
  insert into public._uji_pbl (uji, hasil) values ('Q4. balik kredit dengan alasan','OK ('||b.skk||' SKK)');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q4. balik kredit dengan alasan','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.credit_reverse((select id from public.credit_ledger where enrollment_id='95000000-0000-0000-0000-000000000003' and pembalik_dari is null), 'balik lagi');
  insert into public._uji_pbl (uji, hasil) values ('Q5. balik entri yang sudah dibalik','DILOLOSKAN');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q5. balik entri yang sudah dibalik','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  perform public.credit_reverse((select id from public.credit_ledger where pembalik_dari is not null limit 1), 'membalik entri pembalik');
  insert into public._uji_pbl (uji, hasil) values ('Q6. balik entri pembalik','DILOLOSKAN');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q6. balik entri pembalik','DITOLAK: '||sqlerrm); end $$;

-- ===================== rapor: pembalik benar-benar mengurangi =====================
reset role;

do $$ declare t numeric; begin
  select skk_diperoleh into t from public.v_competency_progress where enrollment_id='95000000-0000-0000-0000-000000000003';
  insert into public._uji_pbl (uji, hasil) values ('Q7. progres sesudah pembalik', coalesce(t::text,'TIDAK ADA BARIS')||' SKK (harus 0.00)');
end $$;

do $$ declare n int; begin
  select count(*) into n from public.v_competency_report where enrollment_id='95000000-0000-0000-0000-000000000003';
  insert into public._uji_pbl (uji, hasil) values ('Q8. rapor tidak menggandakan baris', n||' baris (harus 1)');
end $$;

-- ===================== terbit ulang sesudah koreksi (inti v0.7.3) =====================
set role authenticated;
set request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000c1","role":"authenticated"}';

do $$ declare b public.credit_ledger; begin
  b := public.credit_award('95000000-0000-0000-0000-000000000003','96000000-0000-0000-0000-000000000004','kelas','Terbit ulang sesudah asesmen akhir tuntas');
  insert into public._uji_pbl (uji, hasil) values ('Q9. terbitkan ulang sesudah pembalik','OK ('||b.skk||' SKK)');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q9. terbitkan ulang sesudah pembalik','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.credit_award('95000000-0000-0000-0000-000000000003','96000000-0000-0000-0000-000000000004','kelas','ulang ketiga');
  insert into public._uji_pbl (uji, hasil) values ('Q10. terbitkan ketiga kalinya','DILOLOSKAN');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q10. terbitkan ketiga kalinya','DITOLAK: '||sqlerrm); end $$;

reset role;

do $$ declare t numeric; begin
  select skk_diperoleh into t from public.v_competency_progress where enrollment_id='95000000-0000-0000-0000-000000000003';
  insert into public._uji_pbl (uji, hasil) values ('Q11. progres sesudah terbit ulang', coalesce(t::text,'-')||' SKK (harus 2.00)');
end $$;

-- ===================== penjagaan di tingkat tabel (v0.7.4) =====================
do $$ begin
  insert into public.credit_ledger (village_id, enrollment_id, competency_id, skk, dasar, diputuskan_oleh)
  values ('91000000-0000-0000-0000-000000000003','95000000-0000-0000-0000-000000000003','96000000-0000-0000-0000-000000000004', -1.00, 'kelas', '90000000-0000-0000-0000-0000000000c1');
  insert into public._uji_pbl (uji, hasil) values ('Q12. entri negatif tanpa penanda pembalik','DILOLOSKAN');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q12. entri negatif tanpa penanda pembalik','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.credit_ledger (village_id, enrollment_id, competency_id, skk, dasar, diputuskan_oleh, pembalik_dari)
  select village_id, enrollment_id, competency_id, -skk, dasar, diputuskan_oleh, id
    from public.credit_ledger where pembalik_dari is not null limit 1;
  insert into public._uji_pbl (uji, hasil) values ('Q13. pembalik menunjuk entri pembalik','DILOLOSKAN');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q13. pembalik menunjuk entri pembalik','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.credit_ledger (village_id, enrollment_id, competency_id, skk, dasar, diputuskan_oleh, pembalik_dari)
  select village_id, '95000000-0000-0000-0000-000000000004', competency_id, -skk, dasar, diputuskan_oleh, id
    from public.credit_ledger where enrollment_id='95000000-0000-0000-0000-000000000003' and pembalik_dari is null limit 1;
  insert into public._uji_pbl (uji, hasil) values ('Q14. pembalik menunjuk pendaftaran lain','DILOLOSKAN');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q14. pembalik menunjuk pendaftaran lain','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  insert into public.credit_ledger (village_id, enrollment_id, competency_id, skk, dasar, diputuskan_oleh, pembalik_dari)
  select village_id, enrollment_id, competency_id, -1.00, dasar, diputuskan_oleh, id
    from public.credit_ledger where enrollment_id='95000000-0000-0000-0000-000000000003' and pembalik_dari is null limit 1;
  insert into public._uji_pbl (uji, hasil) values ('Q15. nilai pembalik tidak seimbang','DILOLOSKAN');
exception when others then insert into public._uji_pbl (uji, hasil) values ('Q15. nilai pembalik tidak seimbang','DITOLAK: '||sqlerrm); end $$;

do $$ declare n int; t numeric; begin
  select count(*), sum(skk) into n, t from public.credit_ledger where enrollment_id='95000000-0000-0000-0000-000000000003';
  insert into public._uji_pbl (uji, hasil) values ('Q16. jejak buku kredit utuh', n||' baris, net '||t||' SKK');
end $$;

-- ===================== pemeriksa =====================
do $$ declare n int; contoh text; begin
  select count(*), min(uji) into n, contoh
    from public._uji_pbl
   where hasil like 'GAGAL%' or hasil like 'DILOLOSKAN%';
  if n > 0 then
    raise exception 'ADA % UJI TIDAK SESUAI HARAPAN (contoh: %)', n, contoh;
  end if;
end $$;

select uji, hasil from public._uji_pbl order by id;

-- ===================== bersihkan sesudah uji =====================
alter table public.credit_ledger disable trigger credit_ledger_no_mutation;
delete from public.villages where kode_wilayah = 'UJI-PBL';
delete from public.rubrics where nama = 'Rubrik Uji Pembalik';
delete from public.competencies where kode = 'UJI-PBL-1';
delete from auth.users where email like '%pbl2@uji.test';
drop table if exists public._uji_pbl;
alter table public.credit_ledger enable trigger credit_ledger_no_mutation;
