#!/usr/bin/env python3
"""Cetak 8 laporan BOP Kesetaraan untuk pemerintah + 1 berita acara uji petik.

Sumber: app/bop-data.js (dibuat scripts/siapkan_bop_data.py dari Kepmendikdasmen 1/P/2026,
182/2026, 61/2026 dan portal BOS Salur). Tidak ada angka yang dihitung ulang di luar sumber.

Keluaran: artifacts/laporan-bop/*.xlsx dan .docx
    python3 scripts/cetak_laporan_bop.py
"""
import hashlib
import json
import pathlib
import datetime as dt

import openpyxl
from openpyxl.styles import Font, PatternFill, Alignment, Border, Side
from openpyxl.utils import get_column_letter
from docx import Document
from docx.shared import Pt, Cm
from docx.enum.text import WD_ALIGN_PARAGRAPH

AKAR = pathlib.Path(__file__).resolve().parent.parent
KELUAR = AKAR / "artifacts" / "laporan-bop"
HARI_INI = dt.date.today().isoformat()

HIJAU, MERAH, EMAS, TINTA = "1F6B46", "9B2C2C", "8A6D1F", "2B3A33"
KEPALA = PatternFill("solid", fgColor=HIJAU)
KEPALA_MERAH = PatternFill("solid", fgColor=MERAH)
ZEBRA = PatternFill("solid", fgColor="F2F7F4")
KUNING = PatternFill("solid", fgColor="FFF4D6")
MERAH_MUDA = PatternFill("solid", fgColor="FDECEC")
tebal_putih = Font(bold=True, color="FFFFFF", size=9, name="Calibri")
tipis = Side(style="thin", color="C9D6CE")
KOTAK = Border(left=tipis, right=tipis, top=tipis, bottom=tipis)


def muat():
    teks = (AKAR / "app" / "bop-data.js").read_text(encoding="utf-8")
    return json.loads(teks.split("window.BOP_DATA = ", 1)[1].rstrip().rstrip(";"))


D = muat()
N = D["nasional"]
KENDALA = D["kendala"]


def rp(n):
    return "Rp" + f"{int(n or 0):,}".replace(",", ".")


def lembar(judul, subjudul, kolom, baris, lebar, catatan=None, warna_kepala=KEPALA):
    wb = openpyxl.Workbook()
    ws = wb.active
    ws.title = "Laporan"
    ws.sheet_view.showGridLines = False
    ws["A1"] = judul
    ws["A1"].font = Font(bold=True, size=14, color=TINTA)
    ws["A2"] = subjudul
    ws["A2"].font = Font(size=9, italic=True, color="4A5A50")
    ws.merge_cells(start_row=2, start_column=1, end_row=2, end_column=min(len(kolom), 12))
    ws["A3"] = f"Dicetak {HARI_INI} · Lentera Desa v0.8 · sumber: Kepmendikdasmen 1/P/2026, 182/2026, 61/2026 + portal BOS Salur"
    ws["A3"].font = Font(size=8, color="6B7A72")
    r0 = 5
    for j, k in enumerate(kolom, start=1):
        c = ws.cell(r0, j, k)
        c.font = tebal_putih
        c.fill = warna_kepala
        c.border = KOTAK
        c.alignment = Alignment(horizontal="center", vertical="center", wrap_text=True)
    ws.row_dimensions[r0].height = 30
    for i, baris_ in enumerate(baris, start=1):
        for j, nilai in enumerate(baris_, start=1):
            c = ws.cell(r0 + i, j, nilai)
            c.font = Font(size=9)
            c.border = KOTAK
            if isinstance(nilai, (int, float)) and j in (lebar.get("angka") or []):
                c.number_format = "#,##0"
            if isinstance(nilai, float) and j in (lebar.get("persen") or []):
                c.number_format = "0.00%"
            if i % 2 == 0:
                c.fill = ZEBRA
    for j, w in enumerate(lebar.get("kolom", []), start=1):
        ws.column_dimensions[get_column_letter(j)].width = w
    if catatan:
        r = r0 + len(baris) + 2
        for teks in catatan:
            c = ws.cell(r, 1, teks)
            c.font = Font(size=8.5, italic=True, color=MERAH if "JANGAN" in teks else "4A5A50")
            c.alignment = Alignment(wrap_text=True, vertical="top")
            ws.merge_cells(start_row=r, start_column=1, end_row=r, end_column=min(len(kolom), 10))
            ws.row_dimensions[r].height = 28
            r += 1
    ws.freeze_panes = ws.cell(r0 + 1, 1)
    return wb


