# Peta Jalan Lentera Desa v1.0

## PKBM setara standar nasional, dengan lab lapangan AR/IoT

Dokumen ini menjawab satu pertanyaan: **fitur apa yang membuat PKBM ini benar-benar setara
standar nasional, lalu bagaimana teknologi lapangan (AR/VR, kacamata pintar, IoT) masuk tanpa
menjadi hiasan.**

Prinsip yang dipakai sejak awal: teknologi imersif adalah **lapisan terakhir**, bukan yang pertama.
Yang menentukan mutu lebih dulu adalah tiga hal yang jarang terlihat di demo: **capaian pembelajaran
yang terpetakan, bukti belajar yang sah, dan kredit kompetensi yang diakui.** AR/IoT hanya membuat
ketiganya lebih cepat dan lebih dekat ke lapangan.

---

## 1. Patokan resmi yang dipakai

| Patokan | Isi yang mengikat | Konsekuensi untuk sistem |
| --- | --- | --- |
| **PP 57/2021** (diubah PP 4/2022) | 8 Standar Nasional Pendidikan, dan **eksplisit berlaku untuk jalur nonformal / pendidikan kesetaraan** | setiap modul harus bisa dipetakan ke salah satu dari 8 standar; tidak boleh ada fitur yatim |
| **Permendikbudristek 12/2024**, diubah **Permendikdasmen 13/2025** | Kurikulum Merdeka sebagai kurikulum nasional, berlaku juga untuk PKBM | kurikulum disimpan sebagai data (KOSP), bukan tautan PDF |
| **Keputusan Kepala BSKAP 046/H/KR/2025** | Capaian Pembelajaran (CP) per fase, termasuk lampiran Paket A/B/C. Paket A → Fase A–B, Paket B → Fase C–D, Paket C → Fase E–F | sistem wajib punya **graf kompetensi per fase**, bukan daftar modul bebas |
| **SKK (satuan kredit kompetensi)** | 1 SKK ≈ 1 JP tatap muka (40 menit), 2 JP tutorial, atau 3 JP mandiri; 1 tahun ≈ 36 minggu | rapor bukan "persen selesai", tetapi **kredit kompetensi terkumpul** |
| **KKNI / SKKNI** | kualifikasi kerja untuk keterampilan vokasional | sertifikat keterampilan harus menyebut unit kompetensi, bukan hanya judul kelas |
| **RPL (rekognisi pengalaman lampau)** | pengalaman kerja/belajar sebelumnya dapat diakui | perlu jalur klaim bukti + penilai, bukan hanya peserta baru |

> Catatan: rincian angka SKK dan nomor regulasi di atas **wajib diverifikasi ulang** saat modul
> disusun bersama pengawas/pengelola PKBM. Sistem menyimpan nomor dasar hukum dan versinya sebagai
> data, supaya perubahan regulasi cukup mengganti versi, bukan membongkar aplikasi.

---

## 2. Peta 8 SNP → fitur → keadaan hari ini

| # | Standar | Kebutuhan minimum | Fitur yang menutup | Status di v0.6.1 |
| --- | --- | --- | --- | --- |
| 1 | Kompetensi lulusan | CP per fase, profil lulusan | graf kompetensi + indikator + pemetaan kelas→kompetensi | **belum** |
| 2 | Isi | cakupan materi, SKK | modul & materi ber-SKK, perpustakaan digital | sebagian (modul, materi) |
| 3 | Proses | perencanaan, pelaksanaan, penilaian proses | KOSP, jadwal pertemuan, kehadiran, jurnal tutor | sebagian (pertemuan, kehadiran) |
| 4 | Penilaian | autentik, berbasis kompetensi | rubrik, portofolio bukti, penilaian diri/antarteman, kuis adaptif | sebagian (kuis otomatis saja) |
| 5 | PTK (pendidik) | kompetensi & pengembangan tutor | profil tutor, supervisi/observasi kelas, riwayat pelatihan | **belum** |
| 6 | Sarana prasarana | inventaris & kelayakan | aset desa + log kondisi (sudah ada) + lab lapangan & perangkat IoT | sebagian (aset) |
| 7 | Pengelolaan | perencanaan, pelaporan, akuntabilitas | RKP, transaksi+jurnal, surat, pengaduan (sudah ada) + rapor & ijazah | sebagian besar |
| 8 | Pembiayaan | pagu, realisasi, transparansi | anggaran & realisasi, bantuan warga belajar (sudah ada) | sudah |

Kesimpulan peta: **standar 7–8 sudah kuat** (ini jarang dimiliki PKBM lain), **standar 1–5 masih
lubang**, dan justru itu yang menentukan apakah lulusan diakui.

---

## 3. Enam kesenjangan yang paling mendesak

