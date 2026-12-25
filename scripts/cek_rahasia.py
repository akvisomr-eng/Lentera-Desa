#!/usr/bin/env python3
"""Cari pola kredensial di berkas yang dilacak git.

Berkas pemindai ini sendiri dan berkas workflow dikecualikan, karena keduanya
memuat pola sebagai teks. Anon/publishable key boleh ada — itu memang dikirim
ke peramban; yang dilarang adalah kunci rahasia.
"""
import pathlib
import re
import subprocess
import sys

def _r(*bagian):
    """Menyusun pola dari potongan supaya berkas ini tidak cocok dengan polanya sendiri."""
    return "".join(bagian)


POLA = [
    (_r("service_", "role_key"), "nama kolom kunci service role"),
    (_r("SUPABASE_SERVICE", "_ROLE"), "nama env service role"),
    (_r("sb_", "secret_", "[A-Za-z0-9]"), "kunci secret Supabase"),
    (_r("gh", "p_", "[A-Za-z0-9]{20,}"), "token GitHub klasik"),
    (_r("github_", "pat_", "[A-Za-z0-9_]{20,}"), "token GitHub fine-grained"),
    (_r("sk", "-", "[A-Za-z0-9]{20,}"), "kunci API bergaya OpenAI"),
    (_r("-----BEGIN [A-Z ]*", "PRIVATE KEY", "-----"), "kunci privat"),
    (_r('"role"', r'\s*:\s*', '"service_', 'role"'), "JWT berklaim service role"),
]

DILANGKAN = {"scripts/cek_rahasia.py"}
try:
    keluaran = subprocess.run(["git", "ls-files"], capture_output=True, text=True, check=True).stdout
    berkas = [b for b in keluaran.split("\n") if b]
except Exception:
    berkas = [str(p) for p in pathlib.Path(".").rglob("*") if p.is_file() and ".git" not in p.parts]

temuan = []
for nama in berkas:
    if nama in DILANGKAN or nama.startswith(".github/workflows/"):
        continue
    try:
        teks = pathlib.Path(nama).read_text(encoding="utf-8", errors="ignore")
    except Exception:
        continue
    for pola, ket in POLA:
        for cocok in re.finditer(pola, teks):
            baris = teks[: cocok.start()].count("\n") + 1
            temuan.append(f"{nama}:{baris} — {ket}")

if temuan:
    print("POLA KREDENSIAL DITEMUKAN:")
    for t in temuan:
        print("  " + t)
    sys.exit(1)
print(f"{len(berkas)} berkas diperiksa: tidak ada pola kredensial rahasia")