def simpan(wb, nama):
    tujuan = KELUAR / nama
    wb.save(tujuan)
    return tujuan


# ---------------------------------------------------------------- 01 rekap nasional
def laporan_nasional():
    baris = []
    for i, (prov, satuan, peserta, alokasi, jml_kab) in enumerate(D["provinsi"]):
        kab_prov = [k for k in D["kabupaten"] if k[0] == i]
        pagu = sum(k[10] or 0 for k in kab_prov)
        terima = sum(k[11] or 0 for k in kab_prov)
        belum = sum(1 for w in D["belum"]
                    if w[0].upper().replace("PROV. ", "").startswith(prov.upper()[:10]))
        baris.append([i + 1, prov, jml_kab, satuan, peserta, alokasi,
                      pagu or None, terima or None,
                      (terima / pagu) if pagu else None, belum])
    baris.append(["", "INDONESIA", N["kabupaten"], N["satuan"], N["peserta"], N["total"],
                  N["portal_pagu"], KENDALA["satdik_terima"],
                  KENDALA["satdik_terima"] / KENDALA["satdik_portal"] if KENDALA["satdik_portal"] else None,
                  N["belum_lengkap"]])
    wb = lembar(
        "REKAP NASIONAL BOP KESETARAAN TA 2026",
        "Alokasi resmi tiga Kepmendikdasmen vs penyaluran publik (portal BOS Salur, agregat kabupaten)",
        ["No", "Provinsi", "Kab/Kota", "Satuan", "Peserta", "Alokasi (Kepmen)",
         "Pagu portal", "Satuan sudah terima", "Rasio satuan diterima", "Daerah belum lengkap"],
        baris,
        {"kolom": [5, 26, 9, 10, 11, 20, 20, 14, 12, 12], "angka": [3, 4, 5, 6, 7, 8]},
        catatan=[
            "Kolom 4–6 basis dokumen penetapan; kolom 7–9 basis portal. JANGAN menjumlahkan keduanya: "
            "pagu portal 4,5–9× lebih besar daripada Kepmen untuk daerah yang sama.",
            "Rasio satuan diterima = satuan sudah menerima / satuan menurut portal (basis portal).",
            f"Catatan data: {KENDALA['afirmasi_tanpa_npsn']} penerima Afirmasi tanpa NPSN; "
            f"{KENDALA['besar']} satuan berhak > Rp500 juta; {KENDALA['kecil']} satuan < Rp50 juta.",
        ])
    return simpan(wb, "01-rekap-nasional-2026.xlsx")


# ---------------------------------------------------------------- 02 rekap kabupaten
def laporan_kabupaten():
    baris = []
    for i, k in enumerate(sorted(D["kabupaten"], key=lambda x: (D["provinsi"][x[0]][0], -x[7]))):
        prov = D["provinsi"][k[0]][0]
        pagu, terima = k[10], k[11]
        baris.append([i + 1, prov, k[1], k[2], k[3], k[4], k[5], k[6], k[7],
                      pagu, terima,
                      (terima / pagu) if pagu else None,
                      (pagu - terima) if pagu else None,
                      "ya" if (pagu and pagu > 3 * k[7] and k[2]) else ""])
    wb = lembar(
        "REKAP KABUPATEN/KOTA — ALOKASI VS PENYALURAN",
        "Satu baris satu kabupaten/kota. Kolom \"beda basis\" menandai daerah yang angka portalnya tidak sebanding dengan Kepmen.",
        ["No", "Provinsi", "Kabupaten/Kota", "Satuan", "Peserta", "Reguler", "Kinerja", "Afirmasi",
         "Total alokasi", "Satuan (portal)", "Sudah terima", "% satuan", "Satuan belum", "Beda basis"],
        baris,
        {"kolom": [5, 22, 24, 9, 10, 16, 14, 14, 17, 12, 12, 10, 11, 10],
         "angka": [4, 5, 6, 7, 8, 9, 10, 11, 13], "persen": [12]},
        catatan=[
            "Kolom 6–9 = hak menurut Kepmendikdasmen 1/P/2026, 182/2026, 61/2026.",
            "Kolom 10–13 = penyaluran portal BOS Salur (basis berbeda). \"Satuan belum\" = kolom 10 − kolom 11.",
            "JANGAN memakai kolom portal sebagai alokasi, dan jangan mengurangkan dana Kepmen dengan dana portal.",
        ])
    return simpan(wb, "02-rekap-kabupaten-2026.xlsx")


