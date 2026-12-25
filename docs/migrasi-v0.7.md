# Migrasi v0.7 — graf kompetensi, bukti belajar, kredit SKK, RPL, perpustakaan

Dua migrasi, sudah **dijalankan dan diuji pada proyek sungguhan** `lhhqqffnxnqlgzjgsaua`:

| Versi | Berkas | Isi |
| --- | --- | --- |
| `20261224120000` | `v0_7_kompetensi_perpustakaan.sql` | skema + RLS + 7 RPC + 2 view |
| `20261224130000` | `v0_7_1_seed_kerangka_fase_d.sql` | benih kerangka Fase D, 5 rubrik 4-level, 15 indikator |

Nomor versi di berkas **sama persis** dengan baris di `supabase_migrations.schema_migrations`,
jadi `supabase db push` tidak akan menjalankan ulang migrasi lama.

### Catatan penamaan migrasi (penting)

Sebelum v0.7, enam migrasi v0.3–v0.6 diterapkan lewat tool MCP sehingga tercatat dengan cap waktu
server (`…043104`, `…043258`, `…043606`, `…043801`, `…044547`, `…044615`) sementara berkas di repo
memakai penomoran (`…060000`, `…070000`, `…080000`, `…090000`, `…100000`, `…110000`).
**Akibatnya `supabase db push` akan mencoba menjalankan ulang enam migrasi yang sudah ada** dan gagal
(*relation already exists*).

Pada 24 Des 2026 delapan baris riwayat diselaraskan ke nama berkas repo (isi migrasi tidak diubah,
urutan tetap). Sesudah itu riwayat database dan repo sama persis:

```
20261224041051 init_lentera_desa_v0_1        20261224080000 v0_4_transaksi_sertifikat
20261224042417 rls_policies_v0_2             20261224090000 v0_4_1_update_draft
20261224042427 rls_policies_v0_2_tables      20261224100000 v0_5_pkbm_lms
20261224042438 rls_policies_v0_2_pkbm        20261224110000 v0_6_desa_modul
20261224042450 rls_policies_v0_2_keuangan    20261224120000 v0_7_kompetensi_perpustakaan
20261224060000 v0_3_posting_dan_rpc          20261224130000 v0_7_1_seed_kerangka_fase_d
20261224070000 v0_3_1_sync_rpc               20261224140000 v0_7_2_pembalik_kredit
                                             20261224150000 v0_7_3_terbit_ulang_setelah_pembalik
                                             20261224160000 v0_7_4_penjaga_pembalik
```

**16 berkas migrasi = 16 baris riwayat.** v0.7.2–v0.7.4 sempat diterapkan lewat tool MCP sehingga
bercap waktu server; barisnya sudah diselaraskan ke `20261224140000/150000/160000` sehingga
`supabase db push` aman.

Periksa kapan saja dengan:

```sql
select version, name from supabase_migrations.schema_migrations order by version;
```

---

## 1. Sifat migrasi: adaptif, bukan tumpang tindih

Database ini sudah punya `competencies`, `course_competencies`, dan `evidence` sejak v0.3.
Percobaan pertama membuat tabel baru bernama sama ditolak PostgreSQL (`42P07 relation "competencies" already exists`)
dan seluruh migrasi dibatalkan — tidak ada perubahan setengah jalan. Migrasi final **menambah kolom** pada tabel lama:

| Tabel lama | Kolom baru | Alasan |
| --- | --- | --- |
| `competencies` | `framework_id`, `fase`, `mapel`, `elemen`, `urutan` | dimensi kurikulum Fase A–F dan kaitan ke kerangka |
| `course_competencies` | `skk`, `wajib`, `created_at` | beban SKK menempel pada pemetaan kelas, bukan pada kompetensi |
| `evidence` | `enrollment_id`, `competency_id`, `catatan` | dari "bukti transaksi/proyek" menjadi portofolio bukti belajar |

Pada `evidence`, `storage_path` dan `sha256` dilonggarkan dari NOT NULL lalu **dijaga aturan yang lebih tepat**:

```sql
check ((storage_path is not null and sha256 is not null)                    -- berkas lengkap
    or (catatan is not null and length(btrim(catatan)) >= 10))              -- atau catatan memadai
```

Jadi bukti teks boleh tanpa berkas, tetapi tidak boleh kosong.

## 2. Objek baru

**10 tabel**: `competency_frameworks`, `competency_indicators`, `rubrics`, `rubric_levels`,
`competency_verdicts`, `credit_ledger`, `rpl_claims`, `library_items`, `library_loans`, `reading_progress`.

**4 enum**: `credit_source(kelas,rpl,proyek)`, `library_kind(buku,ebook,audio,video)`,
`rpl_status(diajukan,diterima,ditolak)`, `loan_status(dipinjam,kembali,terlambat)`.

