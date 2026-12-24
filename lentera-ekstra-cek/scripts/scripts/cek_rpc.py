#!/usr/bin/env python3
"""Setiap aksi di Edge Function app-api harus punya RPC yang benar-benar ada di migrasi."""
import pathlib
import re
import sys

fungsi = pathlib.Path("supabase/functions/app-api/index.ts").read_text(encoding="utf-8")
rpc = sorted(set(re.findall(r'rpc:\s*"([a-z_]+)"', fungsi)))
if not rpc:
    sys.exit("tidak ada aksi terbaca dari app-api/index.ts")

migrasi = "\n".join(p.read_text(encoding="utf-8") for p in pathlib.Path("supabase/migrations").glob("*.sql"))
hilang = [n for n in rpc if not re.search(rf"function\s+public\.{n}\s*\(", migrasi)]

print(f"{len(rpc)} aksi app-api diperiksa terhadap migrasi")
if hilang:
    print("RPC belum ada di migrasi:", ", ".join(hilang))
    sys.exit(1)
print("semua RPC ditemukan")
