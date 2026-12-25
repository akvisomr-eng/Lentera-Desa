# Matriks kewenangan RLS — v0.2

Berlaku sejak migrasi `rls_policies_v0_2*` (24 Des 2026). Total **118 kebijakan** pada 40 tabel ber-RLS.
Semua kebijakan dibatasi desa: akses hanya berlaku pada desa tempat pengguna terdaftar
(`has_village_role(village_id, ...)` untuk staf, `residents.user_id = auth.uid()` untuk warga).

## Peran dan kewenangannya

| Domain | Baca | Tulis | Tidak boleh |
| --- | --- | --- | --- |
| **Data induk** (desa, KK, warga) | admin_desa, kepala_pkbm, kader (penuh); warga (dirinya); staf (KK desanya) | admin_desa, kader | tutor/bendahara/bpd membaca NIK warga |
| **Keanggotaan** (`village_members`) | admin_desa, kepala_desa, auditor, diri sendiri | admin_desa, kecuali peran `auditor` | admin mengangkat/mencabut auditor |
| **PKBM** (program, kelas, kompetensi) | seluruh staf + warga desa; katalog nasional dibaca semua | kepala_pkbm, admin_desa | tutor mengubah kurikulum |
| **Pendaftaran** (`enrollments`) | kepala_pkbm, tutor, kader, warga terkait | kepala_pkbm, tutor (ubah), kader (daftar) | warga mengubah status kelulusan |
| **Kehadiran** | kepala_pkbm, tutor, kader, warga terkait | kepala_pkbm, tutor, kader + `recorded_by = auth.uid()` | warga mencatat kehadiran sendiri |
| **Penilaian** | kepala_pkbm, tutor, kader, warga terkait | kepala_pkbm, tutor | warga mengubah nilainya |
| **Portofolio** | pemilik, kepala_pkbm, tutor, kader, admin_desa | pemilik, kepala_pkbm, tutor, kader | — |
| **Sertifikat** | pemilik, kepala_pkbm, admin_desa; publik hanya lewat RPC `verify_credential` | **hanya lewat RPC** `issue_credential` / `revoke_credential` | menulis/mengubah sertifikat langsung; `anon` membaca tabel `credentials` |
| **Penetapan peran `bpd`** | bpd membaca transaksi, buku besar, dokumen tata kelola | — | membuat/mengubah/memutuskan transaksi keuangan |
| **Anggaran** (`budget_years`, `budget_lines`) | seluruh staf + warga desa (transparansi) | admin_desa, sekretaris_desa; kepala_desa (ubah status) | tutor/bendahara mengubah pagu |
| **Vendor** | bendahara, sekretaris_desa, verifikator, kepala_desa, auditor | bendahara, sekretaris_desa | — |
| **Transaksi** | bendahara, verifikator, kepala_desa, bpd, auditor, sekretaris_desa | **hanya lewat RPC** (v0.4): buat/perbaiki draf miliknya, ajukan; verifikator/kepala_desa memutuskan | UPDATE/INSERT baris langsung (kebijakan tulis sudah dicabut); memutuskan transaksi sendiri |
| **Baris transaksi** | mengikuti hak baca transaksi induk | **hanya lewat RPC** `transaction_set_lines` | menulis baris langsung |
| **Lampiran transaksi** | mengikuti hak baca transaksi induk | bendahara pada draf miliknya | menghapus lampiran setelah diajukan |
| **Persetujuan** (`approvals`) | mengikuti hak baca transaksi induk | verifikator, kepala_desa; `approver_id = auth.uid()` | menyetujui transaksi sendiri (trigger `trg_sod`) |
| **Buku besar** (`ledger_entries`) | bendahara, verifikator, kepala_desa, bpd, auditor | **tidak ada jalur tulis API** — hanya fungsi security definer + trigger hash | INSERT/UPDATE/DELETE langsung |
| **Proyek & bukti** | seluruh staf + warga desa | admin_desa, sekretaris_desa (proyek); kader, tutor, warga (bukti) | — |
| **Usulan warga** | staf terkait + warga desa | warga: hanya atas namanya sendiri, selama `diajukan`; staf: ubah status | mengusulkan atas nama orang lain |
| **Dukungan & suara** | warga terkait, staf desa | warga: atas namanya sendiri, di musyawarah desanya | memilih dua kali (primary key) |
| **Musyawarah & notulen** | seluruh staf + warga desa | admin_desa, sekretaris_desa | — |
| **Anomali** | verifikator, auditor, bendahara, kepala_desa, admin_desa | auditor & verifikator meninjau (`reviewed_by`) | membuat flag manual (dibuat mesin) |
| **Saran AI** | admin_desa, kepala_desa, kepala_pkbm, sekretaris_desa | peninjau memutuskan `diterima`/`ditolak` | memakai saran berstatus `pending_review` |
| **Audit log** | auditor, admin_desa | tidak ada (ditulis trigger security definer) | mengubah/menghapus jejak audit |
| **Notifikasi** | hanya milik sendiri | pengirim: admin_desa, sekretaris_desa, bendahara, kepala_pkbm | membaca notifikasi orang lain |
| **Persetujuan data** (`consent_records`) | pemilik data, admin_desa, kepala_pkbm | hanya warga yang bersangkutan | staf memberi persetujuan atas nama warga |
| **Verifikasi sertifikat** | kepala_pkbm, admin_desa, auditor | publik/anon boleh mencatat percobaan verifikasi | — |

