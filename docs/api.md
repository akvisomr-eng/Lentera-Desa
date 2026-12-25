# API — fungsi Edge dan RPC

Base URL: `https://lhhqqffnxnqlgzjgsaua.supabase.co`

Sejak v0.4, **tidak ada jalur tulis langsung** ke `transactions`, `transaction_lines`, `credentials`, dan `ledger_entries`.
Semua perubahan uang dan sertifikat melewati fungsi security definer yang memeriksa peran, desa, dan invariannya.

## 1. `POST /functions/v1/sync-ingest`

Menerima event dari perangkat lapangan yang bekerja offline. `verify_jwt: true` — wajib membawa token pengguna.

```json
{
  "device_id": "hp-tutor-02",
  "village_id": "…",
  "events": [
    { "local_seq": 201, "entitas": "assessment_scores",
      "payload": { "assessment_id": "…", "competency_id": "…", "skor": 82 } },
    { "local_seq": 202, "entitas": "attendance_records",
      "payload": { "village_id": "…", "enrollment_id": "…", "session_date": "2026-12-22", "status": "hadir" } }
  ]
}
```

**Jawaban**

```json
{ "diterima": 2, "duplikat": 0, "gagal": [] }
```

| Aspek | Perilaku |
| --- | --- |
| Idempoten | kunci `(device_id, local_seq)`; kiriman ulang → `duplikat: n`, bukan baris ganda |
| Desa | `village_id` di **level kiriman**, bukan di setiap payload — `assessment_scores` tidak punya kolom itu |
| Identitas | `recorded_by` (kehadiran) dan `created_by` (penilaian) selalu diisi dari `sub` token |
| Entitas didukung | `attendance_records`, `assessments`, `assessment_scores` |
| Batas | maksimum 200 event per kiriman; `village_id` wajib → 400 |

**Hasil uji 24 Des 2026** (pengguna sungguhan, token asli, data uji dihapus setelahnya):

| Uji | Hasil |
| --- | --- |
| batch 3 entitas berbeda | `diterima: 2` + 1 gagal (belum ada `village_id` level kiriman) → memperbaiki desain |
| batch dengan `village_id` di level kiriman | `diterima: 2` |
| kiriman ulang identik | `duplikat: 2` |
| tanpa `village_id` | 400 `village_id wajib di level kiriman` |
| `village_id` desa lain | `gagal: "Anda bukan staf desa ini"` |
| entitas `credentials` | `gagal: "entitas belum didukung"` |
| tanpa token | 401 dari gateway |

## 2. `GET|POST /functions/v1/verify-credential`

Verifikasi sertifikat publik, tanpa login (`verify_jwt: false`).

```bash
curl "https://lhhqqffnxnqlgzjgsaua.supabase.co/functions/v1/verify-credential?nomor=LD/2026/0001"
```

```json
{ "nomor": "LD/2026/0001", "judul": "Sertifikat Paket B", "status": "dicabut",
  "nama_desa": "Desa Uji Empat", "diterbitkan": "…", "dicabut": "…",
  "pesan": "Sertifikat ini sudah dicabut" }
```

| Aspek | Perilaku |
| --- | --- |
| IP mentah | tidak disimpan; di-hash SHA-256 dengan garam `CRED_IP_SALT` |
| Batas laju | 30 percobaan/jam per IP hash → HTTP 429 |
| Nomor tak dikenal | 200 dengan `status: "tidak_ditemukan"` |
| Tabel dasar | `anon` tidak bisa membaca `credentials` sama sekali; hanya RPC ini yang bisa |

## 3. Transaksi (bendahara → verifikator)

