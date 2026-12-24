-- Uji v0.5 (PKBM/LMS) dan v0.6 (modul desa)
-- psql "$DATABASE_URL" -f tests/lms_desa_test.sql    (rollback di akhir)

begin;
create table public._v56 (uji text, hasil text);
grant insert, select on public._v56 to authenticated;

insert into auth.users (id, instance_id, aud, role, email, encrypted_password, email_confirmed_at, created_at, updated_at) values
 ('20000000-0000-0000-0000-0000000000a1','00000000-0000-0000-0000-000000000000','authenticated','authenticated','pkbm@uji.test', extensions.crypt('u', extensions.gen_salt('bf')), now(), now(), now()),
 ('20000000-0000-0000-0000-0000000000a2','00000000-0000-0000-0000-000000000000','authenticated','authenticated','tutor@uji.test', extensions.crypt('u', extensions.gen_salt('bf')), now(), now(), now()),
 ('20000000-0000-0000-0000-0000000000a3','00000000-0000-0000-0000-000000000000','authenticated','authenticated','warga@uji.test', extensions.crypt('u', extensions.gen_salt('bf')), now(), now(), now()),
 ('20000000-0000-0000-0000-0000000000a4','00000000-0000-0000-0000-000000000000','authenticated','authenticated','sekretaris@uji.test', extensions.crypt('u', extensions.gen_salt('bf')), now(), now(), now()),
 ('20000000-0000-0000-0000-0000000000a5','00000000-0000-0000-0000-000000000000','authenticated','authenticated','admin@uji.test', extensions.crypt('u', extensions.gen_salt('bf')), now(), now(), now());

insert into public.villages (id, kode_wilayah, nama) values ('30000000-0000-0000-0000-000000000001','UJI-056','Desa Uji Lima Enam');
insert into public.village_members (village_id, user_id, role) values
 ('30000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-0000000000a1','kepala_pkbm'),
 ('30000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-0000000000a2','tutor'),
 ('30000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-0000000000a4','sekretaris_desa'),
 ('30000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-0000000000a5','admin_desa');
insert into public.residents (id, village_id, user_id, nik_hash, nama)
values ('40000000-0000-0000-0000-0000000000b1','30000000-0000-0000-0000-000000000001','20000000-0000-0000-0000-0000000000a3','nik-56','Warga Uji');
insert into public.courses (id, village_id, nama) values ('50000000-0000-0000-0000-0000000000c1','30000000-0000-0000-0000-000000000001','Paket B Uji');
insert into public.enrollments (id, village_id, resident_id, course_id)
values ('60000000-0000-0000-0000-0000000000d1','30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-0000000000b1','50000000-0000-0000-0000-0000000000c1');
insert into public.modules (id, village_id, course_id, urutan, judul) values ('70000000-0000-0000-0000-0000000000e1','30000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-0000000000c1',1,'Modul 1: Literasi');
insert into public.lessons (id, village_id, module_id, urutan, judul, isi_md) values
 ('71000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','70000000-0000-0000-0000-0000000000e1',1,'Membaca teks pendek','# Membaca'),
 ('71000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000001','70000000-0000-0000-0000-0000000000e1',2,'Menulis kalimat','# Menulis');
insert into public.quizzes (id, village_id, course_id, judul, jenis, nilai_lulus) values
 ('72000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','50000000-0000-0000-0000-0000000000c1','Kuis Modul 1','latihan',70);
insert into public.questions (id, village_id, quiz_id, urutan, jenis, pertanyaan, skor, kunci) values
 ('73000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','72000000-0000-0000-0000-000000000001',1,'pilihan_ganda','Ibu kota Provinsi Jawa Timur?',1,null),
 ('73000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000001','72000000-0000-0000-0000-000000000001',2,'benar_salah','Surabaya adalah kota pahlawan.',1,null),
 ('73000000-0000-0000-0000-000000000003','30000000-0000-0000-0000-000000000001','72000000-0000-0000-0000-000000000001',3,'jawaban_singkat','Tulis angka lima dalam huruf.',1,'lima');
insert into public.question_options (id, question_id, urutan, teks, benar) values
 ('74000000-0000-0000-0000-000000000001','73000000-0000-0000-0000-000000000001',1,'Surabaya',true),
 ('74000000-0000-0000-0000-000000000002','73000000-0000-0000-0000-000000000001',2,'Malang',false),
 ('74000000-0000-0000-0000-000000000003','73000000-0000-0000-0000-000000000002',1,'Benar',true),
 ('74000000-0000-0000-0000-000000000004','73000000-0000-0000-0000-000000000002',2,'Salah',false);

