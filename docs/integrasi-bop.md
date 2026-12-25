# Integrasi BOP Kesetaraan ke Lentera Desa (v0.8)

Dokumen ini menjelaskan bagaimana data BOP Kesetaraan TA 2026 masuk ke aplikasi, apa yang
bisa dipantau di tiap lapisan pengguna, laporan apa yang dihasilkan, dan — sama pentingnya —
apa yang **tidak** bisa diklaim dari data yang tersedia.

## 1. Bahan yang dipakai

| Bahan | Isi | Sifat |
| --- | --- | --- |
| Kepmendikdasmen 1/P/2026 Lampiran IV | alokasi Reguler per NPSN (9.542 satuan) | penetapan, resmi |
| Kepmendikdasmen 182/2026 | alokasi Kinerja (1.224 satuan, Rp45 jt/satuan) | penetapan, resmi |
| Kepmendikdasmen 61/2026 | alokasi Afirmasi (1.321 baris) | penetapan, resmi |
| Portal BOS Salur `/rekap/status-pagu` | penyaluran **agregat kabupaten/kota**, 507 baris | publik, bukan per satuan |
| Konfirmasi desa/satuan (`bop_verifikasi_desa`) | realisasi per satuan | satu-satunya sumber sah untuk angka per NPSN |

Total alokasi tiga jenis: **Rp1.964.101.240.000** untuk **9.542 NPSN** (1.044.191 peserta).
Penyaluran menurut portal: **43.407 dari 43.456 satuan** sudah menerima (±99,9%), dana yang
tercatat cair **Rp4.058.977.488.852** — pola ±47% konsisten dengan baru Tahap I.

## 2. Peta data → lapisan pengguna

| Lapisan | Peran (`bop_scope_level`) | Yang dilihat | Yang dikerjakan |
| --- | --- | --- | --- |
| Nasional | `nasional` (super_admin) | seluruh 38 provinsi · 487 kabupaten · 9.542 satuan; penyaluran portal; semua temuan | menetapkan kebijakan deteksi, meneruskan temuan ke inspektorat, mencetak laporan nasional |
| Provinsi | `provinsi` | kabupaten/kota di provinsinya | mengawasi kinerja kabupaten, mengescalate daerah belum lengkap |
| Kabupaten/kota | `kabupaten` | 9.542 → hanya satuan di kabupatennya; penyaluran kabupatennya; penanda beda basis | menindaklanjuti temuan, meminta klarifikasi satuan, mencetak laporan kabupaten |
| Kecamatan | `kecamatan` | satuan yang `kecamatan`-nya terisi + agregat kabupaten | memverifikasi keberadaan satuan, mengumpulkan konfirmasi desa |
| Desa | `desa` (+ `village_members`) | agregat kabupaten + hasil konfirmasi desanya | mencatat `bop_verifikasi_desa` (dana masuk, peserta warga desa) |
| Warga | `warga` | agregat kabupaten + hak satuan tempat ia belajar | konfirmasi penerimaan, aduan |

Pemotongan dilakukan **di database**, bukan di antarmuka: RLS memakai
`public.bop_boleh_baca(provinsi, kabupaten, kecamatan)` yang membaca `bop_scope_members`.
Admin kabupaten A tidak bisa membaca baris kabupaten B walau memanggil REST langsung —
diuji pada `tests/bop_rls_test.sql` (K2, C2, C4, Z1–Z3).

## 3. Tabel & view baru

| Objek | Guna |
| --- | --- |
| `bop_scope_members` | cakupan kewenangan berlapis (level + wilayah + peran + masa berlaku) |
| `bop_periode` | tahun × tahap |
| `bop_satuan` | penetapan per NPSN; `alokasi_total` kolom generated (tidak bisa diisi manual) |
| `bop_penyaluran` | penyaluran agregat daerah; dua basis (`pagu`/`tersalur` vs `pagu_kepmen`) + kolom `basis_berbeda` |
| `bop_temuan` | temuan yang tak tertampung tabel satuan (mis. 39 penerima Afirmasi tanpa NPSN) |
| `bop_verifikasi_desa` | konfirmasi penerimaan per desa × satuan × tahap |
| `bop_laporan` | arsip laporan yang dicetak (jenis, periode, wilayah, pembuat, hash) |
| `v_bop_nasional` / `v_bop_provinsi` / `v_bop_kabupaten` | rekap alokasi + penyaluran per lapisan |
| `v_bop_kecamatan` / `v_bop_desa` | rekap kecamatan (hanya bila kolom kecamatan terisi) dan rekap desa |
| `v_bop_deteksi` | 6 aturan deteksi (lihat §4) |

