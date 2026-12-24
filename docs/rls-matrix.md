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