| RPC | Siapa | Invarian yang ditegakkan |
| --- | --- | --- |
| `transaction_create_draft(p_budget_year_id, p_nomor_dokumen, p_uraian, p_nilai, p_tanggal, p_vendor_id, p_alasan_lebih_pagu)` | bendahara | desa diturunkan dari tahun anggaran; nomor dokumen unik per desa; nilai > 0; vendor harus milik desa |
| `transaction_update_draft(p_transaction_id, p_uraian, p_nilai, p_tanggal, p_vendor_id, p_alasan_lebih_pagu)` | pemohon | hanya draf miliknya; parameter opsional (pakai nama, mis. `p_nilai => …`) |
| `transaction_set_lines(p_transaction_id, p_lines)` | pemohon | hanya draf miliknya; setiap mata anggaran harus milik desa & tahun yang sama |
| `transaction_submit(p_transaction_id)` | pemohon | **jumlah rincian = nilai**; **tidak melebihi sisa pagu**, kecuali alasan lebih pagu ≥ 10 karakter |
| `transaction_decide(p_transaction_id, p_keputusan, p_catatan)` | verifikator, kepala_desa | bukan pemohon (SoD); status harus `diajukan`; penolakan wajib bercatatan |
| `transaction_cancel(p_transaction_id, p_alasan)` | pemohon, admin_desa | hanya `draf`/`diajukan`; transaksi yang sudah masuk buku besar harus lewat jurnal pembalik |

Contoh:

```bash
curl -X POST "$BASE/rest/v1/rpc/transaction_submit" \
  -H "apikey: $ANON" -H "authorization: Bearer $TOKEN" \
  -H "content-type: application/json" -d '{"p_transaction_id":"…"}'
```

## 4. Buku besar

| RPC | Siapa | Catatan |
| --- | --- | --- |
| `post_ledger_entry(p_transaction_id, p_kode_kas)` | bendahara, sekretaris_desa, admin_desa | hanya transaksi `disetujui`; berpasangan debit/kredit; posting ulang ditolak |
| `reverse_ledger_entry(p_entry_id, p_alasan)` | sama | menukar debit/kredit; alasan ≥ 5 karakter |
| `ledger_check_chain(p_village, p_tahun)` | sama + auditor | memeriksa ulang rantai hash |

## 5. Sertifikat

| RPC | Siapa | Invarian |
| --- | --- | --- |
| `issue_credential(p_enrollment_id, p_judul)` | kepala_pkbm, admin_desa | peserta harus `lulus`; satu sertifikat aktif per pendaftaran; nomor `LD/<tahun>/<urut>` dijamin unik lewat advisory lock; `payload_json` memuat kompetensi dengan skor ≥ 70 |
| `revoke_credential(p_credential_id, p_alasan)` | kepala_pkbm, admin_desa | alasan ≥ 5 karakter; sertifikat tidak pernah dihapus |

## 6. Warga dan verifikasi

| RPC | Siapa | Fungsi |
| --- | --- | --- |
| `update_my_contact(p_no_hp)` | warga | ubah nomor HP sendiri (terenkripsi), NIK tidak bisa diubah |
| `get_my_profile()` | warga | profil sendiri + nomor HP terdekripsi |
| `verify_credential(p_nomor, p_ip_hash, p_user_agent)` | anon | verifikasi + pencatatan percobaan |
| `sync_record_event(...)` | staf desa | pencatatan event sinkronisasi idempoten |

## Catatan keamanan

- Kunci enkripsi PII dibuat acak di `private.pii_key`; peran `anon`/`authenticated` tidak punya akses ke skema `private`.
- Fungsi security definer selalu memeriksa `auth.uid()` lebih dulu dan menurunkan desa dari data, bukan dari kiriman klien.
- `anon` tidak dapat membaca tabel `credentials`; verifikasi publik hanya lewat RPC dengan pembatasan laju.

## 7. Pembelajaran PKBM (v0.5)

Semua pemanggilan butuh sesi pengguna asli (bukan anon). Nama parameter wajib dipakai saat memanggil.