**9 fungsi**: `can_read_competency`, `can_manage_competency` (penolong RLS),
`evidence_submit`, `verdict_record`, `credit_award`, `rpl_claim_submit`, `rpl_decide`,
`library_borrow`, `library_return`, plus `credit_ledger_block_mutation` (trigger append-only).

**2 view** dengan `security_invoker = true` sehingga RLS tetap berlaku bagi pembacanya:
`v_competency_progress` (SKK diperoleh / SKK kelas) dan `v_competency_report` (baris rapor per kompetensi).

**20 kebijakan RLS baru.** Rubrik sengaja **terbaca peserta** — penilaian harus transparan dan bisa dibantah.

## 3. Invarian yang dikunci di database

| Aturan | Ditegakkan oleh |
| --- | --- |
| Bukti hanya boleh diunggah peserta itu atau staf PKBM | `evidence_submit` (cek peran di dalam fungsi) |
| Bukti hanya untuk kompetensi yang dipetakan ke kelasnya | `evidence_submit` |
| Satu bukti dinilai tepat satu kali | `unique (evidence_id)` + penolakan 23505 di `verdict_record` |
| Level rubrik harus punya deskriptor | `verdict_record` + `check (length(deskriptor) >= 10)` |
| `tercapai = level >= 3` | kolom `tercapai` diisi fungsi, bukan klien |
| SKK hanya setelah bukti dinilai tercapai | `credit_award` |
| Kredit RPL hanya setelah klaim **diterima** | `credit_award` + `rpl_decide` |
| Klaim RPL ditolak wajib beralasan ≥ 10 karakter | `rpl_decide` |
| Klaim yang sudah diputuskan tidak bisa diputuskan lagi | `rpl_decide` (status ≠ `diajukan`) |
| Buku kredit **append-only** | trigger `credit_ledger_no_mutation` (UPDATE/DELETE ditolak) |
| Koleksi digital tidak dipinjam; stok fisik tidak boleh negatif | `library_borrow` + `check (stok_fisik >= 0)` |
| Satu orang tidak memegang dua salinan judul sama | indeks unik parsial `where status = 'dipinjam'` |

## 4. Bukti uji (bukan klaim)

**Uji rantai penuh, satu transaksi, dibatalkan di akhir** — keluaran nyata dari database:

```
setup=ok, bukti_pendek=ditolak, bukti_peserta=ok, peserta_menilai=ditolak,
verdict=3/true, nilai_ulang=ditolak, skk_kelas=2.00, kredit_ganda=ditolak,
ubah_kredit=ditolak_append_only, klaim_rpl=diajukan, tolak_tanpa_alasan=ditolak,
putusan_rpl=diterima, skk_rpl=1.50, pinjam=ok, stok=0, pinjam_ganda=ditolak,
kembali=kembali, stok=1, progres_baca=ok, rls_kredit_asing=0, rls_pustaka_asing=0,
rapor_skk=3.50/3.50, rapor_baris=2, rapor_bukti=3-true
```

Artinya kriteria lulus v0.7 terpenuhi: **satu kompetensi Fase D tuntas → bukti dinilai rubrik oleh tutor →
SKK tercatat → rapor mencetak** (SKK 2,00 dari kelas + 1,50 dari RPL = 3,50 dari 3,50).

**Uji yang dapat diulang** — `tests/v07_kompetensi_test.sql`, 24 pemeriksaan, semuanya berlabel
`OK` / `DITOLAK` sesuai harapan, dengan pemeriksa di akhir yang menggagalkan transaksi bila satu saja menyimpang:

```
psql "$DATABASE_URL" -f tests/v07_kompetensi_test.sql
   A1–A2  orang luar: 0 baris kredit, 0 baris katalog          OK (0 baris)
   K1–K2  ubah / hapus buku kredit                             DITOLAK (append-only)
   P1–P3  bukti teks pendek · unggah bukti · menilai sendiri   DITOLAK · OK · DITOLAK
   T1–T5  verdict level 3 · nilai ulang · SKK · kredit ganda · SKK tanpa bukti
                                                               OK · DITOLAK · OK(2,00) · DITOLAK · DITOLAK
   R1–R5  klaim RPL · tolak tanpa alasan · terima · putus 2× · SKK dasar RPL
                                                               OK · DITOLAK · OK · DITOLAK · OK(1,50)
   S1–S5  tambah koleksi · pinjam · pinjam salinan kedua · kembali · progres baca
                                                               OK · OK(stok 0) · DITOLAK · OK(stok 1) · OK
   R6–R7  rapor 3,50/3,50 (2 baris) · level 3 tercapai true     OK
```

