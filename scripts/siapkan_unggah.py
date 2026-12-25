#!/usr/bin/env python3
"""Menyiapkan daftar unggah GitHub tanpa kredensial git.

Membandingkan setiap berkas terlacak dengan isinya di GitHub (`main`) lewat
raw.githubusercontent.com, lalu menulis ke folder home pengguna:
  - unggah-github.md   : daftar berkas baru / berubah + sha256
  - unggah-github.zip  : salinan berkas tersebut + MANIFEST.md

Jalankan (Linux/macOS):  python3 scripts/siapkan_unggah.py
Jalankan (Windows):      py -3 scripts/siapkan_unggah.py
Ganti folder keluaran:   python3 scripts/siapkan_unggah.py --keluar D:/unggahan

Bila `git` tidak tersedia, daftar berkas disusun dengan menelusuri folder
(dengan pengecualian yang sama seperti .gitignore umum).
"""
import hashlib
import io
import pathlib
import sys
import urllib.error
import urllib.request
import zipfile

REPO = "akvisomr-eng/Lentera-Desa"
CABANG = "main"
AKAR = pathlib.Path(__file__).resolve().parent.parent
# Portabel: folder home pengguna (Linux /home/user, Windows C:\Users\<nama>).
# Bisa diganti lewat argumen --keluar.
KELUAR_MD = pathlib.Path.home() / "unggah-github.md"
KELUAR_ZIP = pathlib.Path.home() / "unggah-github.zip"

# Folder yang tidak perlu diunggah (sama seperti praktik umum .gitignore).
LEWATI = {".git", "node_modules", "__pycache__", ".venv", "dist", "build", ".cache", "artifacts"}


def ambil(url: str):
    try:
        with urllib.request.urlopen(url, timeout=30) as r:
            return r.read()
    except urllib.error.HTTPError as e:
        if e.code == 404:
            return None
        raise


def daftar_berkas() -> tuple[list[str], str]:
    """Berkas terlacak + nama commit. Mundur ke penelusuran folder bila git tidak ada."""
    import subprocess

    try:
        hasil = subprocess.run(
            ["git", "ls-files"], cwd=AKAR, capture_output=True, text=True, check=True
        )
        daftar = [b for b in hasil.stdout.split() if b]
        kepala = subprocess.run(
            ["git", "rev-parse", "--short", "HEAD"],
            cwd=AKAR, capture_output=True, text=True, check=True,
        ).stdout.strip()
        return daftar, kepala
    except (FileNotFoundError, subprocess.CalledProcessError):
        daftar = sorted(
            p.relative_to(AKAR).as_posix()
            for p in AKAR.rglob("*")
            if p.is_file() and not (set(p.relative_to(AKAR).parts) & LEWATI)
            and not p.name.endswith((".pyc", ".zip", ".log", ".bundle"))
        )
        return daftar, "(tanpa git — daftar berkas disusun dari folder)"


def main() -> int:
    global KELUAR_MD, KELUAR_ZIP

    if "--keluar" in sys.argv:
        folder = pathlib.Path(sys.argv[sys.argv.index("--keluar") + 1])
        folder.mkdir(parents=True, exist_ok=True)
        KELUAR_MD = folder / "unggah-github.md"
        KELUAR_ZIP = folder / "unggah-github.zip"

    daftar, kepala = daftar_berkas()

    baru, berubah, sama = [], [], []
    for jalur in daftar:
        isi = (AKAR / jalur).read_bytes()
        sha = hashlib.sha256(isi).hexdigest()
        jauh = ambil(f"https://raw.githubusercontent.com/{REPO}/{CABANG}/{jalur}")
        if jauh is None:
            baru.append((jalur, sha, len(isi)))
        elif hashlib.sha256(jauh).hexdigest() != sha:
            berubah.append((jalur, sha, len(isi)))
        else:
            sama.append(jalur)

    perlu = baru + berubah
    if not perlu:
        print("Tidak ada yang perlu diunggah: repo GitHub sudah sama dengan HEAD", kepala)
        return 0

    baris_md = [
        "# Daftar unggah GitHub — Lentera Desa",
        "",
        f"Commit lokal: `{kepala}` · berkas terlacak: {len(daftar)} · "
        f"**baru {len(baru)} · berubah {len(berubah)} · sama {len(sama)}**",
        "",
        "Dibandingkan per berkas dengan `raw.githubusercontent.com` — bukan asumsi.",
        "",
        "## Berkas baru",
        "",
        "| Berkas | Byte | sha256 (16) |",
        "| --- | ---: | --- |",
    ]
    for jalur, sha, ukuran in baru:
        baris_md.append(f"| `{jalur}` | {ukuran} | `{sha[:16]}` |")
    baris_md += ["", "## Berkas berubah", "", "| Berkas | Byte | sha256 (16) |", "| --- | ---: | --- |"]
    for jalur, sha, ukuran in berubah:
        baris_md.append(f"| `{jalur}` | {ukuran} | `{sha[:16]}` |")
    baris_md += [
        "",
        "## Cara mengunggah (lewat web, tanpa git)",
        "",
        "- **Berkas baru**: buka `https://github.com/" + REPO + "/new/" + CABANG + "?filename=<jalur lengkap>`, tempel isi, Commit.",
        "- **Berkas berubah**: buka berkasnya → ikon pensil → `Ctrl+A`, `Delete`, tempel isi baru → Commit.",
        "- **Jangan pakai Rename** (jalur relatif bisa menjadi `scripts/scripts/…`).",
        "- Berkas zip ini memuat salinan semua berkas di atas, jadi isinya bisa disalin langsung.",
        "",
    ]
    KELUAR_MD.write_text("\n".join(baris_md))

    buf = io.BytesIO()
    with zipfile.ZipFile(buf, "w", zipfile.ZIP_DEFLATED) as z:
        z.writestr("MANIFEST.md", "\n".join(baris_md))
        for jalur, sha, ukuran in perlu:
            z.writestr(jalur, (AKAR / jalur).read_bytes())
    KELUAR_ZIP.write_bytes(buf.getvalue())

    print(f"baru {len(baru)} · berubah {len(berubah)} · sama {len(sama)} · total {len(daftar)}")
    print(f"{KELUAR_MD} ({KELUAR_MD.stat().st_size} byte)")
    print(f"{KELUAR_ZIP} ({KELUAR_ZIP.stat().st_size} byte, {len(perlu) + 1} berkas)")
    return 0


if __name__ == "__main__":
    sys.exit(main())