| RPC | Siapa | Fungsi | Invarian |
| --- | --- | --- | --- |
| `quiz_paper(p_quiz_id)` | peserta terdaftar, staf PKBM | naskah soal untuk dikerjakan | kolom `kunci` pada `questions` dan `benar` pada `question_options` **dibuang** dari keluaran |
| `quiz_start(p_quiz_id)` | peserta terdaftar | membuka satu percobaan | indeks unik parsial: hanya boleh ada **satu** percobaan `berjalan` per kuis per peserta |
| `quiz_answer(p_attempt_id, p_question_id, p_option_id, p_jawaban_text)` | pemilik percobaan | menyimpan jawaban | percobaan harus milik `auth.uid()` dan masih `berjalan`; boleh menimpa jawaban sebelum dikumpulkan |
| `quiz_submit(p_attempt_id)` | pemilik percobaan | menutup percobaan + menilai | nilai = skor didapat / total × 100 (2 desimal); pilihan ganda & benar/salah dicocokkan `option_id`, jawaban singkat dibandingkan `lower(trim(...))`; percobaan yang sudah `selesai` tidak bisa dinilai ulang |
| `lesson_complete(p_lesson_id)` | peserta terdaftar | menandai materi selesai | idempoten per pasangan peserta–materi |

Tabel dan kebijakan:

| Tabel | Baca | Tulis |
| --- | --- | --- |
| `course_sessions`, `modules`, `lessons`, `quizzes` | staf PKBM + peserta terdaftar di desa itu | staf PKBM saja |
| `questions`, `question_options` | **staf PKBM saja** — peserta menerima naskah lewat `quiz_paper()` | staf PKBM saja |
| `quiz_attempts`, `attempt_answers`, `lesson_progress` | peserta pemilik baris + staf PKBM | **hanya lewat RPC** (tidak ada kebijakan tulis) |

View `v_course_progress`: satu baris per pendaftaran, membawa jumlah materi selesai dan persentase kemajuan.

## 8. Modul desa (v0.6)

| RPC | Siapa | Fungsi | Invarian |
| --- | --- | --- | --- |
| `letter_issue(p_letter_id)` | sekretaris_desa, admin_desa, staf layanan | memberi nomor surat & menaikkan status ke `terbit` | `pg_advisory_xact_lock(hashtext('lentera_nomor_surat_' \|\| village))`; format `<X>-<NNN>/<YYYY>`; surat berstatus `terbit` tidak bisa diterbitkan dua kali |
| `complaint_respond(p_complaint_id, p_isi, p_status)` | staf desa | menanggapi pengaduan | status akhir `ditolak` **wajib** disertai alasan ≥ 10 karakter |
| `asset_dispose(p_asset_id, p_alasan)` | bendahara, admin_desa, sekretaris_desa | menghapusbukukan aset | tidak ada `DELETE`; status menjadi `dihapusbukukan` dan alasan masuk `asset_logs` |

| Tabel | Isi | Catatan kebijakan |
| --- | --- | --- |
| `village_officials` | perangkat desa & jabatan | dibaca warga, ditulis admin desa |
| `assets` | inventaris: kategori tanah/bangunan/peralatan/kendaraan/jaringan/lainnya, kondisi, status, `lokasi geography(point)` | warga boleh membaca aset aktif; tulis staf |
| `asset_logs` | jejak perubahan & penghapusbukuan | baca staf + auditor, tulis lewat RPC |
| `letters` | surat masuk/keluar/keterangan, status draf → terbit → selesai/ditolak | warga melihat surat yang ia minta |
| `complaints` | pengaduan warga, status baru → diproses → selesai/ditolak | warga melihat miliknya, menanggapi hanya staf |
| `plan_items` | usulan RPJM/RKP dengan prioritas | warga membaca, staf menulis |

View `v_asset_summary`: jumlah unit, nilai, dan hitungan per kondisi.

## 9. Edge Function `app-api` — satu pintu tulis untuk aplikasi

Peramban tidak pernah menulis tabel. Aplikasi mengirim **nama aksi**, fungsi ini memanggil RPC
memakai token pengguna yang bersangkutan, sehingga RLS dan invarian database tetap berlaku
(tidak memakai service role).