# ---------------------------------------------------------------- 03 daftar satuan
def laporan_satuan():
    baris = []
    for i, s in enumerate(D["satuan"], start=1):
        baris.append([i, D["provinsi"][s[2]][0], D["kabupaten"][s[3]][1], s[0], s[1], s[4], s[5],
                      s[6], s[7], s[8], s[9], "", ""])
    wb = lembar(
        "DAFTAR SATUAN PENERIMA BOP KESETARAAN 2026 (PER NPSN)",
        f"{N['satuan']:,} satuan · total {rp(N['total'])} · diurut dari hak terbesar. Kolom K–L untuk tanda tangan penerima saat serah terima dokumen.",
        ["No", "Provinsi", "Kabupaten/Kota", "NPSN", "Nama Satuan", "Bentuk", "Peserta",
         "Reguler", "Kinerja", "Afirmasi", "Total hak", "Nama penerima dokumen", "Tanda tangan/tanggal"],
        baris,
        {"kolom": [5, 20, 22, 11, 42, 8, 8, 16, 14, 14, 17, 26, 24],
         "angka": [6, 7, 8, 9, 10]},
        warna_kepala=KEPALA,
        catatan=[
            "Nomor rekening tidak dimuat di laporan ini — memang tidak boleh disalin ke dokumen terbuka.",
            f"Di luar daftar ini ada {KENDALA['afirmasi_tanpa_npsn']} penerima Afirmasi yang NPSN-nya tidak tercantum "
            "di dokumen penetapan; lihat laporan 04.",
        ])
    return simpan(wb, "03-daftar-satuan-per-npsn-2026.xlsx")


