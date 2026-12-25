#!/usr/bin/env python3
"""Pasang modul BOP Kesetaraan (v0.8) ke database — tanpa harus hafal psql.

Tiga cara, dipilih otomatis:
  1. `psql` bila ada di PATH (paling cepat, aman untuk berkas besar)
  2. driver Python (psycopg / psycopg2) bila terpasang
  3. `--pisah`  → pecah seed jadi potongan kecil untuk ditempel di SQL Editor Supabase

Pemakaian:
    export DATABASE_URL='postgresql://postgres.xxxx:SANDI@aws-0-...:5432/postgres'
    python3 scripts/pasang_bop.py                 # migrasi + seed + verifikasi
    python3 scripts/pasang_bop.py --cek           # hanya verifikasi isi tabel
    python3 scripts/pasang_bop.py --pisah         # buat potongan untuk SQL Editor
    python3 scripts/pasang_bop.py --dry-run       # periksa berkas, tidak menyentuh DB
    python3 scripts/pasang_bop.py --cakupan email@anda.go.id kabupaten "Jawa Timur" Mojokerto

Catatan keamanan: DSN hanya dibaca dari variabel lingkungan dan selalu dicetak tersamar;
skrip ini tidak menulis DSN ke berkas mana pun.
"""
import argparse
import os
import pathlib
import shutil
import subprocess
import sys

# Windows: konsol/pipa sering masih cp1252 → karakter seperti • dan → bisa melempar
# UnicodeEncodeError. Paksa UTF-8 dengan penggantian aman.
for aliran in (sys.stdout, sys.stderr):
    try:
        aliran.reconfigure(encoding="utf-8", errors="replace")
    except Exception:  # noqa: BLE001
        pass

AKAR = pathlib.Path(__file__).resolve().parent.parent
MIGRASI = AKAR / "supabase/migrations/20261224190000_v0_8_bop_kesetaraan.sql"
SEED = AKAR / "supabase/seed/bop_2026.sql"
TUJUAN_POTONGAN = AKAR / "supabase/seed/bop_2026"
MAKS_BYTE = 180_000

VERIFIKASI = [
    ("tabel bop_satuan", "select count(*) from public.bop_satuan"),
    ("total alokasi", "select sum(alokasi_reguler + alokasi_kinerja + alokasi_afirmasi) from public.bop_satuan"),
    ("tabel bop_penyaluran", "select count(*) from public.bop_penyaluran"),
    ("temuan afirmasi tanpa NPSN",
     "select count(*) from public.bop_temuan where jenis = 'afirmasi_tanpa_npsn'"),
    ("daerah belum lengkap", "select count(*) from public.bop_penyaluran where satuan_terima < satuan_pagu"),
]


def samarkan(url: str) -> str:
    if "@" not in url:
        return url
    kepala, ekor = url.split("@", 1)
    if ":" in kepala:
        pengguna = kepala.rsplit("/", 1)[-1].split(":")[0]
        return f"postgresql://{pengguna}:••••@{ekor}"
    return f"••••@{ekor}"


def dari_env_local(nama: str) -> str:
    """Baca nilai dari .env.local (tidak di-commit) tanpa perlu memasang python-dotenv."""
    berkas = AKAR / ".env.local"
    if not berkas.exists():
        return ""
    for baris in berkas.read_text(encoding="utf-8").splitlines():
        baris = baris.strip()
        if not baris or baris.startswith("#") or "=" not in baris:
            continue
        kunci, nilai = baris.split("=", 1)
        if kunci.strip() in (nama, "DATABASE_URL"):
            return nilai.strip().strip('"').strip("'")
    return ""


def dsn() -> str:
    for nama in ("DATABASE_URL", "SUPABASE_DB_URL", "PGURL"):
        nilai = os.environ.get(nama, "").strip() or dari_env_local(nama)
        if nilai:
            if nilai.startswith("postgres://"):
                nilai = nilai.replace("postgres://", "postgresql://", 1)
            return nilai
    sys.exit(
        "DATABASE_URL belum diisi.\n"
        "  Supabase → Project Settings → Database → Connection string → URI (Direct, port 5432)\n"
        "  Boleh juga disimpan di berkas .env.local (sudah masuk .gitignore):\n"
        "      DATABASE_URL=postgresql://...\n"
        "  lalu:  export DATABASE_URL='postgresql://...'\n"
        "  (jangan simpan DSN di dalam repositori)"
    )