```
POST /functions/v1/app-api
{ "action": "letter.issue", "params": { "p_letter_id": "…" } }
→ 200 { "ok": true,  "action": "letter.issue", "rpc": "letter_issue", "data": { … } }
→ 403 { "ok": false, "error": "Hanya sekretaris atau admin desa yang boleh menerbitkan nomor surat", "kode": "42501" }
GET /functions/v1/app-api  → daftar aksi (butuh token; verify_jwt aktif)
```

| Aksi | RPC | Parameter wajib |
| --- | --- | --- |
| `quiz.paper` | `quiz_paper` | `p_quiz_id` |
| `quiz.start` | `quiz_start` | `p_quiz_id` |
| `quiz.answer` | `quiz_answer` | `p_attempt_id`, `p_question_id` (+ `p_option_id` / `p_jawaban_text`) |
| `quiz.submit` | `quiz_submit` | `p_attempt_id` |
| `lesson.complete` | `lesson_complete` | `p_lesson_id` |
| `letter.issue` | `letter_issue` | `p_letter_id` |
| `complaint.respond` | `complaint_respond` | `p_complaint_id`, `p_tanggapan` (+ `p_status`) |
| `asset.dispose` | `asset_dispose` | `p_asset_id`, `p_alasan` |
| `transaction.create` | `transaction_create_draft` | `p_budget_year_id`, `p_nomor_dokumen`, `p_uraian`, `p_nilai` |
| `transaction.lines` | `transaction_set_lines` | `p_transaction_id`, `p_lines` |
| `transaction.submit` | `transaction_submit` | `p_transaction_id` |
| `transaction.decide` | `transaction_decide` | `p_transaction_id`, `p_keputusan` (+ `p_catatan`) |
| `transaction.cancel` | `transaction_cancel` | `p_transaction_id`, `p_alasan` |
| `ledger.post` | `post_ledger_entry` | `p_transaction_id` (+ `p_kode_kas`) |
| `credential.issue` | `issue_credential` | `p_enrollment_id` (+ `p_judul`) |
| `credential.revoke` | `revoke_credential` | `p_credential_id`, `p_alasan` |

Penjagaan di fungsi:

1. **Verifikasi token ke GoTrue** (`/auth/v1/user`), bukan hanya membaca isi JWT.
2. **Daftar putih aksi** — tidak ada SQL, nama tabel, atau nama RPC dari klien.
3. **Pemeriksaan parameter** — uuid harus uuid, teks dibatasi panjangnya, parameter asing ditolak
   (`parameter 'p_admin' tidak dikenal untuk aksi ini`).
4. **Pembatas laju** 90 permintaan/menit per pengguna per isolate.
5. **Pemetaan kode SQLSTATE → HTTP** supaya penolakan aturan bisnis tidak tampil sebagai 500:

| SQLSTATE | HTTP | Arti |
| --- | --- | --- |
| `42501` | 403 | RLS / peran menolak |
| `28000` | 401 | belum login |
| `P0001` | 400 | aturan bisnis (pesan sudah berbahasa manusia) |
| `P0002` | 404 | data tidak ditemukan |
| `23505` | 409 | bentrok keunikan |
| `55000` | 409 | keadaan tidak memungkinkan (mis. surat sudah terbit) |

Hasil uji end-to-end (`tests/app_api_e2e.sh`, JWT sungguhan, 17 pemeriksaan):

| Pemeriksaan | Hasil |
| --- | --- |
| tanpa token | 401 |
| aksi `sql.raw` | 404 *aksi tidak dikenal* |
| `p_letter_id` bukan uuid | 400 *harus uuid* |
| parameter tambahan `p_admin` | 400 *tidak dikenal* |
| staf terbitkan surat | 200, nomor `K-001/2026`, status `terbit` |
| terbitkan ulang | 409 *Surat berstatus terbit tidak bisa diterbitkan lagi* |
| staf tanggapi pengaduan | 200, status `diproses` |
| tolak aduan dengan alasan "tidak" | 400 *Penolakan wajib disertai alasan (min. 10 karakter)* |
| hapus buku aset | 200, status `dihapusbukukan` |
| hapus buku alasan 4 huruf | 400 *min. 5 karakter* |
| warga ambil naskah soal | 200, 3 soal, **tanpa** `kunci`/`benar` |
| warga kumpulkan kuis | 200, skor **66,67**, benar 2/3, `selesai` |
| warga terbitkan surat | 403 |
| warga tanggapi pengaduan | 403 |
| warga hapus buku aset | 403 |