# ---------------------------------------------------------------- 04 belum cair
def laporan_belum():
    baris = []
    for i, (wilayah, pagu, terima, pct) in enumerate(sorted(D["belum"], key=lambda x: x[3]), start=1):
        bagian = wilayah.replace("PROV. ", "").split("/")
        prov = bagian[0].strip().title()
        kab = bagian[1].replace("KAB. ", "").replace("KOTA ", "").strip().title() if len(bagian) > 1 else prov
        cocok = next((k for k in D["kabupaten"]
                      if k[1].lower() == kab.lower() and D["provinsi"][k[0]][0].lower() == prov.lower()), None)
        baris.append([i, prov, kab, pagu, terima, pagu - terima, pct / 100 if pct else 0.0,
                      cocok[7] if cocok else None, cocok[2] if cocok else None])
    wb = lembar(
        "DAERAH DENGAN SATUAN BELUM MENERIMA DANA",
        f"{len(D['belum'])} daerah menurut portal BOS Salur ({HARI_INI}). Diurut dari yang paling parah.",
        ["No", "Provinsi", "Kabupaten/Kota", "Satuan (portal)", "Sudah terima", "Belum terima",
         "% satuan", "Alokasi Kepmen", "Satuan (Kepmen)"],
        baris,
        {"kolom": [5, 22, 28, 12, 12, 12, 10, 18, 12],
         "angka": [4, 5, 6, 8, 9], "persen": [7]},
        warna_kepala=KEPALA_MERAH,
        catatan=[
            "Tindak lanjut: minta dinas kabupaten/kota menjelaskan satuan mana yang belum menerima dan apa kendalanya "
            "(rekening tidak valid, belum lapor realisasi TA 2025, atau usulan tutup).",
            "Yalimo (Papua Pegunungan) satu-satunya daerah 0%: 1 satuan, belum menerima sama sekali.",
        ])

    ws = wb.create_sheet("Afirmasi tanpa NPSN")
    ws.sheet_view.showGridLines = False
    ws["A1"] = "PENERIMA AFIRMASI TANPA NPSN"
    ws["A1"].font = Font(bold=True, size=12, color=MERAH)
    ws["A2"] = ("Tercantum sebagai penerima Afirmasi (Kepmendikdasmen 61/2026) tetapi NPSN tidak ada di dokumen. "
                "Permendikdasmen 8/2026 Pasal 17: penerima Afirmasi harus penerima Reguler tahun berkenaan.")
    ws["A2"].font = Font(size=9, italic=True, color="4A5A50")
    kolom = ["No", "Provinsi", "Kabupaten/Kota", "Nama satuan", "Nilai Afirmasi", "Perlu diperiksa"]
    for j, k in enumerate(kolom, start=1):
        c = ws.cell(4, j, k)
        c.font = tebal_putih
        c.fill = KEPALA_MERAH
        c.border = KOTAK
        c.alignment = Alignment(horizontal="center", wrap_text=True)
    for i, (prov, kab, nama, nilai) in enumerate(D["tanpa_npsn"], start=1):
        for j, v in enumerate([i, prov, kab, nama, nilai, "NPSN, rekening, dan dasar penetapan"], start=1):
            c = ws.cell(4 + i, j, v)
            c.font = Font(size=9)
            c.border = KOTAK
            if j == 5:
                c.number_format = "#,##0"
            if i % 2 == 0:
                c.fill = ZEBRA
    for j, w in enumerate([5, 22, 26, 46, 16, 40], start=1):
        ws.column_dimensions[get_column_letter(j)].width = w
    return simpan(wb, "04-daerah-belum-cair-2026.xlsx")


# ---------------------------------------------------------------- 05 rekonsiliasi
def laporan_rekonsiliasi():
    baris = []
    for k in D["kabupaten"]:
        if not k[10] or not k[2]:
            continue
        kelipatan = k[10] / k[2]
        baris.append([D["provinsi"][k[0]][0], k[1], k[2], k[10], kelipatan,
                      k[7], k[13], (k[13] / k[7]) if k[7] else None])
    baris.sort(key=lambda x: -x[4])
    wb = lembar(
        "REKONSILIASI PORTAL BOS SALUR vs DOKUMEN PENETAPAN",
        "Perbandingan jumlah satuan dan rupiah untuk daerah yang sama. Bahan klarifikasi resmi, bukan dasar perhitungan.",
        ["Provinsi", "Kabupaten/Kota", "Satuan (Kepmen)", "Satuan (portal)", "Kelipatan satuan",
         "Alokasi (Kepmen)", "Pagu (portal)", "Kelipatan dana"],
        baris,
        {"kolom": [22, 26, 13, 13, 13, 18, 18, 13],
         "angka": [3, 4, 6, 7], "persen": []},
        warna_kepala=KEPALA_MERAH,
        catatan=[
            "JANGAN menyimpulkan \"alokasi salah\" dari tabel ini: yang berbeda adalah basis perhitungan, "
            "bukan hanya besaran. Portal tampaknya menghitung seluruh murid Dapodik, sedangkan Kepmen memakai "
            "peserta ber-NISN usia 7–<25 tahun.",
            "Yang tetap sah dipakai dari portal: rasio satuan sudah menerima dan rasio dana cair terhadap pagu portal.",
            "Tindak lanjut: surat permintaan penjelasan ke Direktorat SMP/SMA/SMK dan Ditjen Anggaran (basis data penyaluran).",
        ])
    return simpan(wb, "05-rekonsiliasi-portal-vs-kepmen.xlsx")