1. **Tidak ada graf kompetensi.** Sekarang `courses` → `modules` → `lessons`. Tidak ada tempat untuk
   "CP Fase D, Matematika, elemen bilangan" dan tidak ada cara menyatakan "peserta ini kompeten".
2. **Tidak ada bukti belajar yang sah.** `lesson_progress` mencatat "selesai", bukan "mampu".
   Portofolio (foto kerja, video praktik, catatan lapangan) belum ada tempatnya.
3. **Penilaian belum autentik.** Kuis otomatis bagus untuk latihan, tetapi standar penilaian menuntut
   rubrik dan bukti. Nilai satu angka tidak bisa dipertanggungjawabkan.
4. **Tidak ada kredit SKK / rapor.** Sertifikat ada, tetapi tidak menyatakan unit kompetensi dan
   beban belajar.
5. **Tidak ada perpustakaan.** Bahan bacaan masih menempel di materi kelas, tidak bisa dipinjam,
   dicari, atau dibaca penyandang disleksia.
6. **Pembelajaran tidak menyentuh lapangan.** Tidak ada tempat untuk plot, alat, tugas lapangan, dan
   hasil pengukuran — padahal di situlah pendidikan vokasional PKBM punya nilai lebih.

---

## 4. Fase 1 — v0.7: fondasi yang diakui (tanpa perangkat keras)

Ini yang harus dibangun lebih dulu. Tidak butuh kacamata, tidak butuh sensor, bisa dikerjakan dan
diuji sekarang.

### 4.1 Skema usulan

```sql
-- graf kompetensi, turunan CP BSKAP per fase
competency_frameworks (id, village_id null, nama, dasar_hukum, versi, berlaku_dari)
competencies          (id, framework_id, kode, nama, fase, mapel, elemen, deskripsi)
competency_indicators (id, competency_id, urutan, indikator, level 1..4)
course_competencies   (id, course_id, competency_id, skk, wajib bool)   -- pemetaan kelas → kompetensi

-- penilaian autentik
rubrics            (id, competency_id, nama)
rubric_levels      (id, rubric_id, level, deskriptor)
evidence           (id, enrollment_id, competency_id, jenis /*teks|foto|video|audio|sensor|proyek*/,
                    uri, sha256, diambil_pada, lokasi geography(point), diunggah_oleh)
competency_verdicts(id, evidence_id, rubric_level, penilai_id, catatan, diputuskan_pada)
-- verdict hanya boleh lahir dari penilai manusia; AI mengusulkan, bukan memutuskan

-- rekognisi pengalaman lampau
rpl_claims (id, resident_id, competency_id, sumber, bukti_evidence_id, status, penilai_id)

-- rapor & kredit
credit_ledger (id, enrollment_id, competency_id, skk_diperoleh, dasar /*kelas|rpl|proyek*/,
               diputuskan_pada, diputuskan_oleh)   -- append-only, seperti buku besar keuangan

-- perpustakaan digital
library_items   (id, village_id, judul, penulis, isbn, jenis /*buku|ebook|audio|video*/,
                 lisensi, bahasa, tingkat, aksesibilitas text[] /*disleksia|tts|kontras*/,
                 berkas_uri, sha256, halaman)
library_loans   (id, item_id, resident_id, mulai, jatuh_tempo, dikembalikan, status)
reading_progress(id, item_id, resident_id, posisi, persen, terakhir)
```

### 4.2 Fitur yang menyertainya

| Fitur | Untuk standar | Catatan teknis |
| --- | --- | --- |
| Editor KOSP & CP per fase | isi, proses | versi dokumen + tanda tangan kepala PKBM |
| Rubrik + portofolio bukti | penilaian | bukti disimpan di storage dengan SHA-256; lokasi opsional untuk tugas lapangan |
| Rapor SKK otomatis | kompetensi lulusan | dari `credit_ledger` + kehadiran + verdict; satu halaman cetak |
| Rapor projek (P5) | penilaian, proses | projek lintas mapel, dinilai dengan rubrik yang sama |
| Perpustakaan digital + aksesibilitas | isi | e-book EPUB, mode disleksia, teks-ke-suara di peramban, katalog MARC-lite |
| Klaim RPL | kompetensi lulusan | pengalaman kerja warga diakui dengan bukti, bukan sekadar diwawancara |
| Supervisi tutor | PTK | observasi kelas, umpan balik, riwayat pelatihan |
| Sertifikat berbasis unit kompetensi | KKNI/SKKNI | menyambung `credentials` yang sudah ada, menambah daftar unit |

**Kriteria lulus Fase 1:** seorang warga belajar bisa menyelesaikan satu kompetensi Fase D
Matematika — bukti portofolio dinilai dengan rubrik oleh tutor, kredit SKK tercatat, dan rapor
mencetak hasilnya. Itu satu putaran penuh yang sah secara standar.