## Hasil uji peran (24 Des 2026)

Dijalankan lewat `tests/rls_matrix.sql` dalam satu transaksi yang dibatalkan — **22/22 sesuai harapan**,
tidak ada data uji yang tertinggal (diverifikasi: 0 desa, 0 pengguna, 0 transaksi, 0 baris audit).

| # | Uji | Harapan | Hasil |
| --- | --- | --- | --- |
| B1 | bendahara membuat draf transaksi | OK | OK |
| B2 | bendahara menyetujui transaksi sendiri | ditolak | ditolak trigger SoD |
| B3 | bendahara mengubah draf sendiri | OK | 1 baris |
| B4 | bendahara mengajukan transaksi | OK | 1 baris |
| B5 | bendahara mengubah setelah diajukan | 0 baris | 0 baris |
| B6 | bendahara menulis jurnal buku besar langsung | ditolak | ditolak RLS |
| V1 | verifikator membuat transaksi | ditolak | ditolak RLS |
| V2 | verifikator menyetujui transaksi bendahara | OK | OK |
| T1 | tutor mencatat kehadiran | OK | OK |
| T2 | tutor membaca data induk warga | 0 baris | 0 baris |
| T3 | tutor menambah mata anggaran | ditolak | ditolak RLS |
| W1 | warga membaca data induk warga | 1 baris | 1 baris |
| W2 | warga membuat transaksi | ditolak | ditolak RLS |
| W3 | warga mencatat kehadiran sendiri | ditolak | ditolak RLS |
| W4 | warga mengusulkan atas namanya | OK | OK |
| W5 | warga mengusulkan atas nama orang lain | ditolak | ditolak RLS |
| X1 | bendahara desa lain membaca transaksi desa ini | 0 baris | 0 baris |
| X2 | bendahara desa lain membaca anggaran desa ini | 0 baris | 0 baris |
| A1 | admin mengangkat auditor | ditolak | ditolak RLS |
| A2 | admin mengangkat kader | OK | OK |
| A3 | admin menambah mata anggaran | OK | OK |
| A4 | admin membaca jejak audit | ≥1 baris | 3 baris |

## Celah yang diketahui

1. **Tidak ada jalur posting jurnal.** `ledger_entries` sengaja tanpa kebijakan INSERT; fungsi security definer
   `post_ledger_entry()` perlu dibuat di v0.3, beserta uji hash chain untuk jurnal pembalik.
2. **Warga belum bisa memperbarui kontaknya sendiri.** RLS tidak bisa membatasi per kolom; perlu RPC
   `update_my_contact()` security definer agar `nik_hash`, `nik_enc`, dan `status` tidak bisa diubah sendiri.
3. **`verification_requests` terbuka untuk anon** tanpa pembatasan laju — perlu batas per IP hash di Edge Function.
4. **Peran `bpd` belum punya uji peran** di matriks (kebijakan sudah ada, belum diuji).
5. **Kebijakan tingkat baris tidak membatasi kolom** pada `transactions` (mis. `nilai` vs `status`); pembatasan
   transisi status akan lebih aman lewat trigger atau RPC.

## Uji v0.4 (24 Des 2026) — transaksi, sertifikat, peran bpd