# ---------------------------------------------------------------- 06 uji petik
def hash_fnv1a(teks):
    h = 2166136261
    for ch in teks:
        h ^= ord(ch)
        h = (h * 16777619) & 0xFFFFFFFF
    return h


def laporan_uji_petik(n=40):
    sampel = sorted(D["satuan"], key=lambda s: hash_fnv1a(s[0]))[:n]
    baris = []
    for i, s in enumerate(sampel, start=1):
        baris.append([i, s[0], s[1], D["kabupaten"][s[3]][1], D["provinsi"][s[2]][0], s[5], s[9],
                      "", "", "", ""])
    wb = lembar(
        f"LEMBAR UJI PETIK — {n} SATUAN (SAMPEL HASH)",
        "Sampel diambil dengan hash FNV-1a atas NPSN lalu diurutkan: metode yang sama menghasilkan sampel yang sama, "
        "sehingga bisa diulang dan dibuktikan tidak memihak.",
        ["No", "NPSN", "Nama satuan", "Kabupaten/Kota", "Provinsi", "Peserta", "Total hak",
         "Dokumen diterima (L/TL)", "Bukti belanja (L/TL)", "Daftar hadir (L/TL)", "Catatan pemeriksa"],
        baris,
        {"kolom": [5, 11, 40, 22, 20, 8, 16, 14, 14, 14, 40], "angka": [6, 7]},
        catatan=[
            "L = lengkap, TL = tidak lengkap. Dokumen yang diminta mengacu Permendikdasmen 8/2026 Pasal 56–60: "
            "laporan realisasi Tahap I paling lambat 31 Juli; terlambat memotong 2%/3%/4%; lewat 25 Oktober tidak "
            "mendapat Tahap II.",
            "Hasil uji petik diisi di aplikasi (menu Deteksi & uji petik) agar tercatat di bop_temuan dengan jejak audit.",
        ])
    tujuan = simpan(wb, "06-lembar-uji-petik.xlsx")
    return tujuan, sampel


# ---------------------------------------------------------------- 07 serapan desa (kerangka)
def laporan_serapan_desa():
    wb = lembar(
        "REKAP KONFIRMASI DESA — SERAPAN PER WILAYAH",
        "Kerangka kerja (belum berisi angka). Isi berasal dari bop_verifikasi_desa setelah admin desa "
        "mengonfirmasi penerimaan ke satuan pendidikan.",
        ["No", "Provinsi", "Kabupaten/Kota", "Kecamatan", "Desa", "NPSN satuan", "Peserta warga desa",
         "Nominal diterima", "Tanggal terima", "Status", "Bukti (tautan)"],
        [[i + 1, "", "", "", "", "", None, None, "", "", ""] for i in range(20)],
        {"kolom": [5, 20, 22, 18, 20, 11, 14, 18, 12, 14, 30], "angka": [7, 8]},
        catatan=[
            "Tabel sengaja kosong: pusat tidak menerbitkan realisasi per satuan, jadi angka di sini hanya boleh "
            "berasal dari konfirmasi desa/satuan. Lihat menu Warga → Konfirmasi penerimaan.",
            "Satu baris = satu desa × satu satuan × satu tahap. Nominal tanpa tahap akan ditolak RPC.",
        ])
    return simpan(wb, "07-konfirmasi-desa-kerangka.xlsx")


