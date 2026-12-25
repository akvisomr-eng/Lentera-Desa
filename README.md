# Lentera Desa

Platform tata kelola desa + PKBM: transparansi anggaran, pendidikan kesetaraan, dan partisipasi warga.
Database: Supabase (PostgreSQL 17 + PostGIS), region `ap-southeast-1`.

## Status

| Komponen | Status |
| --- | --- |
| Skema database v0.1 (41 tabel, PostGIS, buku besar berhash) | terpasang |
| Kebijakan RLS v0.2 (118 kebijakan baca/tulis, 22 uji peran lulus) | terpasang |
| v0.4 mempersempit kebijakan tulis: 112 kebijakan aktif (6 dicabut) | terpasang |
| v0.3 — posting jurnal, jurnal pembalik, RPC warga, verifikasi sertifikat (12 uji lulus) | terpasang |
| Fungsi Edge `sync-ingest` (sinkronisasi offline, teruji end-to-end) | terpasang |
| Fungsi Edge `verify-credential` (verifikasi publik, teruji dengan curl) | terpasang |
| v0.4 — transaksi & sertifikat lewat RPC, sinkronisasi 3 entitas, uji peran bpd (26 uji lulus) | terpasang |
| v0.5 — LMS PKBM: modul, materi, kuis, bank soal, penilaian otomatis (15 uji lulus) | terpasang |
| v0.6 — modul desa: aset, surat bernomor, pengaduan, perencanaan (15 uji lulus) | terpasang |
| v0.7 — graf kompetensi, rubrik 4 level, portofolio bukti, kredit SKK append-only, RPL, perpustakaan (24 uji lulus) | terpasang |
| v0.7.1 — benih kerangka Fase D: 1 kerangka, 5 kompetensi, 5 rubrik (20 level), 15 indikator | terpasang |
| v0.7.2–v0.7.4 — pembalik kredit: koreksi SKK tanpa merusak append-only (16 uji lulus) | terpasang |
| v0.7.5–v0.7.6 — menutup kebijakan lama yang membocorkan bukti belajar (66 uji RLS per peran lulus) | terpasang |
| **Dasbor manajemen PKBM & desa** (`app/`, 22 layar, mode demo) | jalan |
| **Fungsi Edge `app-api`** — jalur tulis tunggal aplikasi ke 24 aksi RPC (17 uji HTTP + 24 uji alur v0.7 + 66 uji RLS per peran lulus) | terpasang |
| Dasbor tersambung ke Supabase: login, baca surat/pengaduan/aset lewat RLS, tulis lewat `app-api` | jalan |
| Prototipe tiga alur prioritas | `prototype/index.html` |
| Aplikasi menulis ke data nyata (CRUD dari peramban) | belum — semua tulis tetap lewat RPC |

Proyek Supabase: `lhhqqffnxnqlgzjgsaua` — **66 tabel**, **159 kebijakan RLS**, **8 view**, **18 migrasi**,
46 fungsi milik aplikasi. Saat ini **kosong dari data** (hanya kerangka kompetensi nasional Fase D:
1 kerangka, 5 kompetensi, 5 rubrik 4-level, 15 indikator); semua data
di dasbor adalah contoh yang tinggal di dalam berkas aplikasi.

## Struktur

```
supabase/migrations/   migrasi SQL berurutan (sumber kebenaran skema)
supabase/functions/    Edge Function: app-api (jalur tulis), sync-ingest, verify-credential
tests/                 uji RLS peran + jurnal/RPC + LMS & modul desa + kompetensi/SKK v0.7 (rollback) + uji HTTP app-api
docs/rls-matrix.md     matriks kewenangan per peran + hasil uji
docs/api.md            kontrak API fungsi Edge dan RPC
app/                   dasbor manajemen PKBM & desa (HTML+JS tanpa build, bisa dibuka langsung)
prototype/index.html   prototipe tiga alur: pendaftaran warga, kehadiran, input transaksi
```

## Prinsip yang sudah dikunci di database