`tests/transaction_rpc_test.sql`: **26 uji, semua sesuai harapan** (satu uji pertama gagal karena
kesalahan penulisan tes, bukan kode: nomor sertifikat diambil sebagai `anon`, yang memang tidak boleh
membaca `credentials`; setelah diperbaiki, lulus).

| # | Uji | Hasil |
| --- | --- | --- |
| B1 | bendahara membuat draf lewat RPC | OK |
| B2 | ajukan dengan jumlah rincian ≠ nilai | ditolak: *“Total rincian (1150000.00) tidak sama dengan nilai transaksi (1200000.00)”* |
| B3 | ajukan dengan rincian benar | `diajukan` |
| B4 | bendahara mengubah transaksi langsung | 0 baris (jalur ditutup) |
| B5 | bendahara memutuskan sendiri | ditolak: bukan verifikator/kepala desa |
| B6 | ajukan melebihi sisa pagu tanpa alasan | ditolak |
| B7 | ajukan melebihi pagu dengan alasan tertulis | `diajukan` |
| V1 | tolak tanpa catatan | ditolak |
| V2 | verifikator menyetujui | `disetujui` |
| V3 | memutuskan dua kali | ditolak |
| P1 | posting jurnal transaksi disetujui | 2 baris |
| P2 | batalkan transaksi yang sudah diposting | ditolak |
| P3 | batalkan transaksi yang belum diposting | `dibatalkan` |
| D1 | bpd membaca transaksi | 2 baris |
| D2 | bpd membaca buku besar | 2 baris |
| D3 | bpd membuat transaksi | ditolak |
| D4 | bpd memutuskan transaksi | ditolak |
| D5 | bpd mengubah transaksi | 0 baris |
| G1 | terbitkan sertifikat untuk peserta belum lulus | ditolak |
| G2 | terbitkan sertifikat peserta lulus | `LD/2026/0001`, aktif, 1 kompetensi |
| G3 | sertifikat kedua untuk pendaftaran sama | ditolak |
| G4 | tutor menerbitkan sertifikat | ditolak |
| G5 | cabut sertifikat | `dicabut` |
| G6 | warga membaca sertifikat miliknya | 1 baris |
| G7 | warga menulis sertifikat langsung | ditolak RLS |
| G8 | anon memverifikasi sertifikat dicabut | `dicabut`, *“Sertifikat ini sudah dicabut”* |

## Celah yang masih terbuka

1. **Parameter opsional pada RPC** (`transaction_update_draft`) harus dipanggil dengan nama. Pemanggilan posisional akan gagal memilih fungsi — PostgREST selalu memakai nama, jadi aman untuk aplikasi, tetapi berbahaya bila dipanggil dari `psql`.
2. **Perubahan status oleh kepala desa** pada `budget_years` (draf → ditetapkan) belum punya RPC sendiri.
3. **Entitas sinkronisasi** baru tiga; menambah entitas berarti menambah daftar putih di `sync-ingest` dan kebijakan tulisnya.
4. **Tanda tangan sertifikat** masih berupa baris database; belum ada tanda tangan kriptografis (mis. Ed25519) pada `payload_json`.

## Uji v0.5 & v0.6 — `tests/lms_desa_test.sql`

Dijalankan sebagai satu transaksi (`begin … rollback`) dengan `set local request.jwt.claims` dan
`set local role authenticated` per peran. **15 uji, semuanya berperilaku sesuai rancangan**; lima di
antaranya justru penolakan yang memang diharapkan.

| # | Uji | Hasil |
| --- | --- | --- |
| L1 | peserta membaca `questions` langsung | 0 baris |
| L2 | `quiz_paper` untuk 3 soal | 3 soal, `"kunci": false`, `"benar": false` (kunci tidak ikut) |
| L3 | peserta menjawab 2 benar dari 3 lalu `quiz_submit` | skor **66,67**, benar **2/3**, status `selesai` |
| L4 | peserta membuka percobaan kedua setelah selesai | berhasil (indeks unik hanya mengunci yang `berjalan`) |
| L5 | `lesson_complete` 1 dari 2 materi | kemajuan **1/2 = 50,0%** |
| L6 | peserta menyisipkan soal sendiri | **ditolak** RLS |
| D1 | `letter_issue` dua kali | `K-001/2026`, `K-002/2026`, status `terbit` |
| D2 | terbitkan ulang surat yang sudah terbit | ditolak: *“Surat berstatus terbit tidak bisa diterbitkan lagi”* |
| D3 | tanggapi pengaduan sampai selesai | `selesai` |
| D4 | hapus buku aset | `dihapusbukukan` + 1 baris `asset_logs` |
| D5 | usulan RKP | tersimpan |
| W1 | warga membaca aset | 1 baris |
| W2 | warga menerbitkan surat | **ditolak** |
| W3 | warga menanggapi pengaduan | **ditolak** |
| W4 | warga membaca pengaduan miliknya | 1 baris |