# ---------------------------------------------------------------- 08 tindak lanjut
def laporan_tindak_lanjut():
    baris = []
    i = 0
    for jenis, label, bobot in [
        ("daerah_belum_lengkap", "Daerah belum lengkap", "tinggi"),
        ("afirmasi_tanpa_npsn", "Afirmasi tanpa NPSN", "tinggi"),
        ("alokasi_di_atas_ambang", "Alokasi > Rp500 juta", "sedang"),
        ("alokasi_di_bawah_ambang", "Alokasi < Rp50 juta", "rendah"),
        ("rekonsiliasi_basis", "Beda basis angka", "tinggi"),
    ]:
        jumlah = {
            "daerah_belum_lengkap": len(D["belum"]),
            "afirmasi_tanpa_npsn": len(D["tanpa_npsn"]),
            "alokasi_di_atas_ambang": KENDALA["besar"],
            "alokasi_di_bawah_ambang": KENDALA["kecil"],
            "rekonsiliasi_basis": sum(1 for k in D["kabupaten"] if k[10] and k[2] and k[10] > 3 * k[2]),
        }[jenis]
        i += 1
        baris.append([i, label, bobot, jumlah,
                      "Minta klarifikasi dinas kab/kota" if "daerah" in jenis or "Afirmasi" in label
                      else "Masukkan sampel uji petik" if "Rp500" in label
                      else "Cek kelayakan peserta" if "Rp50" in label
                      else "Surat ke Direktorat & Ditjen Anggaran",
                      "", "", ""])
    wb = lembar(
        "LAPORAN TINDAK LANJUT TEMUAN (TRIWULAN)",
        "Rekap aturan deteksi v_bop_deteksi beserta rencana tindak lanjut. Kolom status diisi pengawas di aplikasi.",
        ["No", "Jenis temuan", "Bobot", "Jumlah", "Rencana tindak lanjut", "Penanggung jawab",
         "Batas waktu", "Status"],
        baris,
        {"kolom": [5, 30, 10, 10, 46, 26, 14, 16], "angka": [4]},
        catatan=[
            "Status tiap temuan per baris ada di aplikasi (menu Deteksi & uji petik → Tandai), tercatat di "
            "bop_temuan dengan jejak audit siapa yang menindaklanjuti dan kapan.",
        ])
    return simpan(wb, "08-tindak-lanjut-temuan.xlsx")


# ---------------------------------------------------------------- berita acara
def berita_acara(sampel):
    doc = Document()
    g = doc.styles["Normal"]
    g.font.name = "Calibri"
    g.font.size = Pt(10.5)
    for s in doc.sections:
        s.top_margin = s.bottom_margin = Cm(2)
        s.left_margin = s.right_margin = Cm(2.2)

    p = doc.add_paragraph()
    p.alignment = WD_ALIGN_PARAGRAPH.CENTER
    r = p.add_run("BERITA ACARA UJI PETIK\nBANTUAN OPERASIONAL PENYELENGGARAAN PENDIDIKAN KESETARAAN\nTAHUN ANGGARAN 2026")
    r.bold = True
    r.font.size = Pt(12)

    doc.add_paragraph(
        f"Pada hari ini, {dt.date.today().strftime('%d %B %Y')}, telah dilakukan uji petik atas penyaluran dan "
        "penggunaan BOP Kesetaraan Tahun Anggaran 2026 dengan dasar Kepmendikdasmen Nomor 1/P/2026 (Reguler), "
        "182/2026 (Kinerja), dan 61/2026 (Afirmasi) serta Permendikdasmen Nomor 8/2026."
    )
    doc.add_paragraph(
        f"Sampel ditetapkan secara reprodusibel: {len(sampel)} satuan dipilih dari seluruh penerima nasional "
        "(9.542 satuan) dengan pengurutan hash FNV-1a atas NPSN. Metode yang sama akan menghasilkan sampel yang "
        "sama, sehingga penetapan sampel dapat diuji ulang oleh pihak mana pun."
    )
    doc.add_paragraph("Satuan pendidikan yang diperiksa:").runs[0].bold = True
    tabel = doc.add_table(rows=1, cols=5)
    tabel.style = "Light Grid Accent 1"
    for j, h in enumerate(["No", "NPSN", "Nama satuan", "Kabupaten/Kota", "Total hak 2026"]):
        tabel.rows[0].cells[j].text = h
    for i, s in enumerate(sampel[:40], start=1):
        sel = tabel.add_row().cells
        sel[0].text = str(i)
        sel[1].text = s[0]
        sel[2].text = s[1]
        sel[3].text = D["kabupaten"][s[3]][1]
        sel[4].text = rp(s[9])

    doc.add_paragraph()
    doc.add_paragraph("Dokumen yang diminta dari setiap satuan:").runs[0].bold = True
    for t in ["Rekening koran / bukti transfer penerimaan Tahap I dan Tahap II;",
              "Bukti belanja sesuai komponen penggunaan (Permendikdasmen 8/2026 Pasal 56);",
              "Daftar hadir peserta didik dan jadwal pembelajaran;",
              "Laporan realisasi Tahap I (batas 31 Juli 2026) dan Tahap II;",
              "Dokumen kepatuhan: NPSN aktif, rekening atas nama lembaga, bukan rekening pribadi."]:
        doc.add_paragraph(t, style="List Bullet")

    doc.add_paragraph()
    doc.add_paragraph(
        "Catatan pembatas: aplikasi Lentera Desa tidak memuat realisasi per satuan dari sumber publik. "
        "Angka penyaluran yang dipakai pada lampiran adalah agregat kabupaten/kota dari portal BOS Salur, "
        "sedangkan kolom realisasi per satuan diisi dari konfirmasi satuan/desa. Kedua basis tidak dijumlahkan."
    )

    doc.add_paragraph()
    ttd = doc.add_table(rows=3, cols=3)
    for j, h in enumerate(["Diperiksa oleh (Inspektorat/Dinas)", "Didampingi (Pengawas Wilayah)", "Disetujui (Satuan Pendidikan)"]):
        ttd.rows[0].cells[j].text = h
    for j in range(3):
        ttd.rows[1].cells[j].text = "\n\n\n........................"
        ttd.rows[2].cells[j].text = "Nama & NIP"

    tujuan = KELUAR / "09-berita-acara-uji-petik.docx"
    doc.save(tujuan)
    return tujuan