def ada_psql() -> bool:
    return shutil.which("psql") is not None


def driver():
    try:
        import psycopg  # psycopg 3
        return ("psycopg3", psycopg)
    except ImportError:
        pass
    try:
        import psycopg2  # psycopg 2
        return ("psycopg2", psycopg2)
    except ImportError:
        return (None, None)


# ---------------------------------------------------------------- cara 1: psql
def lewat_psql(berkas: pathlib.Path, url: str) -> int:
    perintah = ["psql", url, "-v", "ON_ERROR_STOP=1", "-q", "-f", str(berkas)]
    hasil = subprocess.run(perintah, capture_output=True, text=True)
    if hasil.returncode != 0:
        print(hasil.stdout[-2000:])
        print(hasil.stderr[-2000:], file=sys.stderr)
        if "unaccent" in hasil.stderr:
            print("\nPETUNJUK: ekstensi `unaccent` belum aktif. Aktifkan di "
                  "Supabase → Database → Extensions → unaccent, lalu ulangi.")
        if "pgbouncer" in hasil.stderr.lower() or "prepared statement" in hasil.stderr.lower():
            print("\nPETUNJUK: pakai koneksi Direct (port 5432), bukan pooler transaksi (6543).")
    return hasil.returncode


# ---------------------------------------------------------------- cara 2: python
def _jalankan_sql(koneksi, nama_driver: str, sql: str) -> None:
    """Satu berkas berisi banyak pernyataan (begin … commit).

    psycopg 3 memakai protokol extended yang menolak banyak pernyataan sekaligus, jadi
    dipakai ClientCursor (binding di sisi klien, seperti psql). Bila tidak tersedia,
    pernyataan dipecah dan dijalankan satu per satu.
    """
    if nama_driver == "psycopg3":
        try:
            from psycopg import ClientCursor
            with koneksi.cursor(cursor_factory=ClientCursor) as cur:
                cur.execute(sql)
            return
        except ImportError:
            pass
    try:
        with koneksi.cursor() as cur:
            cur.execute(sql)
        return
    except Exception as galat:  # noqa: BLE001
        if "multiple command" not in str(galat).lower():
            raise
    try:
        from pglast import parser as pg
    except ImportError:
        raise RuntimeError(
            "Driver ini tidak bisa menjalankan banyak pernyataan sekaligus. "
            "Pasang pglast (pip install pglast) atau jalankan lewat psql."
        )
    for potongan in pg.split(sql):
        if potongan.strip():
            with koneksi.cursor() as cur:
                cur.execute(potongan)


def lewat_python(berkas: pathlib.Path, url: str, nama_driver: str, modul) -> int:
    sql = berkas.read_text(encoding="utf-8")
    try:
        if nama_driver == "psycopg3":
            with modul.connect(url, autocommit=True) as koneksi:
                _jalankan_sql(koneksi, nama_driver, sql)
        else:
            koneksi = modul.connect(url)
            koneksi.autocommit = True
            try:
                _jalankan_sql(koneksi, nama_driver, sql)
            finally:
                koneksi.close()
    except Exception as galat:  # noqa: BLE001
        print(f"GAGAL menjalankan {berkas.name}: {galat}", file=sys.stderr)
        pesan = str(galat).lower()
        if "unaccent" in pesan:
            print("PETUNJUK: aktifkan ekstensi unaccent di Supabase → Database → Extensions.")
        if "prepared statement" in pesan or "pgbouncer" in pesan:
            print("PETUNJUK: pakai koneksi Direct (port 5432), bukan pooler (6543).")
        return 1
    return 0


def _satu_nilai(kueri: str, url: str, cara: str, nama_driver, modul):
    if cara == "psql":
        hasil = subprocess.run(["psql", url, "-t", "-A", "-c", kueri], capture_output=True, text=True)
        if hasil.returncode != 0:
            return None, hasil.stderr.strip()
        return (hasil.stdout.strip() or ""), ""
    try:
        if nama_driver == "psycopg3":
            with modul.connect(url, autocommit=True) as koneksi:
                with koneksi.cursor() as cur:
                    cur.execute(kueri)
                    return cur.fetchone()[0], ""
        koneksi = modul.connect(url)
        koneksi.autocommit = True
        try:
            with koneksi.cursor() as cur:
                cur.execute(kueri)
                return cur.fetchone()[0], ""
        finally:
            koneksi.close()
    except Exception as galat:  # noqa: BLE001
        return None, str(galat)