-- ===== peserta =====
set local request.jwt.claims = '{"sub":"20000000-0000-0000-0000-0000000000a3","role":"authenticated"}';
set local role authenticated;

do $$ declare n int; begin
  select count(*) into n from public.questions;
  insert into public._v56 values ('L1. peserta membaca tabel soal (kunci jawaban)','OK ('||n||' baris, harus 0)');
exception when others then insert into public._v56 values ('L1. peserta membaca tabel soal (kunci jawaban)','DITOLAK: '||sqlerrm); end $$;

do $$ declare j jsonb; n int; kunci text; begin
  j := public.quiz_paper('72000000-0000-0000-0000-000000000001');
  select count(*) into n from jsonb_array_elements(j->'soal');
  kunci := j::text;
  insert into public._v56 values ('L2. naskah soal lewat quiz_paper',
    'OK ('||n||' soal, memuat "kunci"='||(kunci like '%"kunci"%')::text||', "benar"='||(kunci like '%"benar"%')::text||')');
exception when others then insert into public._v56 values ('L2. naskah soal lewat quiz_paper','GAGAL: '||sqlerrm); end $$;

do $$ declare a uuid; h public.quiz_attempts; begin
  a := public.quiz_start('72000000-0000-0000-0000-000000000001');
  perform public.quiz_answer(a,'73000000-0000-0000-0000-000000000001','74000000-0000-0000-0000-000000000001');
  perform public.quiz_answer(a,'73000000-0000-0000-0000-000000000002','74000000-0000-0000-0000-000000000004');
  perform public.quiz_answer(a,'73000000-0000-0000-0000-000000000003',null,'  LIMA ');
  h := public.quiz_submit(a);
  insert into public._v56 values ('L3. kumpulkan kuis dinilai otomatis',
    'OK (skor '||h.skor||', benar '||h.jumlah_benar||'/'||h.jumlah_soal||', status '||h.status||')');
exception when others then insert into public._v56 values ('L3. kumpulkan kuis dinilai otomatis','GAGAL: '||sqlerrm); end $$;

do $$ declare a uuid; begin
  a := public.quiz_start('72000000-0000-0000-0000-000000000001');
  perform public.quiz_submit((select id from public.quiz_attempts where status='berjalan'));
  insert into public._v56 values ('L4. kumpulkan dua kali','DILOLOSKAN');
exception when others then insert into public._v56 values ('L4. kumpulkan dua kali','DITOLAK: '||sqlerrm); end $$;

do $$ declare p record; begin
  perform public.lesson_complete('71000000-0000-0000-0000-000000000001');
  select * into p from public.v_course_progress where enrollment_id='60000000-0000-0000-0000-0000000000d1';
  insert into public._v56 values ('L5. tandai materi selesai',
    'OK (kemajuan '||p.materi_selesai||'/'||p.materi_wajib||' = '||p.persen_selesai||'%)');
exception when others then insert into public._v56 values ('L5. tandai materi selesai','GAGAL: '||sqlerrm); end $$;

do $$ begin
  insert into public.questions (village_id, quiz_id, urutan, jenis, pertanyaan)
  values ('30000000-0000-0000-0000-000000000001','72000000-0000-0000-0000-000000000001',9,'pilihan_ganda','Soal sisipan');
  insert into public._v56 values ('L6. peserta menyisipkan soal','DILOLOSKAN');
exception when others then insert into public._v56 values ('L6. peserta menyisipkan soal','DITOLAK: '||sqlerrm); end $$;

-- ===== sekretaris: surat, pengaduan, aset, perencanaan =====
set local request.jwt.claims = '{"sub":"20000000-0000-0000-0000-0000000000a4","role":"authenticated"}';

