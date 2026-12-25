#!/usr/bin/env python3
"""Bangun app/lentera-desa.html (satu berkas) dari index.html + styles.css + app.js.

Dipakai juga oleh CI untuk memastikan berkas tunggal tidak pernah basi.
    python3 scripts/build_app.py            # tulis berkas
    python3 scripts/build_app.py --cek      # gagal bila berkas tunggal tidak sinkron
"""
import pathlib
import sys

akar = pathlib.Path(__file__).resolve().parent.parent
app = akar / "app"
index = (app / "index.html").read_text(encoding="utf-8")
css = (app / "styles.css").read_text(encoding="utf-8")
js = "\n".join((app / f).read_text(encoding="utf-8") for f in ("app.js", "bop-data.js", "bop.js"))

keluaran = index.replace(
    '<link rel="stylesheet" href="styles.css">', "<style>\n" + css + "\n</style>"
).replace(
    '<script src="app.js"></script>\n  <script src="bop-data.js"></script>\n  <script src="bop.js"></script>',
    "<script>\n" + js + "\n</script>"
)

if "<style>" not in keluaran or "<script>\n" not in keluaran:
    sys.exit("gagal menyisipkan CSS/JS — periksa penanda di app/index.html")

tujuan = app / "lentera-desa.html"
if "--cek" in sys.argv:
    if not tujuan.exists() or tujuan.read_text(encoding="utf-8") != keluaran:
        sys.exit("app/lentera-desa.html tidak sinkron; jalankan: python3 scripts/build_app.py")
    print("berkas tunggal sinkron")
else:
    tujuan.write_text(keluaran, encoding="utf-8")
    print(f"menulis {tujuan.relative_to(akar)} ({len(keluaran)} byte)")