**Data uji dibersihkan, bukan sekadar di-rollback.** Setelah uji ad-hoc ditutup, keadaan database diperiksa ulang:

```
villages=0 residents=0 courses=0 enrollments=0 evidence=0 credit_ledger=0
rubrics=0 rubric_levels=0 indicators=0 rpl_claims=0 library_items=0
library_loans=0 reading_progress=0 auth_users=0 · competencies_terpelihara=5 · trigger_aktif=1
```

Setelah benih v0.7.1 dijalankan:

```
kerangka_nasional=1  kompetensi_fase_d=5  terhubung_kerangka=5
rubrik=5  level_rubrik=20  indikator=15  desa=0  pengguna=0  buku_kredit=0
LIT-01 Bahasa Indonesia 1 | LIT-02 Bahasa Indonesia 2 | NUM-01 Matematika 3
DIG-01 Literasi digital 4 | FIN-01 Keterampilan hidup 5
```

## 5. Keadaan proyek sesudah v0.7

| Ukuran | Sebelum | Sesudah |
| --- | --- | --- |
| Tabel `public` | 56 | **66** |
| Tabel ber-RLS | 55 | **65** (1 pengecualian: `spatial_ref_sys` milik PostGIS) |
| Kebijakan RLS | 139 | **160** |
| View | 6 | **8** |
| Migrasi | 11 | **18** (v0.7 · v0.7.1 · v0.7.2 · v0.7.3 · v0.7.4 · v0.7.5 · v0.7.6) |
| Aksi `app-api` | 16 | **24** |
| Layar dasbor | 15 | **22** |

## 5a. Koreksi kredit: pembalik (v0.7.2–v0.7.4)

Celah yang ditutup: buku kredit `append-only` memang benar, tetapi **tanpa jalur koreksi** SKK yang
salah terbit menjadi permanen — dan karena `credit_award` menolak duplikat, SKK yang benar pun tidak
bisa diterbitkan. Tiga migrasi menyelesaikannya tanpa melonggarkan append-only.

| Migrasi | Isi |
| --- | --- |
| `20261224140000_v0_7_2_pembalik_kredit.sql` | kolom `credit_ledger.pembalik_dari` (FK, `on delete restrict`), check `credit_ledger_skk_tanda` (asli `skk > 0`, pembalik `skk < 0`), indeks unik `credit_ledger_pembalik_unik`, RPC `credit_reverse(p_ledger_id, p_alasan)`, view `v_competency_progress`/`v_competency_report` dihitung ulang |
| `20261224150000_v0_7_3_terbit_ulang_setelah_pembalik.sql` | indeks unik `credit_ledger_asli_unik` dihapus; `credit_award` menolak **hanya** bila ada entri asli yang belum dibalik, dilindungi `pg_advisory_xact_lock` agar dua penerbitan bersamaan tidak lolos |
| `20261224160000_v0_7_4_penjaga_pembalik.sql` | trigger `credit_ledger_cek_pembalik` di tingkat tabel: pembalik wajib menunjuk entri sejenis (pendaftaran, kompetensi, desa sama), bukan pembalik lain, dan `skk = -skk_asli` |

Alasan v0.7.3 ada: indeks unik parsial versi v0.7.2 (`where pembalik_dari is null`) ternyata
**memblokir penerbitan ulang** sesudah pembalik, sehingga koreksi 2,00 → 3,00 mustahil. Penjagaan
dipindah ke dalam RPC; jangan mengembalikan indeks itu.

Bukti uji (`tests/v07_2_pembalik_test.sql`, 16 pemeriksaan, membersihkan dirinya sendiri):

| Uji | Hasil nyata |
| --- | --- |
| Q1–Q2 | SKK terbit **2,00** · terbit lagi tanpa membalik **ditolak** ("Kredit aktif … balik dulu") |
| Q3–Q4 | alasan "salah" (5 huruf) **ditolak** · balik dengan alasan **OK (−2,00)** |
| Q5–Q6 | balik entri yang sudah dibalik **ditolak** · balik entri pembalik **ditolak** |
| Q7–Q8 | progres sesudah pembalik **0,00 SKK** · rapor tetap **1 baris** (tidak menggandakan) |
| Q9–Q11 | terbit ulang **OK (2,00)** · terbit ketiga kali **ditolak** · progres **2,00 SKK** |
| Q12 | nilai negatif tanpa penanda pembalik **ditolak** (`credit_ledger_skk_tanda`) |
| Q13–Q15 | pembalik → pembalik **ditolak** · pembalik → pendaftaran lain **ditolak** · nilai tak seimbang **ditolak** (−1,00 ≠ −2,00) |
| Q16 | jejak buku kredit **3 baris, net 2,00 SKK** — asli + pembalik + terbit ulang semuanya tersimpan |