Semua view memakai `security_invoker = on`, sehingga RLS tabel ikut berlaku saat dibaca.

## 4. Aturan deteksi (`v_bop_deteksi`)

| Jenis | Bobot | Dasar |
| --- | --- | --- |
| `daerah_belum_lengkap` | tinggi | `bop_penyaluran.satuan_terima < satuan_pagu` |
| `afirmasi_tanpa_npsn` | tinggi | `bop_temuan` jenis yang sama (Permendikdasmen 8/2026 Pasal 17) |
| `alokasi_di_atas_ambang` | sedang | alokasi > Rp500 juta → prioritas uji petik |
| `alokasi_di_bawah_ambang` | rendah | alokasi < Rp50 juta → cek kelayakan peserta |
| `rekonsiliasi_basis` | tinggi | pagu portal > 3× pagu Kepmen |
| `satuan_tanpa_peserta` | sedang | peserta 0 tetapi ada alokasi |

Hasil deteksi saat ini: **36 daerah** belum lengkap (terburuk Yalimo 0 dari 1 satuan),
**39** penerima Afirmasi tanpa NPSN, **740** satuan > Rp500 juta, **1.646** satuan < Rp50 juta.

Uji petik memakai sampel reprodusibel: urutkan NPSN menurut hash FNV-1a lalu ambil n pertama.
Auditor bisa mengulang perhitungan dan membuktikan sampel tidak dipilih sepihak.

## 5. Delapan laporan untuk pemerintah

Dihasilkan `scripts/cetak_laporan_bop.py` → `artifacts/laporan-bop/`:

| Berkas | Isi | Penerima |
| --- | --- | --- |
| `01-rekap-nasional-2026.xlsx` | alokasi 3 Kepmen vs penyaluran portal per provinsi | Kemendikdasmen, Itjen |
| `02-rekap-kabupaten-2026.xlsx` | satu baris per kabupaten + penanda beda basis | Dinas kab/kota |
| `03-daftar-satuan-per-npsn-2026.xlsx` | 9.542 NPSN + kolom tanda tangan serah terima | Dinas, satuan |
| `04-daerah-belum-cair-2026.xlsx` | 36 daerah + 39 Afirmasi tanpa NPSN | Dinas, inspektorat |
| `05-rekonsiliasi-portal-vs-kepmen.xlsx` | selisih basis angka + kelipatan per daerah | Direktorat, DJPb |
| `06-lembar-uji-petik.xlsx` | 40 sampel hash + kolom dokumen (L/TL) | Inspektorat |
| `07-konfirmasi-desa-kerangka.xlsx` | kerangka serapan per desa (sengaja kosong) | Pemdes, kecamatan |
| `08-tindak-lanjut-temuan.xlsx` | rekap aturan deteksi + tindak lanjut | Itjen |
| `09-berita-acara-uji-petik.docx` | berita acara siap tanda tangan | Inspektorat, satuan |

Setiap pencetakan dari aplikasi dicatat di `bop_laporan` (siapa, kapan, wilayah, hash berkas)
sehingga tidak ada laporan yang tidak bisa ditelusuri asalnya.

## 6. Yang tidak boleh diklaim

1. **Realisasi per NPSN** tidak terbuka untuk umum. Kolom realisasi di aplikasi hanya terisi dari
   `bop_verifikasi_desa`; selebihnya ditulis "belum diverifikasi".
2. **Rupiah portal ≠ rupiah Kepmen.** Portal mencantumkan angka 4,5–9× lebih besar untuk daerah yang
   sama (basis peserta berbeda). Keduanya disimpan terpisah dan diberi penanda; tidak pernah dijumlahkan.
3. **Cair ≠ terpakai.** Penyaluran adalah uang masuk rekening; serapan hanya diketahui dari buku besar
   satuan (kasus BPK Takalar: Rp246,2 juta mengendap di rekening PKBM).
4. **Pemetaan satuan → kecamatan/desa** belum ada di dokumen pusat. Kolom `bop_satuan.kecamatan`
   dibiarkan kosong sampai diisi dinas/desa — tidak ditebak dari nama satuan.
5. **Nomor rekening** tidak pernah dimuat di aplikasi maupun laporan.

## 7. Langkah pemasangan