def ping(url: str, cara: str, nama_driver, modul) -> int:
    versi, galat = _satu_nilai("select version()", url, cara, nama_driver, modul)
    if galat:
        print(f"GAGAL menyambung: {galat.splitlines()[0][:200]}")
        petunjuk = galat.lower()
        if "password authentication" in petunjuk or "tenant or user not found" in petunjuk:
            print("PETUNJUK: periksa sandi & nama pengguna. Sandi dengan karakter khusus (@ : / #) "
                  "harus di-URL-encode: @ → %40, # → %23, : → %3A, / → %2F.")
            print("          Di Supabase, salin ulang lewat tombol 'Copy' pada Connection string.")
        if "could not translate host" in petunjuk or "name or service not known" in petunjuk:
            print("PETUNJUK: pakai Connection string dari Supabase apa adanya (host pooler, bukan db.<ref>.supabase.co).")
        if "connection refused" in petunjuk or "timeout" in petunjuk or "no route" in petunjuk:
            print("PETUNJUK: koneksi Direct (port 5432 pada db.<ref>.supabase.co) hanya IPv6 di banyak proyek. "
                  "Pakai 'Session pooler' (host aws-0-<wilayah>.pooler.supabase.com, port 5432) yang IPv4.")
        if "sslmode" in petunjuk or "ssl" in petunjuk:
            print("PETUNJUK: tambahkan ?sslmode=require di ujung DSN.")
        return 1
    print(f"Tersambung. Server: {versi.split(',')[0]}")
    tabel, _ = _satu_nilai("select coalesce(to_regclass('public.bop_satuan')::text, 'belum ada')",
                          url, cara, nama_driver, modul)
    jumlah, _ = _satu_nilai(
        "select case when to_regclass('public.bop_satuan') is null then 0 "
        "else (select count(*) from public.bop_satuan) end", url, cara, nama_driver, modul)
    print(f"Tabel bop_satuan: {tabel} · baris: {jumlah}")
    if str(jumlah) == "0":
        print("\nLangkah berikutnya: python3 scripts/pasang_bop.py   (migrasi + seed)")
    else:
        print("\nModul BOP sudah terpasang. Verifikasi: python3 scripts/pasang_bop.py --cek")
    return 0


def cek_isi(url: str, cara: str, nama_driver, modul) -> int:
    baris = []
    for label, kueri in VERIFIKASI:
        if cara == "psql":
            hasil = subprocess.run(["psql", url, "-t", "-A", "-c", kueri],
                                   capture_output=True, text=True)
            if hasil.returncode != 0:
                print(f"{label}: GAGAL — {hasil.stderr.strip()[:120]}")
                return 1
            nilai = (hasil.stdout.strip() or "0")
        else:
            if nama_driver == "psycopg3":
                with modul.connect(url, autocommit=True) as koneksi:
                    with koneksi.cursor() as cur:
                        cur.execute(kueri)
                        nilai = cur.fetchone()[0]
            else:
                koneksi = modul.connect(url)
                koneksi.autocommit = True
                try:
                    with koneksi.cursor() as cur:
                        cur.execute(kueri)
                        nilai = cur.fetchone()[0]
                finally:
                    koneksi.close()
        baris.append((label, nilai))
    print("\nISI DATABASE SEKARANG")
    for label, nilai in baris:
        if isinstance(nilai, int) and nilai > 1_000_000_000:
            print(f"  {label:32} Rp{nilai:,}".replace(",", "."))
        else:
            print(f"  {label:32} {nilai}")
    harapan = {"tabel bop_satuan": 9542, "tabel bop_penyaluran": 507,
               "temuan afirmasi tanpa NPSN": 39, "daerah belum lengkap": 36}
    salah = [(l, n, harapan[l]) for l, n in baris if l in harapan and int(n or 0) != harapan[l]]
    if salah:
        print("\nBELUM SESUAI HARAPAN:")
        for l, n, h in salah:
            print(f"  {l}: ada {n}, seharusnya {h}")
        return 1
    print("\nSemua angka sesuai (9.542 satuan · 507 penyaluran · 39 temuan · 36 daerah).")
    return 0


