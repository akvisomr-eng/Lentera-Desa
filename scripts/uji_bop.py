#!/usr/bin/env python3
"""Jalankan tests/bop_rls_test.sql lalu tampilkan 22 pemeriksaan RLS/RPC modul BOP.

Semua dikerjakan di dalam SATU transaksi yang diakhiri ROLLBACK, jadi tidak ada data uji
yang tertinggal di database — sama seperti berkas uji lain di repo ini.

    export DATABASE_URL='postgresql://...'      # PowerShell: $env:DATABASE_URL = "..."
    python3 scripts/uji_bop.py

Keluaran: tabel uji/peran/harap/dapat/putusan. Kode keluar 1 bila ada baris SALAH.
"""
import os
import pathlib
import shutil
import subprocess
import sys

for aliran in (sys.stdout, sys.stderr):
    try:
        aliran.reconfigure(encoding="utf-8", errors="replace")
    except Exception:  # noqa: BLE001
        pass

AKAR = pathlib.Path(__file__).resolve().parent.parent
UJI = AKAR / "tests" / "bop_rls_test.sql"
RINGKAS = ("select uji, peran, harap, dapat, "
           "case when dapat like harap || '%' then 'OK' else 'SALAH' end as putusan "
           "from public._bopuji order by id")


def samarkan(url: str) -> str:
    if "@" not in url:
        return url
    kepala, ekor = url.split("@", 1)
    return f"postgresql://{kepala.rsplit('/', 1)[-1].split(':')[0]}:••••@{ekor}"


def dsn() -> str:
    url = (os.environ.get("DATABASE_URL") or os.environ.get("SUPABASE_DB_URL") or "").strip()
    if not url:
        berkas = AKAR / ".env.local"
        if berkas.exists():
            for baris in berkas.read_text(encoding="utf-8").splitlines():
                if baris.strip().startswith("DATABASE_URL="):
                    url = baris.split("=", 1)[1].strip().strip('"').strip("'")
                    break
    if not url:
        sys.exit("DATABASE_URL belum diisi (lihat PASANG-WINDOWS.md langkah 1).")
    return url.replace("postgres://", "postgresql://", 1)


def tanpa_meta(teks: str) -> str:
    """Buang perintah meta psql (\\set, \\echo) yang bukan SQL."""
    return "\n".join(b for b in teks.splitlines() if not b.lstrip().startswith("\\"))


def lewat_psql(url: str) -> int:
    hasil = subprocess.run(["psql", url, "-v", "ON_ERROR_STOP=1", "-f", str(UJI)],
                           capture_output=True, text=True)
    print(hasil.stdout[-6000:])
    if hasil.returncode != 0:
        print(hasil.stderr[-2000:], file=sys.stderr)
    return hasil.returncode


def lewat_python(url: str) -> int:
    try:
        import psycopg
    except ImportError:
        sys.exit('butuh psycopg: pip install "psycopg[binary]"')
    from psycopg import ClientCursor

    teks = tanpa_meta(UJI.read_text(encoding="utf-8"))
    try:
        from pglast import parser as pg
        pernyataan = [p for p in pg.split(teks) if p.strip()]
    except ImportError:
        pernyataan = [teks]

    try:
        with psycopg.connect(url) as koneksi:      # autocommit=False → bisa di-rollback
            with koneksi.cursor(cursor_factory=ClientCursor) as cur:
                for p in pernyataan:
                    cur.execute(p)
            with koneksi.cursor() as cur:
                cur.execute(RINGKAS)
                baris = cur.fetchall()
            koneksi.rollback()
    except Exception as galat:  # noqa: BLE001
        pesan = str(galat)
        print(f"GAGAL menjalankan uji: {pesan.splitlines()[0][:200]}")
        rendah = pesan.lower()
        if "connection" in rendah or "refused" in rendah or "timeout" in rendah:
            print("PETUNJUK: pakai Session pooler Supabase (port 5432), bukan Direct (IPv6).")
        if "does not exist" in rendah or "undefined" in rendah:
            print("PETUNJUK: jalankan dulu migrasi v0.8 (python3 scripts/pasang_bop.py).")
        if "permission" in rendah or "policy" in rendah:
            print("PETUNJUK: akun koneksi harus pemilik tabel (postgres), bukan peran anon.")
        return 1

    if not baris:
        print("Tidak ada hasil pemeriksaan — periksa apakah migrasi v0.8 sudah dipasang.")
        return 1
    lebar = max(len(str(b[0])) for b in baris)
    print(f"{'uji':<{lebar}}  {'peran':<10} {'harap':<14} {'dapat':<22} putusan")
    salah = 0
    for uji, peran, harap, dapat, putusan in baris:
        print(f"{uji:<{lebar}}  {peran:<10} {harap:<14} {str(dapat):<22} {putusan}")
        salah += putusan != "OK"
    print(f"\n{len(baris) - salah} dari {len(baris)} pemeriksaan sesuai."
          f"{' Semua lulus.' if salah == 0 else f' {salah} menyimpang.'}")
    print("Transaksi di-ROLLBACK: tidak ada data uji yang tertinggal.")
    return 0 if salah == 0 else 1


def main() -> int:
    if not UJI.exists():
        sys.exit(f"berkas uji tidak ditemukan: {UJI}")
    url = dsn()
    cara = "psql" if (shutil.which("psql") and "--pakai-python" not in sys.argv) else "python"
    print(f"Menguji {UJI.relative_to(AKAR)} pada {samarkan(url)} lewat {cara}\n")
    return lewat_psql(url) if cara == "psql" else lewat_python(url)


if __name__ == "__main__":
    sys.exit(main())