## Keadaan kebijakan setelah v0.5 + v0.6

| Ukuran | Sebelum v0.5 | Sesudah v0.6 |
| --- | --- | --- |
| Tabel di `public` | 41 | **56** |
| Kebijakan RLS | 112 | **139** |
| View | 4 | **6** |
| Tabel tanpa RLS | 1 (`spatial_ref_sys`) | 1 (`spatial_ref_sys`, milik PostGIS, tidak dipakai aplikasi) |

## Jalur tulis aplikasi (v0.6.1)

Aplikasi web memakai satu Edge Function, `app-api`, yang memanggil RPC dengan **token pengguna**.
Konsekuensinya semua baris di matriks ini tetap berlaku untuk aplikasi: peran `warga` yang menekan
tombol "Terbitkan nomor" di layar tetap ditolak oleh `letter_issue()` (HTTP 403), bukan sekadar
disembunyikan tombolnya. Uji peramban memakai akun uji `sekretaris@uji.test` dan `warga@uji.test`
memastikan hal itu (lihat `docs/api.md` §9).

## v0.7 — kompetensi, kredit SKK, RPL, perpustakaan

| Objek | Siapa boleh baca | Siapa boleh tulis | Catatan |
| --- | --- | --- | --- |
| `competency_frameworks` | semua authenticated bila `village_id is null` (kerangka nasional); anggota desa untuk kerangka desa | kepala PKBM, admin desa (hanya baris desanya) | kerangka nasional hanya lewat migrasi |
| `competencies` (kolom baru) | kebijakan v0.2 dipakai apa adanya: nasional terbaca semua | kepala PKBM, admin desa | kolom `fase` dibatasi A–F |
| `competency_indicators` | pembaca kompetensi | `can_manage_competency()` = kepala PKBM/tutor/admin | indikator ≥ 5 karakter |
| `rubrics`, `rubric_levels` | **peserta juga boleh membaca** — penilaian transparan | `can_manage_competency()` | deskriptor ≥ 10 karakter |
| `evidence` (bukti belajar) | staf PKBM semua; peserta hanya bukti miliknya; bukti non-belajar tetap `can_access_village` | tulis hanya lewat `evidence_submit` | tidak ada kebijakan INSERT untuk bukti belajar |
| `competency_verdicts` | staf PKBM; peserta melihat verdict atas buktinya | hanya `verdict_record` (staf) | satu bukti satu verdict |
| `credit_ledger` | staf PKBM; peserta melihat kreditnya | `credit_award` (terbit) dan `credit_reverse` (pembalik, staf) | UPDATE/DELETE ditolak trigger; INSERT pembalik dijaga trigger `credit_ledger_cek_pembalik` |
| `rpl_claims` | staf PKBM; warga melihat klaimnya | klaim lewat `rpl_claim_submit`, keputusan lewat `rpl_decide` | — |
| `library_items` | anggota desa (`can_access_village`) | kepala PKBM, admin desa, sekretaris desa, tutor | stok ≥ 0 |
| `library_loans` | staf PKBM; peminjam melihat pinjamannya | hanya `library_borrow` / `library_return` | satu salinan aktif per judul |
| `reading_progress` | pemilik progres; staf PKBM desa itu | pemilik progres | persen 0–100 |
| `v_competency_progress`, `v_competency_report` | mengikuti RLS tabel di bawahnya | — | `security_invoker = true` |

Pengujian (24 pemeriksaan, `tests/v07_kompetensi_test.sql`, rollback di akhir):