---

## 5. Fase 2 — v0.8: simulasi & asisten (masih tanpa perangkat keras khusus)

| Fitur | Isi | Alasan |
| --- | --- | --- |
| Simulasi 3D di peramban (WebGL/three.js) | laboratorium virtual: pH tanah, rangkaian listrik, pola jahit | jalan di ponsel/PC apa pun, tanpa headset |
| Digital twin plot pertanian | peta plot + riwayat tindakan + hasil panen | menjadi wadah data sebelum sensor ada |
| Kuis adaptif (IRT ringan) | soal dipilih berdasarkan kemampuan terukur | efisiensi ujian kesetaraan |
| Asisten tutor AI dengan review manusia | memakai `ai_suggestions` yang sudah ada | AI tidak pernah final, sesuai prinsip #7 |
| Papan kemajuan kompetensi | peta panas per fase/mapel per kelas | alat manajemen mutu, bukan sekadar dashboard |

---

## 6. Fase 3 — v0.9: IoT lapangan + AR di ponsel

### Arsitektur "Lab Lapangan" (lima lapisan)

```
5. Kacamata pintar     ← display + suara, cache offline, perangkat opsional
4. AR panduan kerja    ← marker/QR/geo anchor, langkah kerja di atas objek nyata
3. IoT lapangan        ← sensor tanah/cuaca/timbangan/kamera → gateway → Edge Function
2. Data & bukti        ← reading, tugas lapangan, foto, verdict  (inti sesungguhnya)
1. Kompetensi          ← graf CP + SKK + rubrik  (dibangun di Fase 1)
```

Yang membuat ini bisa dirawat bertahun-tahun: **lapisan 4 dan 5 tidak boleh menyimpan pengetahuan.**
Pengetahuan ada di lapisan 1; AR hanya memutar ulang instruksi yang sudah tersimpan sebagai data.

### Alur satu tugas lapangan (contoh: pertanian)

1. Tutor membuat `field_task` untuk kompetensi "mengelola kesuburan tanah" di plot A.
2. Sensor mengirim kelembapan & pH tiap 30 menit → `sensor_readings` (lewat Edge Function, offline-first).
3. Warga belajar datang ke plot; ponsel menampilkan lapisan AR: bagian mana yang perlu diberi kapur,
   berapa dosisnya menurut hasil pengukuran terakhir.
4. Ia melakukan tindakan, memotret sebelum/sesudah; foto + log sensor menjadi `evidence`.
5. Tutor menilai dengan rubrik level 1–4 → `competency_verdicts` → `credit_ledger`.
6. Rapor mencetak: kompetensi tercapai, SKK diperoleh, bukti tertaut, penilai bernama.

Perangkat: sensor tanah + gateway LoRa (satu gerbang melayani satu dusun), ponsel warga sebagai
perangkat AR utama. Kacamata baru masuk Fase 4, setelah polanya terbukti dengan ponsel.

### Yang dibangun di Fase 3

```sql
field_sites        (id, village_id, nama, jenis, geom geography(polygon), luas_m2)
field_devices      (id, site_id, kode, jenis, kunci_perangkat_hash, terpasang_pada)
sensor_readings    (id, device_id, direkam_pada, metrik, nilai, satuan, kualitas, sumber /*iot|manual*/)
field_tasks        (id, site_id, competency_id, judul, instruksi_md, butuh_bukti)
field_submissions  (id, task_id, enrollment_id, dikirim_pada, bukti_evidence_id, skor)
ar_scenes          (id, competency_id, anchor_jenis, konten jsonb, min_perangkat, versi)
```

Perluasan `sync-ingest`: entitas `sensor_readings`, `field_submissions`, `evidence` — semuanya
idempoten dengan `(device_id, local_seq)` seperti yang sudah jalan.

---

## 7. Fase 4 — v1.0: kacamata pintar & evaluasi dampak

- **Pilot 1–2 unit**, hanya untuk satu modul (mis. penanganan hama), bukan seluruh kurikulum.
- Peran kacamata: menampilkan langkah kerja tangan-bebas + merekam bukti dari sudut pandang peserta.
- Syarat teknis: cache modul di perangkat (lapangan sering tanpa sinyal), suara berbahasa Indonesia,
  tombol fisik untuk merekam, dan mode "tanpa kamera" untuk privasi.
- **Evaluasi dampak wajib**: bandingkan kelas dengan dan tanpa kacamata pada kompetensi yang sama.
  Kalau tidak ada bedanya, perangkat tidak dilanjutkan — ini aturan yang harus ditulis sejak awal,
  supaya pengadaan tidak berhenti jadi simbol.

---

## 8. Prinsip teknis yang tidak boleh dilanggar

1. **Offline-first.** Lapangan tanpa sinyal adalah keadaan normal, bukan kegagalan. Semua input
   lapangan masuk antrean dan disinkronkan.