# ---------------------------------------------------------------- cara 3: potongan
def pisah_seed() -> int:
    try:
        from pglast import parser as pg
    except ImportError:
        sys.exit("butuh paket pglast: pip install pglast")
    teks = SEED.read_text(encoding="utf-8")
    # `split` memotong tepat pada batas pernyataan SQL (bukan pada tanda ';' di dalam teks)
    bagian = [b for b in pg.split(teks) if b.strip()]
    TUJUAN_POTONGAN.mkdir(parents=True, exist_ok=True)
    for lama in TUJUAN_POTONGAN.glob("potongan-*.sql"):
        lama.unlink()

    berkas, isi, nomor, jumlah_baris = [], ['begin;\n'], 1, 0
    def tutup():
        nonlocal isi, nomor
        isi.append("commit;\n")
        nama = TUJUAN_POTONGAN / f"potongan-{nomor:02d}.sql"
        nama.write_text("".join(isi), encoding="utf-8")
        berkas.append((nama, sum(1 for b in bagian if "bop_satuan" in b)))
        isi = ['begin;\n']
        nomor += 1

    for b in bagian:
        if b.strip().lower() in ("begin;", "commit;"):
            continue
        if len("".join(isi)) + len(b) > MAKS_BYTE and len(isi) > 1:
            tutup()
        isi.append(b.strip().rstrip(";") + ";\n")
        jumlah_baris += 1
    if len(isi) > 1:
        tutup()

    indeks = ["# Seed BOP 2026 — potongan untuk SQL Editor", "",
              f"Total {len(berkas)} berkas, tiap berkas di bawah {MAKS_BYTE // 1000} KB supaya enak ditempel.",
              "Setiap potongan diawali `begin;` dan diakhiri `commit;`, serta memakai "
              "`on conflict do nothing` — aman diulang bila ada yang gagal.", "",
              "Tempel **berurutan** di SQL Editor Supabase (New query → tempel → Run).", "",
              "| Berkas | Ukuran |", "| --- | --- |"]
    for nama, _ in berkas:
        indeks.append(f"| `{nama.name}` | {nama.stat().st_size:,} byte |")
    indeks += ["", "Setelah potongan terakhir, jalankan verifikasi:", "",
               "```bash", "python3 scripts/pasang_bop.py --cek", "```"]
    (TUJUAN_POTONGAN / "README.md").write_text("\n".join(indeks) + "\n", encoding="utf-8")

    total = sum(f.stat().st_size for f, _ in berkas)
    print(f"{len(berkas)} potongan ditulis ke {TUJUAN_POTONGAN.relative_to(AKAR)}/ "
          f"({total:,} byte, asli {SEED.stat().st_size:,} byte)")
    for nama, _ in berkas:
        print(f"  {nama.name}  {nama.stat().st_size:>8,} byte")
    if abs(total - SEED.stat().st_size) > 0.25 * SEED.stat().st_size:
        print("PERINGATAN: ukuran total potongan jauh dari berkas asli — periksa ulang.", file=sys.stderr)
        return 1
    return 0


# ---------------------------------------------------------------- cakupan
def tambah_cakupan(email: str, level: str, wilayah, url: str, cara: str, nama_driver, modul) -> int:
    if level not in ("nasional", "provinsi", "kabupaten", "kecamatan", "desa", "warga"):
        sys.exit("level harus: nasional / provinsi / kabupaten / kecamatan / desa / warga")
    provinsi = wilayah[0] if len(wilayah) > 0 else None
    kabupaten = wilayah[1] if len(wilayah) > 1 else None
    kecamatan = wilayah[2] if len(wilayah) > 2 else None
    role = "super_admin" if level == "nasional" else ("pengawas" if level == "kecamatan" else "admin_wilayah")

    def kut(v):
        return "null" if v is None else "'" + v.replace("'", "''") + "'"

    if level in ("desa", "warga"):
        sql = (
            "insert into public.bop_scope_members (user_id, level, village_id, role)\n"
            f"select id, '{level}', v.id, 'operator' from auth.users u\n"
            f"join public.villages v on v.nama = {kut(provinsi)} where u.email = {kut(email)}\n"
            "on conflict do nothing;"
        )
    else:
        sql = (
            "insert into public.bop_scope_members (user_id, level, provinsi, kabupaten, kecamatan, role)\n"
            f"select id, '{level}', {kut(provinsi)}, {kut(kabupaten)}, {kut(kecamatan)}, '{role}'\n"
            f"from auth.users where email = {kut(email)}\n"
            "on conflict do nothing;"
        )
    print("SQL yang dijalankan:\n" + sql + "\n")
    if cara == "psql":
        hasil = subprocess.run(["psql", url, "-v", "ON_ERROR_STOP=1", "-c", sql],
                               capture_output=True, text=True)
        print(hasil.stdout.strip() or hasil.stderr.strip())
        if hasil.returncode != 0:
            print("PETUNJUK: pastikan pengguna sudah ada di auth.users (sudah mendaftar).", file=sys.stderr)
        return hasil.returncode
    if nama_driver == "psycopg3":
        with modul.connect(url, autocommit=True) as koneksi:
            with koneksi.cursor() as cur:
                cur.execute(sql)
                print(cur.statusmessage)
    else:
        koneksi = modul.connect(url)
        koneksi.autocommit = True
        try:
            with koneksi.cursor() as cur:
                cur.execute(sql)
                print(cur.statusmessage)
        finally:
            koneksi.close()
    return 0