| Uji | Harapan | Hasil nyata |
| --- | --- | --- |
| A1 | orang luar membaca buku kredit | **0 baris** |
| A2 | orang luar membaca katalog desa lain | **0 baris** |
| K1–K2 | ubah / hapus `credit_ledger` | **ditolak** trigger append-only |
| Q1–Q16 | koreksi kredit (`tests/v07_2_pembalik_test.sql`) | terbit 2,00 · ganda ditolak · balik −2,00 · balik-ganda ditolak · terbit ulang 2,00 · pembalik menunjuk orang lain / pembalik lain / nilai tak seimbang **ditolak** |
| P1–P3 | bukti teks 5 huruf · unggah bukti · peserta menilai sendiri | ditolak · **OK** · ditolak |
| T1–T5 | verdict 3 · nilai ulang · SKK 2,00 · kredit ganda · SKK tanpa bukti | OK · ditolak · OK · ditolak · ditolak |
| R1–R5 | klaim RPL · tolak tanpa alasan · terima · putus 2× · SKK RPL 1,50 | OK · ditolak · OK · ditolak · OK |
| S1–S5 | tambah koleksi · pinjam (stok 0) · pinjam salinan kedua · kembali (stok 1) · progres baca | OK · OK · ditolak · OK · OK |
| R6–R7 | rapor SKK diperoleh/kelas · level rubrik & ketercapaian | **3,50/3,50 (2 baris)** · **level 3 tercapai true** |

### Matriks per peran — 66 pemeriksaan (`tests/rls_v07_matrix.sql`)

Lima wajah diuji terhadap seluruh kebijakan v0.7: **T** tutor desa A, **P** peserta desa A,
**W** warga desa A tanpa pendaftaran, **B** kepala PKBM desa B, **X** orang luar.

| Peran | Pemeriksaan | Sesuai harapan |
| --- | ---: | ---: |
| T — tutor desa A | 18 | 18 |
| P — peserta desa A | 20 | 20 |
| W — warga desa A | 12 | 12 |
| B — kepala PKBM desa B | 9 | 9 |
| X — orang luar | 7 | 7 |
| **Jumlah** | **66** | **66** |

Pemeriksa mencatat hasil nyata: jumlah baris untuk pembacaan, dan **SQLSTATE** untuk penolakan
(`42501` = ditolak RLS, `23505` = bentrok kunci unik) — jadi "ditolak" tidak bisa tertukar dengan
"gagal karena hal lain".

### Temuan nyata dari matriks ini: kebijakan lama menang (v0.7.5)

Tabel `evidence` dipakai dua zaman: bukti proyek/transaksi (v0.1) dan bukti belajar (v0.7).
Tiga kebijakan lama ber-peran `public` masih aktif dan **OR** dengan kebijakan baru, sehingga yang
lebih longgar menang:

| Kebijakan lama | Akibat sebelum v0.7.5 |
| --- | --- |
| `evidence_select` `using can_access_village(village_id)` | **warga desa bisa membaca seluruh bukti belajar, termasuk milik peserta lain** |
| `evidence_insert` `with check uploaded_by = auth.uid() AND (peran OR is_village_resident)` | **warga bisa menyisipkan bukti ke pendaftaran ORANG LAIN**, melewati `evidence_submit` (tanpa cek panjang catatan, sha256, dan pemetaan kompetensi) |
| `evidence_delete` | penghapusan bukti belajar oleh peran desa |

Penutupnya: kebijakan lama **disempitkan ke baris warisan** (`enrollment_id is null`), ditambah
trigger `evidence_cek_pemilik` sebagai lapis kedua. v0.7.6 menyempurnakan trigger agar hanya
berlaku pada jalur peramban (`authenticated`/`anon`) — versi pertama v0.7.5 ikut memblokir migrasi
dan service role.

Pemeriksaan penjaga: W11 (warga baca bukti orang lain → **0 baris**), P16–P18 (bukti ke pendaftaran
orang lain lewat jalur langsung maupun RPC → **ditolak 42501**), P19–P20 (bukti sendiri lewat RPC →
**berhasil**).

### Keadaan kebijakan setelah v0.7.6

| Ukuran | Sebelum v0.7 | Sesudah v0.7.6 |
| --- | --- | --- |
| Tabel di `public` | 56 | **66** |
| Kebijakan RLS | 139 | **159** (160 di v0.7 → 3 lama diganti 2 sempit) |
| Migrasi | 11 | **18** |
| View | 6 | **8** |
| Tabel tanpa RLS | 1 (`spatial_ref_sys`) | 1 (`spatial_ref_sys`, milik PostGIS) |