2. **Perangkat bertingkat.** Satu fitur, tiga wajah: ponsel murah → tablet → kacamata. Konten
   disimpan sebagai data agar tidak perlu dibuat tiga kali.
3. **Bukti ber-hash.** Setiap foto/video/berkas bukti membawa SHA-256 dan waktu; penilaian menaut
   bukti yang tidak bisa ditukar diam-diam.
4. **Manusia memutuskan.** AI boleh mengusulkan level rubrik, tidak boleh menetapkan kredit SKK.
5. **Privasi peserta didik.** Wajah, suara, dan lokasi anak adalah data sensitif: simpan seminimal
   mungkin, beri masa simpan, dan sediakan mode tanpa kamera.
6. **Konten sebagai data, bukan aplikasi.** Menambah modul AR tidak boleh berarti merilis aplikasi baru.

---

## 9. Perangkat & biaya indikatif (perlu penawaran resmi)

| Item | Perkiraan | Catatan |
| --- | --- | --- |
| Sensor tanah (kelembapan, pH, suhu) + gateway LoRa | Rp 3–6 juta per plot | satu gateway bisa melayani beberapa plot |
| Tablet 10" tahan lapangan | Rp 2,5–4 juta/unit | untuk tutor dan kelompok, bukan satu per siswa |
| Ponsel warga | Rp 0 (BYOD) | mayoritas sudah punya; aplikasi dibuat ringan |
| Kacamata pintar (pilot) | Rp 15–40 juta/unit | 1–2 unit dulu, kelas enterprise |
| Konten simulasi 3D / AR per modul | Rp 5–15 juta atau in-house (Blender + three.js) | in-house lebih murah jangka panjang |
| Perawatan & kalibrasi sensor | Rp 1–2 juta/tahun | sering dilupakan; masukkan ke RKP |

---

## 10. Risiko & mitigasi

| Risiko | Mitigasi |
| --- | --- |
| Kacamata jadi pengadaan simbolik | aturan evaluasi dampak di Fase 4, pilot kecil, lanjut hanya bila terbukti |
| Sensor rusak / tidak dikalibrasi | jadwal kalibrasi di RKP, data manual tetap diterima (`sumber = 'manual'`) |
| Guru/tutor kewalahan | satu putaran penuh dulu (Fase 1), fitur ditambah hanya setelah dipakai |
| Asesmen jadi formalitas | rubrik wajib deskriptor; verdict butuh penilai bernama |
| Privasi anak | mode tanpa kamera, masa simpan, akses berjenjang |
| Ketergantungan vendor | konten & skema di repo ini; perangkat apa pun yang bisa memutar WebXR/HTTP diterima |

---

## 11. Yang sengaja tidak dibangun

- **VR penuh / metaverse kelas.** Biaya tinggi, bukti manfaat belajar rendah, dan membuat peserta
  justru menjauh dari lapangan yang menjadi kekuatan PKBM.
- **Ijazah di blockchain.** Tanda tangan kriptografis biasa (Ed25519) sudah cukup dan jauh lebih murah.
- **AI yang menilai akhir.** Melanggar prinsip #7 dan tidak dapat dipertanggungjawabkan ke pengawas.
- **Aplikasi native per perangkat.** Satu aplikasi web + data yang sama.

---

## 12. Urutan pengerjaan

| Fase | Versi | Isi | Butuh perangkat? |
| --- | --- | --- | --- |
| 1 | v0.7 | graf kompetensi, rubrik & portofolio, kredit SKK & rapor, perpustakaan digital, RPL, supervisi tutor | tidak |
| 1a | v0.7 ✅ | **selesai 24 Des 2026**: kerangka/CP/indikator, pemetaan kelas+SKK, rubrik 4 level, portofolio bukti,
verdict penilai, kredit SKK append-only, RPL, perpustakaan digital, rapor kompetensi, 7 layar baru.
Supervisi tutor & sertifikat Ed25519 dipindah ke v0.8. Bukti: `docs/migrasi-v0.7.md`, `tests/v07_kompetensi_test.sql`. | tidak |
| 2 | v0.8 | simulasi 3D WebGL, digital twin, kuis adaptif, asisten AI ber-review | tidak |
| 3 | v0.9 | IoT lapangan, tugas lapangan, AR di ponsel, perluasan sinkronisasi | ya (sensor) |
| 4 | v1.0 | pilot kacamata pintar + evaluasi dampak | ya (kacamata) |

Alasan urutannya sederhana: lapisan 4–5 hanya bermakna kalau lapisan 1–2 sudah ada. Kacamata yang
menampilkan modul tanpa rubrik dan tanpa kredit kompetensi hanya memindahkan kekurangan ke layar yang
lebih mahal.