## 10. Aksi v0.7 — kompetensi, bukti, SKK, RPL, perpustakaan

Delapan aksi baru pada `app-api` (total 24) — tujuh dari v0.7, satu dari v0.7.2 (koreksi kredit).
Semua memanggil RPC security definer; aplikasi tetap tidak pernah menulis tabel sendiri.

| Aksi | RPC | Parameter wajib | Opsional | Ditolak bila |
| --- | --- | --- | --- | --- |
| `evidence.submit` | `evidence_submit` | `p_enrollment_id`, `p_competency_id`, `p_jenis` | `p_uri`, `p_sha256`, `p_catatan` | bukan peserta itu/staf; kompetensi tak dipetakan; bukti teks < 10 karakter; berkas tanpa sha256 64 heks |
| `verdict.record` | `verdict_record` | `p_evidence_id`, `p_rubric_level` (angka 1–4) | `p_catatan` | bukan staf PKBM; rubrik belum ada; level tanpa deskriptor; bukti sudah dinilai |
| `credit.award` | `credit_award` | `p_enrollment_id`, `p_competency_id` | `p_dasar` (`kelas`/`rpl`/`proyek`), `p_catatan` | bukan staf; kompetensi tak dipetakan; kredit ganda; belum ada verdict tercapai; dasar RPL tanpa klaim diterima |
| `credit.reverse` | `credit_reverse` | `p_ledger_id`, `p_alasan` | — | bukan staf PKBM; alasan < 10 karakter; entri sudah dibalik; entri itu sendiri pembalik; entri bukan milik desa itu |
| `rpl.claim` | `rpl_claim_submit` | `p_competency_id`, `p_sumber`, `p_village` | — | bukan warga desa itu; sumber < 5 karakter |
| `rpl.decide` | `rpl_decide` | `p_claim_id`, `p_keputusan` (`terima`/`tolak`) | `p_catatan` | bukan staf; klaim sudah diputuskan; penolakan tanpa alasan ≥ 10 karakter |
| `library.borrow` | `library_borrow` | `p_item_id` | — | bukan warga desa itu; koleksi digital; stok habis; sudah memegang salinan judul sama |
| `library.return` | `library_return` | `p_loan_id` | — | bukan peminjam/staf; sudah dikembalikan |

Contoh:

```bash
curl -s -X POST "$URL/functions/v1/app-api" \
  -H "authorization: Bearer $TOKEN" -H "content-type: application/json" \
  -d '{"action":"verdict.record","params":{"p_evidence_id":"…","p_rubric_level":3,"p_catatan":"Isi teks dijelaskan tepat"}}'
# → {"ok":true,"action":"verdict.record","rpc":"verdict_record","data":[{…,"tercapai":true,…}]}
```

Koreksi SKK tidak menghapus apa pun. `credit.reverse` menulis baris **baru** bernilai kebalikan
yang menunjuk entri aslinya (`pembalik_dari`); rapor langsung turun, dan sesudah itu `credit.award`
boleh menerbitkan SKK yang benar. Trigger `credit_ledger_cek_pembalik` menjaga agar pembalik tidak
menunjuk pendaftaran orang lain, tidak menunjuk pembalik lain, dan nilainya tepat kebalikan.

Pemetaan status HTTP sama dengan §9: `42501`→403, `28000`→401, `P0002`→404, `22023`/`23514`→400,
`23505`/`55000`→409. Pesan Postgres diteruskan apa adanya sehingga UI menampilkan alasan yang sama
dengan yang diuji di `tests/v07_kompetensi_test.sql`.
