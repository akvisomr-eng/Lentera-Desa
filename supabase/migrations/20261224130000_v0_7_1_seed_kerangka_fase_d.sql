-- v0.7.1 — Benih kerangka kompetensi Fase D + rubrik 4 level + indikator
--
-- Kenapa ada: tanpa rubrik, verdict_record() menolak menilai bukti
-- ("Kompetensi ini belum punya rubrik"). Jadi kerangka dan rubrik bukan hiasan —
-- ia syarat agar rantai bukti → penilaian → SKK → rapor bisa berjalan.
--
-- Isi benih bersifat NASIONAL (village_id null): berlaku untuk semua desa dan
-- hanya bisa diubah lewat migrasi, bukan oleh peran desa mana pun.
-- Rujukan: PP 57/2021 (SNP), Permendikbudristek 12/2024 jo. Permendikdasmen
-- 13/2025 (fase A–F), BSKAP 046/H/KR/2025 (kerangka pembelajaran).
--
-- Sifat: idempoten — menjalankan ulang tidak menggandakan apa pun.

begin;

do $$
declare
    v_fw   uuid;
    v_komp uuid;
    v_rub  uuid;
    r      record;
begin
    select id into v_fw
      from public.competency_frameworks
     where village_id is null and nama = 'Kerangka Kompetensi PKBM Fase D';

    if v_fw is null then
        insert into public.competency_frameworks (village_id, nama, dasar_hukum, versi, berlaku_dari)
        values (null,
                'Kerangka Kompetensi PKBM Fase D',
                'PP 57/2021 · Permendikbudristek 12/2024 jo. Permendikdasmen 13/2025 · BSKAP 046/H/KR/2025',
                '1', date '2025-07-01')
        returning id into v_fw;
    end if;

    -- ---------------------------------------------------- kerangka + rubrik 4 level
    for r in
        select * from (values
            ('LIT-01', 'Bahasa Indonesia', 'Membaca & memirsa', 1, 'Rubrik Membaca Teks Sederhana',
             'Masih mengeja suku kata; kalimat utuh belum terbaca',
             'Membaca lancar namun pemahaman isi teks belum tepat',
             'Membaca lancar dan menjelaskan isi teks dengan tepat',
             'Menjelaskan isi serta menilai maksud dan keandalan penulis'),
            ('LIT-02', 'Bahasa Indonesia', 'Menulis', 2, 'Rubrik Menulis Kalimat Sederhana',
             'Menulis kata lepas dengan ejaan yang belum konsisten',
             'Menulis kalimat sederhana dengan tanda baca sebagian tepat',
             'Menulis paragraf pendek dengan ejaan dan tanda baca tepat',
             'Menulis paragraf padu dan menyunting tulisannya sendiri'),
            ('NUM-01', 'Matematika', 'Bilangan', 3, 'Rubrik Operasi Hitung Dasar',
             'Menghitung bilangan satuan dengan bantuan jari atau benda',
             'Menghitung penjumlahan dan pengurangan bilangan puluhan',
             'Menghitung operasi campuran dan menerapkannya pada belanja harian',
             'Menyusun soal cerita sendiri dan memeriksa kembali hasilnya'),
            ('DIG-01', 'Literasi digital', 'Kewargaan digital', 4, 'Rubrik Layanan Publik lewat Ponsel',
             'Belum berani membuka aplikasi tanpa ditemani tutor',
             'Membuka dan memakai aplikasi dengan pendampingan tutor',
             'Mengurus layanan publik lewat ponsel secara mandiri dan benar',
             'Membantu warga lain mengurus layanan dan menjelaskan langkahnya'),
            ('FIN-01', 'Keterampilan hidup', 'Literasi finansial', 5, 'Rubrik Pencatatan Kas Rumah Tangga',
             'Menyimpan nota tanpa mencatatnya ke buku kas',
             'Mencatat pemasukan dan pengeluaran tanpa membuat rekap',
             'Mencatat dan merekap kas mingguan dengan benar',
             'Menyusun anggaran bulanan dan menjelaskan selisih rencana-realisasi')
        ) as t(kode, mapel, elemen, urutan, nama_rubrik, l1, l2, l3, l4)
    loop
        update public.competencies
           set framework_id = v_fw, fase = 'D',
               mapel = r.mapel, elemen = r.elemen, urutan = r.urutan
         where village_id is null and kode = r.kode;

        select id into v_komp
          from public.competencies
         where village_id is null and kode = r.kode;

        if v_komp is not null
           and not exists (select 1 from public.rubrics where competency_id = v_komp) then
            insert into public.rubrics (competency_id, nama)
            values (v_komp, r.nama_rubrik)
            returning id into v_rub;

            insert into public.rubric_levels (rubric_id, level, deskriptor) values
                (v_rub, 1, r.l1), (v_rub, 2, r.l2), (v_rub, 3, r.l3), (v_rub, 4, r.l4);
        end if;
    end loop;

    -- ---------------------------------------------------- indikator ketercapaian
    for r in
        select * from (values
            ('LIT-01', 1, 'Membaca nyaring teks 100–150 kata tanpa bantuan orang lain', 3),
            ('LIT-01', 2, 'Menjawab pertanyaan siapa, apa, di mana, kapan, mengapa dari teks', 3),
            ('LIT-01', 3, 'Membedakan informasi tersurat dan tersirat pada teks pendek', 4),
            ('LIT-02', 1, 'Menulis kalimat sederhana dengan huruf dan ejaan yang tepat', 3),
            ('LIT-02', 2, 'Menggunakan tanda baca titik dan koma pada tempat yang benar', 3),
            ('LIT-02', 3, 'Menyusun paragraf pendek yang padu atas satu gagasan', 4),
            ('NUM-01', 1, 'Menjumlahkan dan mengurangkan bilangan sampai dua angka', 3),
            ('NUM-01', 2, 'Menggunakan operasi hitung pada soal belanja sehari-hari', 3),
            ('NUM-01', 3, 'Memeriksa kembali hasil hitungan dan menjelaskan langkahnya', 4),
            ('DIG-01', 1, 'Membuka aplikasi layanan publik dan membaca persyaratannya', 3),
            ('DIG-01', 2, 'Mengunggah dokumen persyaratan dengan ukuran dan format benar', 3),
            ('DIG-01', 3, 'Mengenali penipuan digital dan melindungi data pribadi', 4),
            ('FIN-01', 1, 'Mencatat pemasukan dan pengeluaran harian secara berurutan', 3),
            ('FIN-01', 2, 'Merekap kas mingguan dan mencocokkannya dengan bukti nota', 3),
            ('FIN-01', 3, 'Menyusun anggaran bulanan dan menjelaskan selisihnya', 4)
        ) as t(kode, urutan, indikator, level)
    loop
        select id into v_komp
          from public.competencies
         where village_id is null and kode = r.kode;

        if v_komp is not null
           and not exists (select 1 from public.competency_indicators
                            where competency_id = v_komp and urutan = r.urutan) then
            insert into public.competency_indicators (competency_id, urutan, indikator, level)
            values (v_komp, r.urutan, r.indikator, r.level);
        end if;
    end loop;
end $$;

commit;