1. **Pemisahan tugas** — pemohon transaksi tidak boleh menjadi penyetuju (`trg_sod`).
2. **Buku besar append-only** — `ledger_entries` menolak UPDATE/DELETE dan tidak punya kebijakan INSERT untuk API. Setiap baris membawa `prev_hash` + `payload_hash` + `hash` (SHA-256), sehingga manipulasi dapat dideteksi.
3. **Uang dan sertifikat hanya lewat RPC** — tidak ada kebijakan tulis langsung pada `transactions`, `transaction_lines`, `credentials`, dan `ledger_entries`.
4. **Isolasi desa** — setiap kebijakan RLS memakai `has_village_role(village_id, ...)`, jadi staf desa A tidak melihat apa pun dari desa B.
5. **Warga hanya melihat dirinya** — data induk (`residents`), sertifikat, dan kehadiran dibuka lewat relasi `residents.user_id = auth.uid()`.
6. **Auditor independen** — admin desa tidak bisa mengangkat atau mencabut peran `auditor`.
7. **AI tidak pernah final** — `ai_suggestions` harus ditinjau manusia dan berpindah status sebelum dipakai.
8. **Kunci jawaban tidak meninggalkan server** — naskah soal sampai ke peserta lewat `quiz_paper()` yang membuang kolom `kunci` dan penanda jawaban benar; menilai jawaban hanya bisa lewat `quiz_submit()`.
9. **Nomor surat tidak boleh dobel** — `letter_issue()` memakai kunci penasehat per desa, jadi dua permintaan bersamaan tetap mendapat nomor berurutan.
10. **Aset tidak dihapus** — penghapusbukuan hanya mengubah status dan menulis alasan di `asset_logs`.

## Menjalankan uji RLS

```bash
psql "$DATABASE_URL" -f tests/rls_matrix.sql
```

Skrip membuat desa uji, enam pengguna uji, dan data contoh **di dalam satu transaksi**, lalu `ROLLBACK` di akhir. Tidak ada data yang tertinggal.

## Migrasi

| Versi | Nama | Isi |
| --- | --- | --- |
| 20261224041051 | init_lentera_desa_v0_1 | 41 tabel, tipe enum, trigger SoD/audit/buku besar, 9 kebijakan baca, katalog kompetensi |
| 20261224042417 | rls_policies_v0_2 | fungsi bantu RLS (`is_village_member`, `is_my_resident`, `tx_is_my_draft`, dll.) |
| 20261224042427 | rls_policies_v0_2_tables | kebijakan data induk: desa, keanggotaan, keluarga, warga |
| 20261224042438 | rls_policies_v0_2_pkbm | kebijakan PKBM: kelas, pendaftaran, kehadiran, penilaian, sertifikat |
| 20261224042450 | rls_policies_v0_2_keuangan | kebijakan keuangan, tata kelola, pengawasan, notifikasi, persetujuan data |
| 20261224060000 | v0_3_posting_dan_rpc | skema `private` (kunci PII, log verifikasi), `post_ledger_entry`, `reverse_ledger_entry`, `ledger_check_chain`, `update_my_contact`, `get_my_profile`, `verify_credential` |
| 20261224070000 | v0_3_1_sync_rpc | `sync_record_event` — pencatatan event offline yang idempoten |
| 20261224080000 | v0_4_transaksi_sertifikat | RPC transaksi (buat, rincian, ajukan, putuskan, batal), RPC sertifikat (terbit, cabut); kebijakan tulis langsung dicabut |
| 20261224090000 | v0_4_1_update_draft | `transaction_update_draft` — perbaikan draf oleh pemohon |
| 20261224100000 | v0_5_pkbm_lms | tipe `lesson_kind`/`question_kind`/`attempt_status`; `course_sessions`, `modules`, `lessons`, `lesson_progress`, `quizzes`, `questions`, `question_options`, `quiz_attempts`, `attempt_answers`; RPC `quiz_paper`/`quiz_start`/`quiz_answer`/`quiz_submit`/`lesson_complete`; view `v_course_progress` |
| 20261224110000 | v0_6_desa_modul | `village_officials`, `assets`, `asset_logs`, `letters`, `complaints`, `plan_items`; RPC `letter_issue`/`complaint_respond`/`asset_dispose`; view `v_asset_summary` |
| 20261224120000 | v0_7_kompetensi_perpustakaan | 10 tabel kompetensi/bukti/kredit/RPL/perpustakaan, 9 RPC, 2 view, 20 kebijakan |
| 20261224130000 | v0_7_1_seed_kerangka_fase_d | benih kerangka Fase D (5 kompetensi, 5 rubrik/20 level, 15 indikator), idempoten |
| 20261224140000 | v0_7_2_pembalik_kredit | `credit_ledger.pembalik_dari`, constraint tanda SKK, `credit_reverse`, view rapor dihitung ulang |
| 20261224150000 | v0_7_3_terbit_ulang_setelah_pembalik | `credit_award` mengizinkan terbit ulang setelah pembalik, dijaga `pg_advisory_xact_lock` |
| 20261224160000 | v0_7_4_penjaga_pembalik | trigger `credit_ledger_cek_pembalik`: sejenis, bukan pembalik, nilai tepat kebalikan |
| 20261224170000 | v0_7_5_sempitkan_kebijakan_evidence | tiga kebijakan lama `evidence` disempitkan ke baris warisan + trigger `evidence_cek_pemilik` |
| 20261224180000 | v0_7_6_penjaga_bukti_hanya_jalur_peramban | penjagaan bukti hanya untuk jalur peramban, supaya migrasi & service role tetap jalan |

