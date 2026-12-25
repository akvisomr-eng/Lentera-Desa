-- Uji v0.7 — graf kompetensi, portofolio bukti, rubrik, kredit SKK, RPL, perpustakaan
-- psql "$DATABASE_URL" -f tests/v07_kompetensi_test.sql     (rollback di akhir)
--
-- Berkas ini menguji rantai yang menjadi syarat lulus v0.7:
--   satu kompetensi Fase D tuntas → bukti dinilai rubrik oleh tutor → SKK tercatat
--   → rapor mencetak.
-- Berkas juga menguji jalur yang HARUS ditolak: peserta menilai buktinya sendiri,
-- penilaian ganda, kredit ganda, perubahan buku kredit, penolakan RPL tanpa alasan,
-- dan pinjaman ganda.
--
-- Setiap baris hasil berlabel OK / DITOLAK sesuai harapan. Di akhir ada pemeriksa
-- yang menggagalkan transaksi bila ada satu saja label yang menyimpang.

begin;

create table public._v07 (uji text, hasil text);
grant insert, select on public._v07 to authenticated;

-- ===================== persiapan (sebagai pemilik) =====================
insert into auth.users (id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data) values
 ('90000000-0000-0000-0000-0000000000a1','authenticated','authenticated','tutor07@uji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('90000000-0000-0000-0000-0000000000a2','authenticated','authenticated','peserta07@uji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('90000000-0000-0000-0000-0000000000a3','authenticated','authenticated','asing07@uji.test','x',now(),'{}'::jsonb,'{}'::jsonb);

insert into public.villages (id, kode_wilayah, nama, kecamatan, kabupaten, provinsi)
values ('91000000-0000-0000-0000-000000000001','UJI-07','Desa Uji Kompetensi','Mojosari','Mojokerto','Jawa Timur');

insert into public.village_members (village_id, user_id, role)
values ('91000000-0000-0000-0000-000000000001','90000000-0000-0000-0000-0000000000a1','tutor');

insert into public.residents (id, village_id, user_id, nik_hash, nama)
values ('92000000-0000-0000-0000-000000000001','91000000-0000-0000-0000-000000000001','90000000-0000-0000-0000-0000000000a2','nik-07','Peserta Uji Tujuh');

insert into public.learning_programs (id, village_id, jenis, nama)
values ('93000000-0000-0000-0000-000000000001','91000000-0000-0000-0000-000000000001','kesetaraan','Paket B Uji');

insert into public.courses (id, village_id, program_id, nama)
values ('94000000-0000-0000-0000-000000000001','91000000-0000-0000-0000-000000000001','93000000-0000-0000-0000-000000000001','Paket B Fase D Uji');

insert into public.enrollments (id, village_id, resident_id, course_id, status)
values ('95000000-0000-0000-0000-000000000001','91000000-0000-0000-0000-000000000001','92000000-0000-0000-0000-000000000001','94000000-0000-0000-0000-000000000001','aktif');

-- kompetensi nasional (village_id null) khusus uji, supaya tidak bergantung seed
insert into public.competencies (id, village_id, kode, nama, fase, mapel, elemen)
values ('96000000-0000-0000-0000-000000000001', null, 'UJI-LIT-A', 'Membaca teks sederhana (uji)', 'D', 'Bahasa Indonesia', 'Membaca'),
       ('96000000-0000-0000-0000-000000000002', null, 'UJI-LIT-B', 'Menulis kalimat sederhana (uji)', 'D', 'Bahasa Indonesia', 'Menulis');

insert into public.course_competencies (course_id, competency_id, skk) values
 ('94000000-0000-0000-0000-000000000001','96000000-0000-0000-0000-000000000001', 2.00),
 ('94000000-0000-0000-0000-000000000001','96000000-0000-0000-0000-000000000002', 1.50);

insert into public.competency_indicators (competency_id, urutan, indikator, level)
values ('96000000-0000-0000-0000-000000000001', 1, 'Membaca nyaring teks 120 kata tanpa bantuan', 3);

insert into public.rubrics (id, competency_id, nama)
values ('97000000-0000-0000-0000-000000000001','96000000-0000-0000-0000-000000000001','Rubrik Membaca Teks Pendek');

insert into public.rubric_levels (rubric_id, level, deskriptor) values
 ('97000000-0000-0000-0000-000000000001', 1, 'Belum mampu membaca, masih mengeja suku kata'),
 ('97000000-0000-0000-0000-000000000001', 2, 'Membaca lancar namun pemahaman isi belum tepat'),
 ('97000000-0000-0000-0000-000000000001', 3, 'Membaca lancar dan menjelaskan isi teks dengan tepat'),
 ('97000000-0000-0000-0000-000000000001', 4, 'Membaca lancar, menjelaskan isi, dan menilai maksud penulis');

-- ===================== peserta: unggah bukti =====================
set local role authenticated;
set local request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000a2","role":"authenticated"}';

do $$ begin
  perform public.evidence_submit('95000000-0000-0000-0000-000000000001','96000000-0000-0000-0000-000000000001','teks',null,null,'pendek');
  insert into public._v07 values ('P1. bukti teks tanpa catatan memadai','DILOLOSKAN');
exception when others then
  insert into public._v07 values ('P1. bukti teks tanpa catatan memadai','DITOLAK: '||sqlerrm); end $$;

do $$ declare e public.evidence; begin
  e := public.evidence_submit('95000000-0000-0000-0000-000000000001','96000000-0000-0000-0000-000000000001','teks',null,null,
        'Saya membaca teks tentang layanan administrasi desa dan menuliskan intinya.');
  insert into public._v07 values ('P2. peserta mengunggah bukti teks','OK ('||e.jenis||')');
exception when others then
  insert into public._v07 values ('P2. peserta mengunggah bukti teks','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.verdict_record((select id from public.evidence limit 1), 3, 'menilai sendiri');
  insert into public._v07 values ('P3. peserta menilai buktinya sendiri','DILOLOSKAN');
exception when others then
  insert into public._v07 values ('P3. peserta menilai buktinya sendiri','DITOLAK: '||sqlerrm); end $$;

-- ===================== tutor: verdict + kredit =====================
set local request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000a1","role":"authenticated"}';

do $$ declare d public.competency_verdicts; begin
  d := public.verdict_record((select id from public.evidence where competency_id='96000000-0000-0000-0000-000000000001'), 3, 'Isi teks dijelaskan tepat');
  insert into public._v07 values ('T1. tutor menilai bukti level 3','OK (level '||d.rubric_level||', tercapai '||d.tercapai||')');
exception when others then
  insert into public._v07 values ('T1. tutor menilai bukti level 3','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.verdict_record((select id from public.evidence where competency_id='96000000-0000-0000-0000-000000000001'), 4, 'nilai ulang');
  insert into public._v07 values ('T2. menilai ulang bukti yang sama','DILOLOSKAN');
exception when others then
  insert into public._v07 values ('T2. menilai ulang bukti yang sama','DITOLAK: '||sqlerrm); end $$;

do $$ declare b public.credit_ledger; begin
  b := public.credit_award('95000000-0000-0000-0000-000000000001','96000000-0000-0000-0000-000000000001','kelas','Bukti dinilai level 3');
  insert into public._v07 values ('T3. terbitkan SKK dari bukti tercapai','OK ('||b.skk||' SKK, dasar '||b.dasar||')');
exception when others then
  insert into public._v07 values ('T3. terbitkan SKK dari bukti tercapai','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.credit_award('95000000-0000-0000-0000-000000000001','96000000-0000-0000-0000-000000000001','kelas','ulang');
  insert into public._v07 values ('T4. kredit ganda untuk kompetensi sama','DILOLOSKAN');
exception when others then
  insert into public._v07 values ('T4. kredit ganda untuk kompetensi sama','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  perform public.credit_award('95000000-0000-0000-0000-000000000001','96000000-0000-0000-0000-000000000002','kelas','belum ada bukti');
  insert into public._v07 values ('T5. SKK tanpa bukti tercapai','DILOLOSKAN');
exception when others then
  insert into public._v07 values ('T5. SKK tanpa bukti tercapai','DITOLAK: '||sqlerrm); end $$;

-- ===================== buku kredit append-only =====================
reset role;

do $$ begin
  update public.credit_ledger set skk = 99;
  insert into public._v07 values ('K1. ubah entri buku kredit','DILOLOSKAN');
exception when others then
  insert into public._v07 values ('K1. ubah entri buku kredit','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  delete from public.credit_ledger;
  insert into public._v07 values ('K2. hapus entri buku kredit','DILOLOSKAN');
exception when others then
  insert into public._v07 values ('K2. hapus entri buku kredit','DITOLAK: '||sqlerrm); end $$;

-- ===================== RPL =====================
set local role authenticated;
set local request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000a2","role":"authenticated"}';

do $$ declare c public.rpl_claims; begin
  c := public.rpl_claim_submit('96000000-0000-0000-0000-000000000002','Menulis surat resmi untuk karang taruna selama dua tahun','91000000-0000-0000-0000-000000000001');
  insert into public._v07 values ('R1. peserta mengajukan klaim RPL','OK (status '||c.status||')');
exception when others then
  insert into public._v07 values ('R1. peserta mengajukan klaim RPL','GAGAL: '||sqlerrm); end $$;

set local request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000a1","role":"authenticated"}';

do $$ begin
  perform public.rpl_decide((select id from public.rpl_claims limit 1),'tolak',null);
  insert into public._v07 values ('R2. tolak klaim RPL tanpa alasan','DILOLOSKAN');
exception when others then
  insert into public._v07 values ('R2. tolak klaim RPL tanpa alasan','DITOLAK: '||sqlerrm); end $$;

do $$ declare c public.rpl_claims; begin
  c := public.rpl_decide((select id from public.rpl_claims limit 1),'terima','Portofolio surat karang taruna memadai');
  insert into public._v07 values ('R3. terima klaim RPL','OK (status '||c.status||')');
exception when others then
  insert into public._v07 values ('R3. terima klaim RPL','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.rpl_decide((select id from public.rpl_claims limit 1),'tolak','sudah diputuskan seharusnya ditolak');
  insert into public._v07 values ('R4. putuskan klaim dua kali','DILOLOSKAN');
exception when others then
  insert into public._v07 values ('R4. putuskan klaim dua kali','DITOLAK: '||sqlerrm); end $$;

do $$ declare b public.credit_ledger; begin
  b := public.credit_award('95000000-0000-0000-0000-000000000001','96000000-0000-0000-0000-000000000002','rpl','Rekognisi pengalaman menulis');
  insert into public._v07 values ('R5. SKK dasar RPL setelah klaim diterima','OK ('||b.skk||' SKK)');
exception when others then
  insert into public._v07 values ('R5. SKK dasar RPL setelah klaim diterima','GAGAL: '||sqlerrm); end $$;

-- ===================== perpustakaan =====================
do $$ declare i public.library_items; begin
  insert into public.library_items (id, village_id, judul, jenis, stok_fisik, aksesibilitas, halaman)
  values ('98000000-0000-0000-0000-000000000001','91000000-0000-0000-0000-000000000001','Buku Bacaan Paket B','buku',1,array['audio','teks_besar'],120);
  insert into public._v07 values ('S1. tutor menambah koleksi','OK');
exception when others then
  insert into public._v07 values ('S1. tutor menambah koleksi','GAGAL: '||sqlerrm); end $$;

set local request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000a2","role":"authenticated"}';

do $$ declare l public.library_loans; n int; begin
  l := public.library_borrow('98000000-0000-0000-0000-000000000001');
  select stok_fisik into n from public.library_items where id = '98000000-0000-0000-0000-000000000001';
  insert into public._v07 values ('S2. peserta meminjam buku','OK (status '||l.status||', stok '||n||')');
exception when others then
  insert into public._v07 values ('S2. peserta meminjam buku','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.library_borrow('98000000-0000-0000-0000-000000000001');
  insert into public._v07 values ('S3. meminjam salinan kedua judul sama','DILOLOSKAN');
exception when others then
  insert into public._v07 values ('S3. meminjam salinan kedua judul sama','DITOLAK: '||sqlerrm); end $$;

do $$ declare l public.library_loans; n int; begin
  l := public.library_return((select id from public.library_loans where resident_id='92000000-0000-0000-0000-000000000001' limit 1));
  select stok_fisik into n from public.library_items where id = '98000000-0000-0000-0000-000000000001';
  insert into public._v07 values ('S4. peserta mengembalikan buku','OK (status '||l.status||', stok '||n||')');
exception when others then
  insert into public._v07 values ('S4. peserta mengembalikan buku','GAGAL: '||sqlerrm); end $$;

do $$ begin
  insert into public.reading_progress (item_id, resident_id, posisi, persen)
  values ('98000000-0000-0000-0000-000000000001','92000000-0000-0000-0000-000000000001', 12, 35.5);
  insert into public._v07 values ('S5. simpan progres baca','OK');
exception when others then
  insert into public._v07 values ('S5. simpan progres baca','GAGAL: '||sqlerrm); end $$;

-- ===================== batas RLS untuk orang luar =====================
set local request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000a3","role":"authenticated"}';

do $$ declare n int; begin
  select count(*) into n from public.credit_ledger;
  insert into public._v07 values ('A1. orang luar membaca buku kredit', case when n = 0 then 'OK (0 baris)' else 'DILOLOSKAN ('||n||' baris)' end);
exception when others then
  insert into public._v07 values ('A1. orang luar membaca buku kredit','GAGAL: '||sqlerrm); end $$;

do $$ declare n int; begin
  select count(*) into n from public.library_items;
  insert into public._v07 values ('A2. orang luar membaca katalog desa lain', case when n = 0 then 'OK (0 baris)' else 'DILOLOSKAN ('||n||' baris)' end);
exception when others then
  insert into public._v07 values ('A2. orang luar membaca katalog desa lain','GAGAL: '||sqlerrm); end $$;

-- ===================== rapor =====================
reset role;

do $$ declare t text; n int; begin
  select skk_diperoleh || '/' || skk_kelas into t
    from public.v_competency_progress where enrollment_id = '95000000-0000-0000-0000-000000000001';
  select count(*) into n from public.v_competency_report where enrollment_id = '95000000-0000-0000-0000-000000000001';
  insert into public._v07 values ('R6. rapor: SKK diperoleh / SKK kelas', t || ' (' || n || ' baris kompetensi)');
exception when others then
  insert into public._v07 values ('R6. rapor: SKK diperoleh / SKK kelas','GAGAL: '||sqlerrm); end $$;

do $$ declare l int; c boolean; begin
  select level_rubrik, tercapai into l, c
    from public.v_competency_report
   where enrollment_id = '95000000-0000-0000-0000-000000000001'
     and kode = 'UJI-LIT-A';
  insert into public._v07 values ('R7. rapor: level rubrik & ketercapaian',
    coalesce('level '||l||' tercapai '||c, 'TIDAK ADA BARIS'));
exception when others then
  insert into public._v07 values ('R7. rapor: level rubrik & ketercapaian','GAGAL: '||sqlerrm); end $$;

-- ===================== pemeriksa =====================
do $$ declare n int; contoh text; begin
  select count(*), min(uji) into n, contoh
    from public._v07
   where hasil like 'GAGAL%' or hasil like 'DILOLOSKAN%';
  if n > 0 then
    raise exception 'ADA % UJI TIDAK SESUAI HARAPAN (contoh: %)', n, contoh;
  end if;
end $$;

select uji, hasil from public._v07 order by uji;
rollback;
