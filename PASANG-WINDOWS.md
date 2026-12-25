# Pasang modul BOP Kesetaraan — Windows (PowerShell)

Paket ini berisi semua yang perlu; **tidak butuh psql**. Sudah diuji di Python 3.13 + psycopg 3.3.11.

## 0. Cek dulu isi paket

```powershell
cd $HOME\lentera-desa-bop-v0.8.2
dir scripts\pasang_bop.py, supabase\migrations\*.sql, supabase\seed\bop_2026.sql
```

Kalau `pasang_bop.py` tidak muncul, kamu sedang berada di folder yang salah — pastikan sudah
masuk ke folder hasil ekstrak ZIP ini (`Get-Location`).

## 1. Ambil connection string

Supabase → **Project Settings → Database → Connection string**:

* pilih **Session pooler** (host `aws-0-<wilayah>.pooler.supabase.com`, port **5432**) —
  ini yang jalan di jaringan IPv4 biasa;
* Direct connection (`db.<ref>.supabase.co`) sering hanya IPv6 dan akan "connection refused".

Ganti `<sandi>` dengan sandi database. Sandi dengan `@ : / #` harus di-URL-encode
(`@`→`%40`, `#`→`%23`, `:`→`%3A`, `/`→`%2F`).

## 2. Uji sambungan (tidak mengubah apa pun)

```powershell
$env:DATABASE_URL = "postgresql://postgres.<ref>:<sandi>@aws-0-<wilayah>.pooler.supabase.com:5432/postgres"
py scripts\pasang_bop.py --ping
```

Harapan: `Tersambung. Server: PostgreSQL 15.x …` + `Tabel bop_satuan: belum ada · baris: 0`.

Supaya tidak mengetik tiap kali, buat berkas `.env.local` di folder ini:

```
DATABASE_URL=postgresql://...
```

## 3. Pasang

```powershell
py scripts\pasang_bop.py
```

Harapan di akhir:

```
tabel bop_satuan                 9542
total alokasi                    Rp1.964.101.240.000
tabel bop_penyaluran             507
temuan afirmasi tanpa NPSN       39
daerah belum lengkap             36
Semua angka sesuai (9.542 satuan · 507 penyaluran · 39 temuan · 36 daerah).
```

## 4. Beri cakupan ke pengguna

```powershell
py scripts\pasang_bop.py --cakupan "admin@dinas.go.id" kabupaten "Jawa Timur,Mojokerto"
py scripts\pasang_bop.py --cakupan "pengawas@kec.go.id" kecamatan "Jawa Timur,Mojokerto,Puri"
py scripts\pasang_bop.py --cakupan "admin@desa.go.id" desa "Desa Sumbermakmur"
```

Pengguna harus sudah mendaftar (ada di `auth.users`), kalau belum hasilnya 0 baris tanpa error.

## 5. Uji RLS & RPC (opsional, disarankan)

```powershell
py scripts\uji_bop.py
```

Keluaran: tabel 22 pemeriksaan dengan kolom `putusan`; harus semua `OK`.
Seluruh uji berjalan dalam satu transaksi yang diakhiri ROLLBACK, jadi tidak ada data uji
yang tertinggal di database.

## Tanpa Python sama sekali — SQL Editor

1. Buka **SQL Editor → New query**.
2. Tempel isi `supabase\migrations\20261224190000_v0_8_bop_kesetaraan.sql` → **Run**.
3. Tempel `supabase\seed\bop_2026\potongan-01.sql` … `potongan-07.sql` berurutan, masing-masing **Run**.
   Semua potongan memakai `begin; … commit;` dan `on conflict do nothing`, jadi aman diulang.
4. Cek: `select count(*) from public.bop_satuan;` → **9542**.

## Kalau gagal

| Pesan | Sebab | Tindakan |
| --- | --- | --- |
| `can't open file … pasang_bop.py` | salah folder | `cd` ke folder hasil ekstrak, cek `dir scripts` |
| `connection refused` / timeout | Direct connection IPv6 | pakai Session pooler port 5432 |
| `password authentication failed` / `Tenant or user not found` | sandi salah / karakter khusus | URL-encode atau salin ulang dari Supabase |
| `prepared statement … does not exist` | pooler mode transaksi (6543) | ganti ke port 5432 |
| `permission denied … unaccent` | ekstensi belum aktif | Database → Extensions → aktifkan `unaccent` |
| `ModuleNotFoundError: psycopg` | driver belum ada | `pip install "psycopg[binary]"` |

## Isi paket

```
scripts\pasang_bop.py                       pemasang (psql → psycopg → petunjuk SQL Editor)
scripts\siapkan_bop_data.py                 bangun ulang data dari sumber Kepmen/portal
scripts\cetak_laporan_bop.py                cetak 9 laporan pemerintah
scripts\build_app.py                        bangun app\lentera-desa.html (berkas tunggal)
supabase\migrations\20261224190000_...sql   skema BOP (7 tabel, 7 view, 4 RPC, RLS berlapis)
supabase\seed\bop_2026.sql                  seed penuh (945 KB)
supabase\seed\bop_2026\potongan-01..07.sql  7 potongan < 180 KB untuk SQL Editor
tests\bop_rls_test.sql                      22 pemeriksaan RLS/RPC (6 wajah)
docs\integrasi-bop.md                       peta integrasi + batas data
app\lentera-desa.html                       aplikasi (buka dua klik, mode demo jalan penuh)
laporan-bop\                                8 xlsx + 1 docx siap cetak
```