## Yang sengaja belum dibuat

- **Baru tiga modul yang punya tombol tulis.** Surat, pengaduan, dan aset sudah menulis lewat `app-api`; transaksi, sertifikat, dan kuis sudah tersedia di `app-api` tetapi layarnya masih menampilkan data contoh. Modul lain (anggaran, RKP, indikator) masih contoh.
- **Belum ada layar peserta.** Alur mengerjakan kuis (peserta) belum punya antarmuka; RPC-nya sudah ada dan sudah diuji lewat HTTP.
- **Uji peramban otomatis di CI.** Pemeriksaan 15 layar dilakukan manual dengan Playwright, belum masuk pipeline.
- **Tanda tangan kriptografis sertifikat** belum ada; `payload_json` masih bisa dipalsukan oleh yang punya akses tulis database.
- **Status tahun anggaran** (draf → ditetapkan) belum punya RPC sendiri.
- **Entitas sinkronisasi** baru tiga (`attendance_records`, `assessments`, `assessment_scores`).
- **Parameter opsional RPC** harus dipanggil dengan nama (aman untuk PostgREST, berbahaya bila dipanggil posisional dari `psql`).

## Mulai dari nol di Windows (tanpa repo)

Kalau komputer Anda belum punya repo ini, jangan jalankan `scripts\Connect-Lentera.ps1` —
berkas itu ada **di dalam** repo. Pakai berkas tunggal `Lentera-Setup.ps1` yang membawa
seluruh riwayat repo di dalamnya:

```powershell
# dari folder tempat Lentera-Setup.ps1 diunduh
Unblock-File .\Lentera-Setup.ps1
powershell -ExecutionPolicy Bypass -File .\Lentera-Setup.ps1
```

Skrip itu menulis bundel, meng-clone repo ke `%USERPROFILE%\Lentera-Desa`, mengarahkan remote
ke GitHub, lalu mendorong seluruh riwayatnya. Bisa juga: `-Target D:\Kerja\Lentera`, `-UseSsh`,
atau `-SkipPush` (hanya menyiapkan repo lokal).

> **Jalankan satu perintah per baris.** Tanda `>>` di PowerShell artinya "baris belum selesai,
> saya menunggu lanjutannya" — itu yang terjadi bila beberapa baris ditempel sekaligus.
> Untuk keluar dari mode itu, tekan `Esc` atau kosongkan lalu Enter.

Setelah repo ada di komputer, barulah skrip di dalam repo dipakai.

## Menyambungkan GitHub & Supabase (sekali saja)

Supabase **sudah** tertaut: skema, migrasi, dan fungsi Edge dipasang lewat konektor Supabase.
Yang belum adalah GitHub, karena push membutuhkan kredensial milik pemilik repo.

Dari akar repo (setelah repo ada di komputer Anda — lihat bagian sebelumnya):

```powershell
# 1. periksa keadaan: alat, remote, commit, secret
.\scripts\Connect-Lentera.ps1 -Action Verify

# 2. kirim seluruh riwayat ke GitHub (pakai sesi gh bila ada; kalau tidak, minta PAT sekali)
.\scripts\Connect-Lentera.ps1 -Action Push

# 3. pasang secret CI supaya fungsi Edge ter-deploy otomatis setiap push
.\scripts\Connect-Lentera.ps1 -Action Secrets

# atau sekaligus: -Action All
```

Jalankan **satu aksi per perintah**, bukan keenamnya sekaligus.

Skrip itu menjaga kredensial: PAT diminta lewat `Read-Host -AsSecureString`, dipakai sebagai
variabel lingkungan proses, lalu dihapus bersama berkas askpass sementara. Tidak ada token yang
ditulis ke disk, ke riwayat PowerShell, atau ke repo.

