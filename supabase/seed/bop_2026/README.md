# Seed BOP 2026 — potongan untuk SQL Editor

Total 7 berkas, tiap berkas di bawah 180 KB supaya enak ditempel.
Setiap potongan diawali `begin;` dan diakhiri `commit;`, serta memakai `on conflict do nothing` — aman diulang bila ada yang gagal.

Tempel **berurutan** di SQL Editor Supabase (New query → tempel → Run).

| Berkas | Ukuran |
| --- | --- |
| `potongan-01.sql` | 136,728 byte |
| `potongan-02.sql` | 177,676 byte |
| `potongan-03.sql` | 134,148 byte |
| `potongan-04.sql` | 143,402 byte |
| `potongan-05.sql` | 140,298 byte |
| `potongan-06.sql` | 156,780 byte |
| `potongan-07.sql` | 56,537 byte |

Setelah potongan terakhir, jalankan verifikasi:

```bash
python3 scripts/pasang_bop.py --cek
```
