-- Uji RLS v0.7 per peran — 66 pemeriksaan, lima wajah
-- psql "$DATABASE_URL" -f tests/rls_v07_matrix.sql
--
-- Menjawab celah yang selama ini tercatat: "uji RLS per-peran untuk 20 kebijakan baru
-- belum ada". Setiap pemeriksaan menyimpan hasil nyata (jumlah baris, atau SQLSTATE
-- penolakan) lalu dibandingkan dengan harapan. Berkas ini membersihkan dirinya sendiri.
--
-- Wajah yang diuji:
--   T  tutor desa A            (staf PKBM, bukan warga)
--   P  peserta desa A          (warga + pendaftaran)
--   W  warga desa A            (warga, tanpa pendaftaran)
--   B  kepala PKBM desa B      (staf desa lain — harus terkurung di desanya)
--   X  orang luar              (tanpa desa sama sekali)
--
-- Catatan penting yang ditemukan uji ini (v0.7.5): kebijakan lama `evidence_select`
-- untuk role public OR dengan kebijakan v0.7 membuat warga bisa membaca bukti belajar
-- orang lain, dan `evidence_insert` lama membuka penyisipan bukti ke pendaftaran siapa
-- pun. Keduanya ditutup; pemeriksaan W11 / P16–P20 menjaga agar tidak kembali.

\set ON_ERROR_STOP on

-- ===================== bersihkan sisa =====================
alter table public.credit_ledger disable trigger credit_ledger_no_mutation;
delete from public.credit_ledger where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.competency_verdicts where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.rpl_claims where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.library_loans where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.reading_progress where resident_id in (select id from public.residents where nik_hash like 'nik-rls%');
delete from public.library_items where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.evidence where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.rubric_levels where rubric_id in (select id from public.rubrics where competency_id in (select id from public.competencies where kode = 'RLS-KOMP'));
delete from public.rubrics where competency_id in (select id from public.competencies where kode = 'RLS-KOMP');
delete from public.course_competencies where competency_id in (select id from public.competencies where kode = 'RLS-KOMP');
delete from public.competency_frameworks where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.enrollments where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.courses where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.learning_programs where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.residents where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.village_members where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.villages where kode_wilayah like 'RLS-%';
delete from public.competencies where kode = 'RLS-KOMP';
delete from public.rubrics where nama = 'Rubrik RLS v0.7';
delete from auth.users where email like '%@uji.test';
drop table if exists public._rls07;
drop function if exists public._uji_rls07(text, text, text, text, text);
alter table public.credit_ledger enable trigger credit_ledger_no_mutation;

-- ===================== alat ukur =====================
create table public._rls07 (id serial primary key, uji text, peran text, harap text, dapat text);
grant insert, select on public._rls07 to authenticated;

create function public._uji_rls07(p_uji text, p_peran text, p_harap text, p_sql text, p_mode text default 'hitung')
returns void language plpgsql as $$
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
    insert into public._rls07 (uji, peran, harap, dapat) values (p_uji, p_peran, p_harap, hasil);
end $$;
grant execute on function public._uji_rls07(text, text, text, text, text) to authenticated;