def main():
    KELUAR.mkdir(parents=True, exist_ok=True)
    hasil = [
        laporan_nasional(),
        laporan_kabupaten(),
        laporan_satuan(),
        laporan_belum(),
        laporan_rekonsiliasi(),
    ]
    uji, sampel = laporan_uji_petik()
    hasil += [uji, laporan_serapan_desa(), laporan_tindak_lanjut(), berita_acara(sampel)]

    indeks = ["# Indeks laporan BOP Kesetaraan 2026", "",
              f"Dicetak {HARI_INI} dari app/bop-data.js (Lentera Desa v0.8).", "",
              "| Berkas | Isi | Penerima |", "| --- | --- | --- |",
              "| 01-rekap-nasional-2026.xlsx | alokasi 3 Kepmen vs penyaluran portal per provinsi | Kemendikdasmen, Itjen |",
              "| 02-rekap-kabupaten-2026.xlsx | satu baris per kabupaten + penanda beda basis | Dinas kab/kota |",
              "| 03-daftar-satuan-per-npsn-2026.xlsx | 9.542 NPSN + kolom tanda tangan | Dinas, satuan |",
              "| 04-daerah-belum-cair-2026.xlsx | 36 daerah + 39 Afirmasi tanpa NPSN | Dinas, inspektorat |",
              "| 05-rekonsiliasi-portal-vs-kepmen.xlsx | selisih basis angka + kelipatan | Direktorat, DJPb |",
              "| 06-lembar-uji-petik.xlsx | 40 sampel hash + kolom dokumen | Inspektorat |",
              "| 07-konfirmasi-desa-kerangka.xlsx | kerangka serapan per desa (kosong, jujur) | Pemdes, kecamatan |",
              "| 08-tindak-lanjut-temuan.xlsx | rekap aturan deteksi + tindak lanjut | Itjen |",
              "| 09-berita-acara-uji-petik.docx | BA siap tanda tangan | Inspektorat, satuan |", "",
              "## Sidik jari berkas", ""]
    for f in hasil:
        sidik = hashlib.sha256(f.read_bytes()).hexdigest()[:16]
        indeks.append(f"- `{f.name}` — {f.stat().st_size:,} byte — sha256:{sidik}")
    (KELUAR / "README.md").write_text("\n".join(indeks) + "\n", encoding="utf-8")

    print(f"{len(hasil)} berkas ditulis ke {KELUAR.relative_to(AKAR)}/")
    for f in hasil:
        print(f"  {f.name:42} {f.stat().st_size:>9,} byte")


if __name__ == "__main__":
    main()