Setelah langkah 3, `.github/workflows/deploy.yml` men-deploy `app-api`, `sync-ingest`, dan
`verify-credential` setiap ada perubahan di `supabase/functions/`. Migrasi **sengaja tidak** otomatis:
`supabase db push` hanya jalan lewat tombol *Run workflow* dengan `push_migrations` dicentang, karena
perubahan skema produksi tidak boleh terjadi tanpa sengaja.

Tanpa GitHub pun pekerjaan bisa jalan dari mesin ini: `scripts/bundle.sh` (atau `-Action Bundle`)
membuat `artifacts/lentera-desa-<sha>.bundle` yang bisa di-`git clone` di mana saja.

## Alur kerja uji

```bash
psql "$DATABASE_URL" -f tests/rls_matrix.sql          # 22 uji peran, rollback
psql "$DATABASE_URL" -f tests/ledger_rpc_test.sql     # 12 uji jurnal/RPC, rollback
psql "$DATABASE_URL" -f tests/transaction_rpc_test.sql # 26 uji transaksi/sertifikat/bpd, rollback
psql "$DATABASE_URL" -f tests/lms_desa_test.sql        # 15 uji LMS PKBM + modul desa, rollback
psql "$DATABASE_URL" -f tests/v07_kompetensi_test.sql  # 24 uji kompetensi/rubrik/SKK/RPL/perpustakaan, rollback
psql "$DATABASE_URL" -f tests/v07_2_pembalik_test.sql  # 16 uji pembalik kredit (koreksi SKK), bersihkan diri sendiri
psql "$DATABASE_URL" -f tests/rls_v07_matrix.sql       # 66 uji RLS per peran (tutor/peserta/warga/staf lain/orang luar)
psql "$DATABASE_URL" -f tests/cek_keadaan.sql           # potret keadaan DB; gagal bila trigger proteksi nonaktif
tests/app_api_e2e.sh                                  # 17 uji HTTP app-api dengan JWT sungguhan
node tests/app_render_test.js                           # 22 layar dasbor dirender tanpa peramban
```

Skrip bantu (semuanya jalan tanpa jaringan kecuali yang menyebut URL):

| Skrip | Kegunaan |
| --- | --- |
| `scripts/build_app.py` | menyusun ulang `app/lentera-desa.html` dari `app.js` + `index.html`; `--cek` memastikan berkas tunggal sinkron |
| `scripts/cek_migrasi.py` | 14 digit, unik, berurutan pada nama berkas migrasi |
| `scripts/cek_rahasia.py` | memindai berkas terlacak terhadap pola kredensial rahasia |
| `scripts/cek_rpc.py` | setiap `rpc:` di `app-api` harus ada sebagai `function public.<nama>(` di migrasi |
| `tests/cek_keadaan.sql` | potret keadaan DB (tabel, kebijakan, view, migrasi) + menolak bila trigger append-only/audit nonaktif |
| `scripts/siapkan_unggah.py` | membandingkan tiap berkas terlacak dengan GitHub `main` (raw), lalu menulis daftar unggah + zip |

## Dasbor aplikasi

```bash
cd app && python3 -m http.server 4173   # buka http://localhost:4173
```

22 layar: dasbor, kelas & program, kurikulum & materi, kuis & bank soal, peserta & kemajuan, kehadiran,
sertifikat, **graf kompetensi, portofolio bukti, penilaian rubrik, buku kredit SKK, RPL & pengalaman,
rapor kompetensi, perpustakaan**, anggaran & realisasi, transaksi & jurnal, aset desa, surat & layanan,
pengaduan warga, perencanaan (RKP), indikator desa, koneksi. Tanpa build tool dan tanpa CDN — satu berkas HTML, satu CSS,
satu JS, sehingga bisa dibuka langsung dari sistem berkas atau disajikan sebagai situs statis.

![Dasbor Lentera Desa](docs/gambar/dasbor.png)

![Surat dengan data nyata](docs/gambar/surat-nyata.png)

Mode bawaan adalah **demo**: angka diambil dari data contoh di dalam `app/app.js`, dan setiap tombol aksi
menjelaskan RPC mana yang akan dipanggil di server. Menu **Koneksi & data** mengarahkan aplikasi ke proyek Supabase sendiri (URL + anon key + login).
Setelah masuk, status di bilah atas berubah menjadi **Data nyata**: daftar surat, pengaduan, dan aset
dibaca langsung dari tabel lewat RLS, dan tombol aksinya memanggil Edge Function `app-api` → RPC.
Tidak ada INSERT dari peramban, dan pesan penolakan yang muncul adalah pesan Postgres asli
(mis. *"Hanya sekretaris atau admin desa yang boleh menerbitkan nomor surat"*).