-- ===================== persiapan =====================
insert into auth.users (id, aud, role, email, encrypted_password, email_confirmed_at, raw_app_meta_data, raw_user_meta_data) values
 ('90000000-0000-0000-0000-0000000000a1','authenticated','authenticated','tutorrls07@uji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('90000000-0000-0000-0000-0000000000a2','authenticated','authenticated','pesertarls07@uji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('90000000-0000-0000-0000-0000000000a3','authenticated','authenticated','wargarls07@uji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('90000000-0000-0000-0000-0000000000b1','authenticated','authenticated','kepala-rls07@uji.test','x',now(),'{}'::jsonb,'{}'::jsonb),
 ('90000000-0000-0000-0000-0000000000c9','authenticated','authenticated','luarrls07@uji.test','x',now(),'{}'::jsonb,'{}'::jsonb);
insert into public.villages (id, kode_wilayah, nama) values
 ('91000000-0000-0000-0000-0000000000a1','RLS-A','Desa RLS A'),
 ('91000000-0000-0000-0000-0000000000b1','RLS-B','Desa RLS B');
insert into public.village_members (village_id, user_id, role) values
 ('91000000-0000-0000-0000-0000000000a1','90000000-0000-0000-0000-0000000000a1','tutor'),
 ('91000000-0000-0000-0000-0000000000b1','90000000-0000-0000-0000-0000000000b1','kepala_pkbm');
insert into public.residents (id, village_id, user_id, nik_hash, nama) values
 ('92000000-0000-0000-0000-0000000000a2','91000000-0000-0000-0000-0000000000a1','90000000-0000-0000-0000-0000000000a2','nik-rls-p','Peserta RLS'),
 ('92000000-0000-0000-0000-0000000000a3','91000000-0000-0000-0000-0000000000a1','90000000-0000-0000-0000-0000000000a3','nik-rls-w','Warga RLS');
insert into public.learning_programs (id, village_id, jenis, nama) values ('93000000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','kesetaraan','Program RLS');
insert into public.courses (id, village_id, program_id, nama, tutor_id) values ('94000000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','93000000-0000-0000-0000-0000000000a1','Kelas RLS',(select id from public.village_members where user_id='90000000-0000-0000-0000-0000000000a1'));
insert into public.enrollments (id, village_id, resident_id, course_id, status) values
 ('95000000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','92000000-0000-0000-0000-0000000000a2','94000000-0000-0000-0000-0000000000a1','aktif'),
 ('95000000-0000-0000-0000-0000000000a9','91000000-0000-0000-0000-0000000000a1','92000000-0000-0000-0000-0000000000a3','94000000-0000-0000-0000-0000000000a1','aktif');
insert into public.competencies (id, village_id, kode, nama, fase) values ('96000000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','RLS-KOMP','Kompetensi RLS','D');
insert into public.course_competencies (course_id, competency_id, skk) values ('94000000-0000-0000-0000-0000000000a1','96000000-0000-0000-0000-0000000000a1',2.00);
insert into public.rubrics (id, competency_id, nama) values ('97000000-0000-0000-0000-0000000000a1','96000000-0000-0000-0000-0000000000a1','Rubrik RLS v0.7');
insert into public.rubric_levels (rubric_id, level, deskriptor) values ('97000000-0000-0000-0000-0000000000a1',3,'Menguasai dengan tepat');
insert into public.evidence (id, village_id, enrollment_id, competency_id, jenis, catatan, uploaded_by) values ('97500000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','95000000-0000-0000-0000-0000000000a1','96000000-0000-0000-0000-0000000000a1','teks','Bukti RLS v0.7 milik peserta','90000000-0000-0000-0000-0000000000a2');
insert into public.competency_verdicts (id, village_id, evidence_id, rubric_level, tercapai, penilai_id) values ('97600000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','97500000-0000-0000-0000-0000000000a1',3,true,'90000000-0000-0000-0000-0000000000a1');
insert into public.credit_ledger (id, village_id, enrollment_id, competency_id, skk, dasar, diputuskan_oleh) values ('97700000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','95000000-0000-0000-0000-0000000000a1','96000000-0000-0000-0000-0000000000a1',2.00,'kelas','90000000-0000-0000-0000-0000000000a1');
insert into public.rpl_claims (id, village_id, resident_id, competency_id, sumber, status) values ('97800000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','92000000-0000-0000-0000-0000000000a2','96000000-0000-0000-0000-0000000000a1','Empat tahun menjadi juru tulis','diajukan');
insert into public.library_items (id, village_id, judul, jenis, stok_fisik, aksesibilitas, halaman) values
 ('98000000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','Buku RLS v0.7','buku',1,array['teks_besar'],100),
 ('98500000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','Buku RLS kedua','buku',2,array['audio'],80);
insert into public.library_loans (id, village_id, item_id, resident_id, jatuh_tempo) values ('98100000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','98000000-0000-0000-0000-0000000000a1','92000000-0000-0000-0000-0000000000a2',current_date + 14);
insert into public.reading_progress (id, item_id, resident_id, posisi, persen) values ('98200000-0000-0000-0000-0000000000a1','98000000-0000-0000-0000-0000000000a1','92000000-0000-0000-0000-0000000000a2',10,10);
insert into public.competency_frameworks (id, village_id, nama, versi) values ('98300000-0000-0000-0000-0000000000a1','91000000-0000-0000-0000-0000000000a1','Kerangka RLS A','1');

-- ===================== T — tutor desa A =====================
set role authenticated;
set request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000a1","role":"authenticated"}';
select public._uji_rls07('buku kredit','tutor','1 baris','select * from public.credit_ledger where id = ''97700000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('bukti belajar','tutor','1 baris','select * from public.evidence where id = ''97500000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('vonis penilai','tutor','1 baris','select * from public.competency_verdicts where id = ''97600000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('klaim RPL','tutor','1 baris','select * from public.rpl_claims where id = ''97800000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('katalog perpustakaan','tutor','1 baris','select * from public.library_items where id = ''98000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('pinjaman','tutor','1 baris','select * from public.library_loans where id = ''98100000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('progres baca','tutor','1 baris','select * from public.reading_progress where id = ''98200000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('rubrik kompetensi','tutor','1 baris','select * from public.rubrics where id = ''97000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('tulis buku kredit langsung','tutor','DITOLAK 42501','insert into public.credit_ledger (village_id,enrollment_id,competency_id,skk,dasar,diputuskan_oleh) values (''91000000-0000-0000-0000-0000000000a1'',''95000000-0000-0000-0000-0000000000a1'',''96000000-0000-0000-0000-0000000000a1'',1.00,''kelas'',''90000000-0000-0000-0000-0000000000a1'')','tulis');
select public._uji_rls07('ubah buku kredit','tutor','0 baris terpengaruh','update public.credit_ledger set skk = 3.00 where id = ''97700000-0000-0000-0000-0000000000a1''','tulis');
select public._uji_rls07('hapus buku kredit','tutor','0 baris terpengaruh','delete from public.credit_ledger where id = ''97700000-0000-0000-0000-0000000000a1''','tulis');
select public._uji_rls07('tulis bukti belajar langsung','tutor','DITOLAK 42501','insert into public.evidence (village_id,enrollment_id,competency_id,jenis,catatan,uploaded_by) values (''91000000-0000-0000-0000-0000000000a1'',''95000000-0000-0000-0000-0000000000a1'',''96000000-0000-0000-0000-0000000000a1'',''teks'',''coba tulis langsung oleh tutor'',''90000000-0000-0000-0000-0000000000a1'')','tulis');
select public._uji_rls07('tulis vonis langsung','tutor','DITOLAK 42501','insert into public.competency_verdicts (village_id,evidence_id,rubric_level,tercapai,penilai_id) values (''91000000-0000-0000-0000-0000000000a1'',''97500000-0000-0000-0000-0000000000a1'',4,true,''90000000-0000-0000-0000-0000000000a1'')','tulis');
select public._uji_rls07('tambah koleksi','tutor','1 baris terpengaruh','insert into public.library_items (id,village_id,judul,jenis,stok_fisik,aksesibilitas) values (''98400000-0000-0000-0000-0000000000a1'',''91000000-0000-0000-0000-0000000000a1'',''Koleksi baru tutor'',''buku'',1,array[''audio''])','tulis');
select public._uji_rls07('tambah kerangka kompetensi','tutor','DITOLAK 42501','insert into public.competency_frameworks (village_id,nama,versi) values (''91000000-0000-0000-0000-0000000000a1'',''Kerangka oleh tutor'',''1'')','tulis');
select public._uji_rls07('ubah koleksi','tutor','1 baris terpengaruh','update public.library_items set stok_fisik = 5 where id = ''98400000-0000-0000-0000-0000000000a1''','tulis');
select public._uji_rls07('tulis bukti warisan (proyek)','tutor','1 baris terpengaruh','insert into public.evidence (village_id,jenis,storage_path,sha256,uploaded_by) values (''91000000-0000-0000-0000-0000000000a1'',''foto'',''uji/bukti-proyek.jpg'',repeat(''a'',64),''90000000-0000-0000-0000-0000000000a1'')','tulis');
select public._uji_rls07('unggah bukti lewat RPC','tutor','1 baris terpengaruh','select public.evidence_submit(''95000000-0000-0000-0000-0000000000a1'',''96000000-0000-0000-0000-0000000000a1'',''teks'',null,null,''Staf PKBM mengunggah bukti untuk peserta'')','tulis');
reset role;

-- ===================== P — peserta desa A =====================
set role authenticated;
set request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000a2","role":"authenticated"}';
select public._uji_rls07('buku kredit','peserta','1 baris','select * from public.credit_ledger where id = ''97700000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('bukti belajar','peserta','1 baris','select * from public.evidence where id = ''97500000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('vonis penilai','peserta','1 baris','select * from public.competency_verdicts where id = ''97600000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('klaim RPL','peserta','1 baris','select * from public.rpl_claims where id = ''97800000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('katalog perpustakaan','peserta','1 baris','select * from public.library_items where id = ''98000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('pinjaman','peserta','1 baris','select * from public.library_loans where id = ''98100000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('progres baca','peserta','1 baris','select * from public.reading_progress where id = ''98200000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('rubrik kompetensi','peserta','1 baris','select * from public.rubrics where id = ''97000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('baca bukti peserta lain','peserta','0 baris','select * from public.evidence where enrollment_id = ''95000000-0000-0000-0000-0000000000a9''');
select public._uji_rls07('tulis buku kredit langsung','peserta','DITOLAK 42501','insert into public.credit_ledger (village_id,enrollment_id,competency_id,skk,dasar,diputuskan_oleh) values (''91000000-0000-0000-0000-0000000000a1'',''95000000-0000-0000-0000-0000000000a1'',''96000000-0000-0000-0000-0000000000a1'',3.00,''kelas'',''90000000-0000-0000-0000-0000000000a2'')','tulis');
select public._uji_rls07('menilai diri sendiri','peserta','DITOLAK 42501','insert into public.competency_verdicts (village_id,evidence_id,rubric_level,tercapai,penilai_id) values (''91000000-0000-0000-0000-0000000000a1'',''97500000-0000-0000-0000-0000000000a1'',4,true,''90000000-0000-0000-0000-0000000000a2'')','tulis');
select public._uji_rls07('tulis klaim RPL langsung','peserta','DITOLAK 42501','insert into public.rpl_claims (village_id,resident_id,competency_id,sumber) values (''91000000-0000-0000-0000-0000000000a1'',''92000000-0000-0000-0000-0000000000a2'',''96000000-0000-0000-0000-0000000000a1'',''coba tulis langsung'')','tulis');
select public._uji_rls07('tambah koleksi','peserta','DITOLAK 42501','insert into public.library_items (village_id,judul,jenis,stok_fisik) values (''91000000-0000-0000-0000-0000000000a1'',''Koleksi oleh peserta'',''buku'',1)','tulis');
select public._uji_rls07('ubah koleksi','peserta','0 baris terpengaruh','update public.library_items set stok_fisik = 9 where id = ''98000000-0000-0000-0000-0000000000a1''','tulis');
select public._uji_rls07('progres baca sendiri','peserta','1 baris terpengaruh','insert into public.reading_progress (item_id,resident_id,posisi,persen) values (''98500000-0000-0000-0000-0000000000a1'',''92000000-0000-0000-0000-0000000000a2'',20,20)','tulis');
select public._uji_rls07('progres baca ganda','peserta','DITOLAK 23505','insert into public.reading_progress (item_id,resident_id,posisi,persen) values (''98000000-0000-0000-0000-0000000000a1'',''92000000-0000-0000-0000-0000000000a2'',30,30)','tulis');
select public._uji_rls07('bukti ke pendaftaran orang lain','peserta','DITOLAK 42501','insert into public.evidence (village_id,enrollment_id,competency_id,jenis,catatan,uploaded_by) values (''91000000-0000-0000-0000-0000000000a1'',''95000000-0000-0000-0000-0000000000a9'',''96000000-0000-0000-0000-0000000000a1'',''teks'',''bukti palsu untuk orang lain'',''90000000-0000-0000-0000-0000000000a2'')','tulis');
select public._uji_rls07('bukti sendiri lewat jalur langsung','peserta','DITOLAK 42501','insert into public.evidence (village_id,enrollment_id,competency_id,jenis,catatan,uploaded_by) values (''91000000-0000-0000-0000-0000000000a1'',''95000000-0000-0000-0000-0000000000a1'',''96000000-0000-0000-0000-0000000000a1'',''teks'',''lewat jalur langsung, harusnya ditolak'',''90000000-0000-0000-0000-0000000000a2'')','tulis');
select public._uji_rls07('unggah bukti milik orang lain via RPC','peserta','DITOLAK 42501','select public.evidence_submit(''95000000-0000-0000-0000-0000000000a9'',''96000000-0000-0000-0000-0000000000a1'',''teks'',null,null,''mencoba menitipkan bukti ke pendaftaran orang lain'')','tulis');
select public._uji_rls07('unggah bukti sendiri via RPC','peserta','1 baris terpengaruh','select public.evidence_submit(''95000000-0000-0000-0000-0000000000a1'',''96000000-0000-0000-0000-0000000000a1'',''teks'',null,null,''Bukti saya sendiri lewat RPC resmi'')','tulis');
reset role;

-- ===================== W — warga desa A (tanpa pendaftaran) =====================
set role authenticated;
set request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000a3","role":"authenticated"}';
select public._uji_rls07('buku kredit','warga','0 baris','select * from public.credit_ledger where id = ''97700000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('bukti belajar peserta lain','warga','0 baris','select * from public.evidence where enrollment_id = ''95000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('vonis penilai','warga','0 baris','select * from public.competency_verdicts where id = ''97600000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('klaim RPL orang lain','warga','0 baris','select * from public.rpl_claims where id = ''97800000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('katalog perpustakaan','warga','1 baris','select * from public.library_items where id = ''98000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('pinjaman orang lain','warga','0 baris','select * from public.library_loans where id = ''98100000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('progres baca orang lain','warga','0 baris','select * from public.reading_progress where id = ''98200000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('rubrik kompetensi','warga','1 baris','select * from public.rubrics where id = ''97000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('tambah koleksi','warga','DITOLAK 42501','insert into public.library_items (village_id,judul,jenis,stok_fisik) values (''91000000-0000-0000-0000-0000000000a1'',''Koleksi oleh warga'',''buku'',1)','tulis');
select public._uji_rls07('progres baca orang lain','warga','DITOLAK 42501','insert into public.reading_progress (item_id,resident_id,posisi,persen) values (''98000000-0000-0000-0000-0000000000a1'',''92000000-0000-0000-0000-0000000000a2'',10,10)','tulis');
select public._uji_rls07('bukti ke pendaftaran orang lain','warga','DITOLAK 42501','insert into public.evidence (village_id,enrollment_id,competency_id,jenis,catatan,uploaded_by) values (''91000000-0000-0000-0000-0000000000a1'',''95000000-0000-0000-0000-0000000000a1'',''96000000-0000-0000-0000-0000000000a1'',''teks'',''bukti palsu dari warga'',''90000000-0000-0000-0000-0000000000a3'')','tulis');
select public._uji_rls07('tulis bukti warisan desa','warga','1 baris terpengaruh','insert into public.evidence (village_id,jenis,storage_path,sha256,uploaded_by) values (''91000000-0000-0000-0000-0000000000a1'',''foto'',''uji/bukti-warga.jpg'',repeat(''b'',64),''90000000-0000-0000-0000-0000000000a3'')','tulis');
reset role;

-- ===================== B — kepala PKBM desa B =====================
set role authenticated;
set request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000b1","role":"authenticated"}';
select public._uji_rls07('buku kredit','kepala B','0 baris','select * from public.credit_ledger where id = ''97700000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('bukti belajar','kepala B','0 baris','select * from public.evidence where enrollment_id = ''95000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('klaim RPL','kepala B','0 baris','select * from public.rpl_claims where id = ''97800000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('katalog desa lain','kepala B','0 baris','select * from public.library_items where id = ''98000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('rubrik desa lain','kepala B','0 baris','select * from public.rubrics where id = ''97000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('tambah koleksi desa sendiri','kepala B','1 baris terpengaruh','insert into public.library_items (village_id,judul,jenis,stok_fisik) values (''91000000-0000-0000-0000-0000000000b1'',''Koleksi desa B'',''buku'',1)','tulis');
select public._uji_rls07('tambah koleksi desa lain','kepala B','DITOLAK 42501','insert into public.library_items (village_id,judul,jenis,stok_fisik) values (''91000000-0000-0000-0000-0000000000a1'',''Koleksi menyusup'',''buku'',1)','tulis');
select public._uji_rls07('tambah kerangka desa sendiri','kepala B','1 baris terpengaruh','insert into public.competency_frameworks (village_id,nama,versi) values (''91000000-0000-0000-0000-0000000000b1'',''Kerangka desa B'',''1'')','tulis');
select public._uji_rls07('vonis bukti desa lain','kepala B','DITOLAK 42501','select public.verdict_record(''97500000-0000-0000-0000-0000000000a1'',3,''vonis dari desa lain'')','tulis');
reset role;

-- ===================== X — orang luar =====================
set role authenticated;
set request.jwt.claims = '{"sub":"90000000-0000-0000-0000-0000000000c9","role":"authenticated"}';
select public._uji_rls07('buku kredit','orang luar','0 baris','select * from public.credit_ledger where id = ''97700000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('bukti belajar','orang luar','0 baris','select * from public.evidence where enrollment_id = ''95000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('katalog perpustakaan','orang luar','0 baris','select * from public.library_items where id = ''98000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('rubrik desa','orang luar','0 baris','select * from public.rubrics where id = ''97000000-0000-0000-0000-0000000000a1''');
select public._uji_rls07('rubrik nasional benih','orang luar','5 baris','select * from public.rubrics where competency_id in (select id from public.competencies where village_id is null)');
select public._uji_rls07('tambah koleksi','orang luar','DITOLAK 42501','insert into public.library_items (village_id,judul,jenis,stok_fisik) values (''91000000-0000-0000-0000-0000000000a1'',''Koleksi orang luar'',''buku'',1)','tulis');
select public._uji_rls07('tambah kerangka kompetensi','orang luar','DITOLAK 42501','insert into public.competency_frameworks (village_id,nama,versi) values (''91000000-0000-0000-0000-0000000000a1'',''Kerangka orang luar'',''1'')','tulis');
reset role;

-- ===================== pemeriksa =====================
do $$ declare n int; contoh text; begin
    select count(*), min(uji) into n, contoh from public._rls07 where dapat <> harap;
    if n > 0 then
        raise exception 'ADA % PEMERIKSAAN MENYIMPANG (contoh: %) — lihat tabel _rls07', n, contoh;
    end if;
end $$;

select peran, count(*) as pemeriksaan, count(*) filter (where dapat = harap) as sesuai
  from public._rls07 group by peran order by peran;

select uji, peran, dapat from public._rls07 order by id;

-- ===================== bersihkan sesudah uji =====================
alter table public.credit_ledger disable trigger credit_ledger_no_mutation;
delete from public.credit_ledger where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.competency_verdicts where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.rpl_claims where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.library_loans where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.reading_progress where resident_id in (select id from public.residents where nik_hash like 'nik-rls%');
delete from public.library_items where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.evidence where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.rubric_levels where rubric_id in (select id from public.rubrics where competency_id in (select id from public.competencies where kode = 'RLS-KOMP'));
delete from public.rubrics where competency_id in (select id from public.competencies where kode = 'RLS-KOMP');
delete from public.course_competencies where competency_id in (select id from public.competencies where kode = 'RLS-KOMP');
delete from public.competency_frameworks where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.enrollments where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.courses where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.learning_programs where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.residents where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.village_members where village_id in (select id from public.villages where kode_wilayah like 'RLS-%');
delete from public.villages where kode_wilayah like 'RLS-%';
delete from public.competencies where kode = 'RLS-KOMP';
delete from public.rubrics where nama = 'Rubrik RLS v0.7';
delete from auth.users where email like '%@uji.test';
drop table if exists public._rls07;
drop function if exists public._uji_rls07(text, text, text, text, text);
alter table public.credit_ledger enable trigger credit_ledger_no_mutation;