# ---------------------------------------------------------------- utama
def main():
    p = argparse.ArgumentParser(description="Pasang modul BOP Kesetaraan v0.8")
    p.add_argument("--ping", action="store_true", help="uji sambungan tanpa memasang apa pun")
    p.add_argument("--cek", action="store_true", help="hanya verifikasi isi tabel")
    p.add_argument("--pisah", action="store_true", help="pecah seed untuk SQL Editor")
    p.add_argument("--dry-run", action="store_true", help="periksa berkas tanpa menyentuh database")
    p.add_argument("--hanya-seed", action="store_true", help="lewati migrasi (sudah pernah dipasang)")
    p.add_argument("--pakai-python", action="store_true",
                   help="paksa jalur driver Python walau psql tersedia")
    p.add_argument("--cakupan", nargs=3, metavar=("EMAIL", "LEVEL", "WILAYAH"),
                   help="beri cakupan BOP kepada satu pengguna")
    a = p.parse_args()

    if a.pisah:
        sys.exit(pisah_seed())

    for berkas in (MIGRASI, SEED):
        if not berkas.exists():
            sys.exit(f"berkas tidak ditemukan: {berkas}")

    if a.dry_run:
        print("BERKAS YANG AKAN DIJALANKAN")
        for berkas in ([MIGRASI] if not a.hanya_seed else []) + [SEED]:
            print(f"  {berkas.relative_to(AKAR)}  {berkas.stat().st_size:,} byte")
        print(f"\npsql tersedia : {'ya' if ada_psql() else 'tidak'}")
        nama_driver, _ = driver()
        print(f"driver python : {nama_driver or 'tidak ada (pip install \"psycopg[binary]\")'}")
        print("Database tidak disentuh (--dry-run).")
        sys.exit(0)

    url = dsn()
    cara = "psql" if (ada_psql() and not a.pakai_python) else "python"
    nama_driver, modul = driver()
    if cara == "python" and nama_driver is None:
        sys.exit(
            "Tidak ada psql maupun driver Python.\n"
            "Pilih salah satu:\n"
            "  1. pip install \"psycopg[binary]\"      lalu ulangi perintah ini\n"
            "  2. python3 scripts/pasang_bop.py --pisah   lalu tempel potongan di SQL Editor Supabase\n"
            "  3. pasang psql: apt install postgresql-client · brew install libpq · winget install PostgreSQL.psql"
        )
    print(f"Menghubungi {samarkan(url)} lewat {cara}"
          + (f" ({nama_driver})" if cara == "python" else "") + "\n")

    if a.ping:
        sys.exit(ping(url, cara, nama_driver, modul))
    if a.cek:
        sys.exit(cek_isi(url, cara, nama_driver, modul))
    if a.cakupan:
        sys.exit(tambah_cakupan(a.cakupan[0], a.cakupan[1], a.cakupan[2].split(","),
                                url, cara, nama_driver, modul))

    langkah = ([("migrasi", MIGRASI)] if not a.hanya_seed else []) + [("seed", SEED)]
    for label, berkas in langkah:
        print(f"→ {label}: {berkas.name} ({berkas.stat().st_size:,} byte)…")
        kode = lewat_psql(berkas, url) if cara == "psql" else lewat_python(berkas, url, nama_driver, modul)
        if kode != 0:
            sys.exit(f"gagal pada tahap {label} (kode {kode})")
    print("→ selesai. Verifikasi:\n")
    sys.exit(cek_isi(url, cara, nama_driver, modul))


if __name__ == "__main__":
    main()
