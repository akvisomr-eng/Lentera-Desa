#!/usr/bin/env python3
"""Pastikan migrasi berversi 14 digit, unik, dan berurutan."""
import pathlib
import re
import sys

berkas = sorted(pathlib.Path("supabase/migrations").glob("*.sql"))
if not berkas:
    sys.exit("tidak ada migrasi")
versi = [b.name.split("_")[0] for b in berkas]
masalah = []
if not all(re.fullmatch(r"\d{14}", v) for v in versi):
    masalah.append("ada nama migrasi yang versinya bukan 14 digit")
if len(set(versi)) != len(versi):
    masalah.append("ada dua migrasi dengan versi sama")
if versi != sorted(versi):
    masalah.append("nama migrasi tidak berurutan")
if masalah:
    sys.exit("; ".join(masalah))
print(f"{len(berkas)} migrasi: versi unik, 14 digit, berurutan")