do $$ declare l1 public.letters; l2 public.letters; begin
  insert into public.letters (id, village_id, jenis, perihal, created_by)
  values ('80000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','keterangan','Surat keterangan domisili','20000000-0000-0000-0000-0000000000a4');
  insert into public.letters (id, village_id, jenis, perihal, created_by)
  values ('80000000-0000-0000-0000-000000000002','30000000-0000-0000-0000-000000000001','keluar','Undangan musyawarah','20000000-0000-0000-0000-0000000000a4');
  l1 := public.letter_issue('80000000-0000-0000-0000-000000000001');
  l2 := public.letter_issue('80000000-0000-0000-0000-000000000002');
  insert into public._v56 values ('D1. terbitkan nomor surat otomatis','OK ('||l1.nomor||' dan '||l2.nomor||', status '||l1.status||')');
exception when others then insert into public._v56 values ('D1. terbitkan nomor surat otomatis','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.letter_issue('80000000-0000-0000-0000-000000000001');
  insert into public._v56 values ('D2. terbitkan nomor dua kali','DILOLOSKAN');
exception when others then insert into public._v56 values ('D2. terbitkan nomor dua kali','DITOLAK: '||sqlerrm); end $$;

do $$ declare c public.complaints; begin
  insert into public.complaints (id, village_id, resident_id, kategori, isi)
  values ('81000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','40000000-0000-0000-0000-0000000000b1','infrastruktur','Lampu jalan dusun Krajan mati');
  c := public.complaint_respond('81000000-0000-0000-0000-000000000001','Sudah diteruskan ke petugas, dijadwalkan pekan ini','selesai');
  insert into public._v56 values ('D3. tanggapi pengaduan','OK (status '||c.status||')');
exception when others then insert into public._v56 values ('D3. tanggapi pengaduan','GAGAL: '||sqlerrm); end $$;

do $$ declare a public.assets; n int; begin
  insert into public.assets (id, village_id, kode, nama, kategori, tahun_perolehan, nilai_perolehan)
  values ('82000000-0000-0000-0000-000000000001','30000000-0000-0000-0000-000000000001','AST-001','Laptop PKBM','peralatan',2025,7500000);
  a := public.asset_dispose('82000000-0000-0000-0000-000000000001','Rusak berat, tidak ekonomis diperbaiki');
  select count(*) into n from public.asset_logs where asset_id='82000000-0000-0000-0000-000000000001';
  insert into public._v56 values ('D4. hapus buku aset','OK (status '||a.status||', '||n||' jejak log)');
exception when others then insert into public._v56 values ('D4. hapus buku aset','GAGAL: '||sqlerrm); end $$;

do $$ begin
  insert into public.plan_items (village_id, tahun, bidang, kegiatan, pagu_indikatif, prioritas)
  values ('30000000-0000-0000-0000-000000000001',2027,'Infrastruktur','Paving jalan dusun',150000000,1);
  insert into public._v56 values ('D5. sekretaris menambah usulan RKP','OK');
exception when others then insert into public._v56 values ('D5. sekretaris menambah usulan RKP','GAGAL: '||sqlerrm); end $$;

-- ===== warga: batas kewenangan di modul desa =====
set local request.jwt.claims = '{"sub":"20000000-0000-0000-0000-0000000000a3","role":"authenticated"}';

do $$ declare n int; begin
  select count(*) into n from public.assets;
  insert into public._v56 values ('W1. warga membaca daftar aset (transparansi)','OK ('||n||' baris)');
exception when others then insert into public._v56 values ('W1. warga membaca daftar aset (transparansi)','GAGAL: '||sqlerrm); end $$;

do $$ begin
  perform public.letter_issue('80000000-0000-0000-0000-000000000002');
  insert into public._v56 values ('W2. warga menerbitkan nomor surat','DILOLOSKAN');
exception when others then insert into public._v56 values ('W2. warga menerbitkan nomor surat','DITOLAK: '||sqlerrm); end $$;

do $$ begin
  perform public.complaint_respond('81000000-0000-0000-0000-000000000001','Saya tanggapi sendiri','selesai');
  insert into public._v56 values ('W3. warga menanggapi pengaduan','DILOLOSKAN');
exception when others then insert into public._v56 values ('W3. warga menanggapi pengaduan','DITOLAK: '||sqlerrm); end $$;

do $$ declare n int; begin
  select count(*) into n from public.complaints;
  insert into public._v56 values ('W4. warga membaca pengaduan','OK ('||n||' baris, hanya miliknya)');
exception when others then insert into public._v56 values ('W4. warga membaca pengaduan','GAGAL: '||sqlerrm); end $$;

reset role;
select uji, hasil from public._v56;
rollback;