Di aplikasi: aksi `credit.reverse` (`app-api` → `credit_reverse`) dan tombol **Balikkan** pada layar
buku kredit, dengan panel yang menyebut nilai kebalikan sebelum disimpan.

**Jebakan yang sudah menggigit:** pembersihan data uji memakai
`alter table public.credit_ledger disable trigger credit_ledger_no_mutation` agar baris uji bisa
dihapus. Sekali lupa menyalakannya kembali, proteksi append-only mati tanpa suara — ini benar-benar
terjadi pada 24 Des 2026 dan langsung dipulihkan. Karena itu ada `tests/cek_keadaan.sql` yang
**menolak** keadaan tersebut (raise exception) dan menampilkan potret tabel/kebijakan/trigger.

**Regresi:** sesudah v0.7.4 terpasang, kriteria lulus v0.7 diuji ulang dari nol (bukti → verdict
level 3 → SKK kelas 2,00 → klaim RPL diterima → SKK RPL 1,50) dan rapor tetap **3,50/3,50**. Jalur
lama tidak rusak oleh penjagaan baru.

## 5b. Lubang kebijakan pada tabel `evidence` (v0.7.5–v0.7.6)

Ditemukan oleh matriks RLS per peran, bukan oleh pembacaan kode. `evidence` adalah tabel v0.1 yang
dipakai ulang v0.7 untuk bukti belajar, dan **tiga kebijakan lamanya ber-peran `public` tidak pernah
dicabut**. Karena kebijakan RLS digabung dengan OR, kebijakan longgar menang:

| Kebijakan lama | Lubang |
| --- | --- |
| `evidence_select` (`can_access_village`) | setiap warga desa membaca bukti belajar **siapa pun** |
| `evidence_insert` (`uploaded_by = auth.uid()` + peran/warga) | warga bisa **menitipkan bukti ke pendaftaran orang lain** — tanpa cek panjang catatan, tanpa sha256, tanpa cek pemetaan kompetensi; lalu bukti palsu itu bisa dinilai tutor dan menjadi SKK |
| `evidence_delete` | bukti belajar bisa dihapus peran desa |

Perbaikan berlapis:

1. **v0.7.5** menyempitkan ketiga kebijakan ke baris warisan (`enrollment_id is null`), sehingga
   bukti belajar hanya lahir dari RPC `evidence_submit`, dan menambah trigger `evidence_cek_pemilik`
   (pendaftaran harus satu desa; hanya peserta itu sendiri atau staf PKBM).
2. **v0.7.6** membatasi trigger itu pada jalur peramban. Versi pertamanya menolak semua penyisipan
   tanpa JWT — termasuk milik migrasi dan service role — sehingga penyiapan data justru gagal
   `28000`. Sekarang pemeriksaan hanya berlaku bila `current_user` adalah `authenticated`/`anon`.

Bukti uji: `tests/rls_v07_matrix.sql` — **66 pemeriksaan, 66 sesuai harapan** (T 18, P 20, W 12,
B 9, X 7). Yang relevan dengan lubang ini: W11 → 0 baris; P16/P18 → ditolak `42501`; P19 → ditolak
`42501` (jalur langsung untuk bukti belajar selalu ditutup, sekalipun milik sendiri); P20 → berhasil
lewat RPC resmi.

## 6. Kalau harus diulang dari kosong

```bash
supabase db reset          # atau: psql -f setiap berkas migrasi berurutan
psql "$DATABASE_URL" -f tests/v07_kompetensi_test.sql
psql "$DATABASE_URL" -f tests/v07_2_pembalik_test.sql
psql "$DATABASE_URL" -f tests/rls_v07_matrix.sql
```

Migrasi v0.7.1 (benih) **wajib** dijalankan sebelum tutor menilai bukti pertama: tanpa rubrik,
`verdict_record` menjawab *"Kompetensi ini belum punya rubrik"*. Benih bersifat nasional
(`village_id is null`) dan idempoten.

## 7. Yang belum ada di v0.7

- **Sertifikat belum ditandatangani Ed25519** — masih hash SHA-256 + nomor urut (rencana v0.8).
- **Supervisi tutor** (jadwal observasi kelas) masuk peta jalan, belum berskema.
- **Uji RLS otomatis untuk setiap kebijakan baru** — baru 24 pemeriksaan alur; matriks lengkap
  per peran untuk 20 kebijakan baru belum ditulis.
- **Pembalik kredit belum bercetak biru di sertifikat** — rapor kompetensi sudah ikut turun, tetapi
  sertifikat yang sudah terbit belum ditarik otomatis; rencana v0.8 bersama Ed25519.