`psql` **tidak wajib**. Tiga jalur, pilih yang paling nyaman:

### Jalur A — satu perintah (perlu psql atau driver Python)

```bash
export DATABASE_URL='postgresql://postgres.<ref>:<sandi>@aws-0-<wilayah>.pooler.supabase.com:5432/postgres'
python3 scripts/pasang_bop.py --dry-run     # cek berkas & alat yang tersedia
python3 scripts/pasang_bop.py               # migrasi → seed → verifikasi
```

Skrip memilih `psql` bila ada; kalau tidak, memakai `psycopg`/`psycopg2`
(`pip install "psycopg[binary]"`). Bila tidak ada keduanya, gunakan Jalur B.

### Jalur B — SQL Editor Supabase (tanpa memasang apa pun)

```bash
python3 scripts/pasang_bop.py --pisah       # 7 potongan < 180 KB di supabase/seed/bop_2026/
```

1. Tempel `supabase/migrations/20261224190000_v0_8_bop_kesetaraan.sql` → **Run**.
2. Tempel `potongan-01.sql` … `potongan-07.sql` **berurutan**, masing-masing **Run**.
   Tiap potongan diawali `begin;`, diakhiri `commit;`, dan memakai `on conflict do nothing`
   sehingga aman diulang bila ada yang gagal di tengah.
3. Verifikasi: `python3 scripts/pasang_bop.py --cek` (atau bandingkan manual: 9.542 satuan,
   507 penyaluran, 39 temuan, 36 daerah belum lengkap).

### Jalur C — memasang psql saja

```bash
apt install postgresql-client      # Debian/Ubuntu
brew install libpq                 # macOS (lalu tambahkan $(brew --prefix libpq)/bin ke PATH)
winget install PostgreSQL.psql     # Windows
```

lalu jalankan seperti biasa:

```bash
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/migrations/20261224190000_v0_8_bop_kesetaraan.sql
psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -f supabase/seed/bop_2026.sql
```

### Memberi cakupan kepada pengguna

```bash
python3 scripts/pasang_bop.py --cakupan admin@dinas.go.id kabupaten "Jawa Timur,Mojokerto"
python3 scripts/pasang_bop.py --cakupan pengawas@kec.go.id kecamatan "Jawa Timur,Mojokerto,Puri"
python3 scripts/pasang_bop.py --cakupan admin@desa.go.id desa "Desa Sumbermakmur"
```

atau langsung di SQL Editor (bukan di terminal bash):

```sql
insert into public.bop_scope_members (user_id, level, provinsi, kabupaten, role)
select id, 'kabupaten', 'Jawa Timur', 'Mojokerto', 'admin_wilayah'
from auth.users where email = 'admin@dinas.go.id'
on conflict do nothing;
```

Pengguna harus **sudah mendaftar** (ada di `auth.users`) sebelum cakupan diberikan.

### Bila sumber diperbarui

```bash
python3 scripts/siapkan_bop_data.py     # data aplikasi + seed
python3 scripts/pasang_bop.py --hanya-seed
python3 scripts/cetak_laporan_bop.py    # 9 laporan
python3 scripts/build_app.py            # berkas tunggal app/lentera-desa.html
```

Tabel `bop_penyaluran` memakai kunci unik `(tahun, tahap, provinsi, kabupaten)` sehingga data
tahap berikutnya tidak menimpa tahap sebelumnya.

## 8. Celah yang masih terbuka

1. **Pencocokan nama wilayah.** Seed memakai nama dari dokumen (`Aceh Barat`) sedangkan portal
   menulis `PROV. ACEH / KAB. ACEH BARAT`. Ditangani `bop_kunci()` (unaccent + buang non-alfanumerik);
   1 daerah belum bertaut otomatis dan tampil tanpa penyaluran.
2. **`bop_satuan.kecamatan` kosong** pada data awal → dasbor kecamatan dan rekap desa belum berisi
   angka sampai dinas/desa mengisi.
3. **Konfirmasi desa belum ada bukti berkas.** Kolom `bukti_url` sudah tersedia tetapi belum ada
   kebijakan penyimpanan (bucket) — perlu diputuskan apakah bukti masuk storage Supabase atau
   ditautkan ke arsip desa.
4. **Belum ada impor massal konfirmasi.** Saat ini satu per satu lewat RPC; untuk 9.542 satuan perlu
   jalur impor CSV dengan verifikasi dua orang (peran `pengawas` + `admin_wilayah`).
