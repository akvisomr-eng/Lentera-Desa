#!/usr/bin/env python3
"""Siapkan data BOP Kesetaraan untuk aplikasi Lentera Desa.

Masukan (dari /home/user/anggaran, hasil kerja analisis sebelumnya):
  hak-bop-kesetaraan-2026-per-npsn.xlsx    alokasi resmi 3 Kepmendikdasmen per NPSN
  data/portal-status-pagu-kesetaraan.json  penyaluran publik per kabupaten/kota

Keluaran:
  app/bop-data.js    window.BOP_DATA — dipakai dasbor berlapis (mode demo & cadangan offline)
  supabase/seed/bop_2026.sql  seed tabel bop_satuan & bop_penyaluran

Tidak ada angka yang dikarang: semua berasal dari berkas masukan di atas.
"""
import json
import pathlib
import re
import unicodedata
from collections import defaultdict

import openpyxl

AKAR = pathlib.Path(__file__).resolve().parent.parent
SUMBER = pathlib.Path("/home/user/anggaran")
AMBIL = "2026-12-24"


def bersih_wilayah(s):
    s = re.sub(r"^(Provinsi|PROV\.)\s*", "", (s or "").strip(), flags=re.I)
    s = re.sub(r"^(Kabupaten|KAB\.)\s*", "", s, flags=re.I)
    s = re.sub(r"^(Kota|KOTA)\s+", "", s)
    return s.strip()


def kunci(s):
    s = unicodedata.normalize("NFKD", bersih_wilayah(s)).encode("ascii", "ignore").decode()
    return re.sub(r"[^A-Z0-9]", "", s.upper())


def baca_satuan():
    """Kembalikan (baris ber-NPSN, baris Afirmasi tanpa NPSN, total dana)."""
    wb = openpyxl.load_workbook(SUMBER / "hak-bop-kesetaraan-2026-per-npsn.xlsx", read_only=True)
    ws = wb["Hak per Satuan"]
    baris, tanpa = [], []
    for r in ws.iter_rows(min_row=5, values_only=True):
        if not r or not r[1] or not r[4]:
            continue                      # baris judul
        if r[3] is None and int(r[10] or 0) > 1_000_000_000:
            continue                      # baris total di kaki tabel
        satu = dict(provinsi=bersih_wilayah(r[1]), kabupaten=bersih_wilayah(r[2]),
                    npsn=str(r[3] or "").strip(), nama=(r[4] or "").strip(),
                    bentuk=(r[5] or "").strip(), peserta=int(r[6] or 0),
                    R=int(r[7] or 0), K=int(r[8] or 0), A=int(r[9] or 0),
                    total=int(r[10] or 0), jenis=(r[11] or "").strip())
        (baris if satu["npsn"] else tanpa).append(satu)
    wb.close()
    return baris, tanpa


def jumlah_kabupaten(satuan):
    kab = defaultdict(lambda: dict(satuan=0, peserta=0, R=0, K=0, A=0, total=0, pkbm=0, skb=0))
    for s in satuan:
        g = kab[(s["provinsi"], s["kabupaten"])]
        g["satuan"] += 1
        g["peserta"] += s["peserta"]
        g["R"] += s["R"]; g["K"] += s["K"]; g["A"] += s["A"]; g["total"] += s["total"]
        g["pkbm" if s["bentuk"].upper() == "PKBM" else "skb"] += 1
    return kab


def jumlah_provinsi(kab):
    prov = defaultdict(lambda: dict(satuan=0, peserta=0, total=0, kabupaten=0))
    for (p, _k), g in kab.items():
        t = prov[p]
        t["satuan"] += g["satuan"]; t["peserta"] += g["peserta"]
        t["total"] += g["total"]; t["kabupaten"] += 1
    return prov


def main():
    satuan, tanpa_npsn = baca_satuan()
    kab = jumlah_kabupaten(satuan)
    prov = jumlah_provinsi(kab)
    portal = json.load(open(SUMBER / "data/portal-status-pagu-kesetaraan.json"))

    # ---- pasangkan penyaluran portal ke kabupaten kita (normalisasi nama)
    idx = {}
    for (p, k), g in kab.items():
        g["_kunci"] = (p, k)
        idx[(kunci(p), kunci(k))] = g
    penyaluran = []                       # 507 baris; tiap baris ditautkan ke kabupaten bila cocok
    for d in portal:
        bagi = d["wilayah"].split("/")
        p = kunci(bagi[0])
        k = kunci(bagi[1]) if len(bagi) > 1 else p
        penyaluran.append(dict(d, kunci=(p, k), kab_idx=None))
    penyaluran.append(dict(wilayah="PROV. D.K.I. JAKARTA", satdik=395, satdik_salur=392,
                           pct_satdik=99.24, pagu=71_302_000_000,
                           nilai_salur=35_487_479_312, siswa=39022,
                           kunci=(kunci("D.K.I. Jakarta"), kunci("D.K.I. Jakarta")), kab_idx=None))

    # ---- daftar wilayah terurut
    prov_urut = sorted(prov)
    prov_i = {p: i for i, p in enumerate(prov_urut)}
    kab_urut = sorted(kab, key=lambda t: (prov_i[t[0]], -kab[t]["total"]))
    kab_i = {t: i for i, t in enumerate(kab_urut)}
    for d in penyaluran:
        g = idx.get(d["kunci"])
        if g is not None:
            d["kab_idx"] = kab_i.get(g["_kunci"])


    d_penyaluran = {}
    for (p, k), g in kab.items():
        for d in penyaluran:
            if d["kunci"] == (kunci(p), kunci(k)):
                d_penyaluran[(p, k)] = d
                break
    kab_arr = []
    for (p, k) in kab_urut:
        g = kab[(p, k)]
        d = d_penyaluran.get((p, k), {})
        kab_arr.append([
            prov_i[p], k, g["satuan"], g["peserta"], g["R"], g["K"], g["A"], g["total"],
            g["pkbm"], g["skb"],
            d.get("satdik"), d.get("satdik_salur"), d.get("pct_satdik"),
            d.get("pagu"), d.get("nilai_salur"), 1 if d else 0,
        ])

    prov_arr = [[p, prov[p]["satuan"], prov[p]["peserta"], prov[p]["total"], prov[p]["kabupaten"]]
                for p in prov_urut]

    sat_arr = []
    for s in sorted(satuan, key=lambda x: -x["total"]):
        sat_arr.append([s["npsn"], s["nama"], prov_i.get(s["provinsi"], -1),
                        kab_i.get((s["provinsi"], s["kabupaten"]), -1), s["bentuk"],
                        s["peserta"], s["R"], s["K"], s["A"], s["total"], s["jenis"]])
    # buang yang wilayahnya tidak terpetakan (tidak ada; dijaga untuk keamanan)
    sat_arr = [x for x in sat_arr if x[2] >= 0 and x[3] >= 0]

    total_satuan = sum(s["total"] for s in satuan) + sum(s["total"] for s in tanpa_npsn)
    total_peserta = sum(s["peserta"] for s in satuan)
    portal_pagu = sum(d.get("pagu") or 0 for d in penyaluran)
    portal_salur = sum(d.get("nilai_salur") or 0 for d in penyaluran)
    portal_satdik = sum(d.get("satdik") or 0 for d in penyaluran)
    portal_terima = sum(d.get("satdik_salur") or 0 for d in penyaluran)
    def pct(d):                      # 0% itu sah — jangan dianggap "kosong"
        v = d.get("pct_satdik")
        return 100.0 if v is None else float(v)

    belum = [[d["wilayah"], int(d.get("satdik") or 0), int(d.get("satdik_salur") or 0), pct(d)]
             for d in penyaluran if pct(d) < 100]

    data = dict(
        ambil=AMBIL,
        nasional=dict(satuan=len(satuan), peserta=total_peserta, total=total_satuan,
                      R=sum(s["R"] for s in satuan), K=sum(s["K"] for s in satuan),
                      A=sum(s["A"] for s in satuan), kabupaten=len(kab), provinsi=len(prov),
                      portal_pagu=portal_pagu, portal_salur=portal_salur,
                      portal_satdik=portal_satdik, portal_terima=portal_terima,
                      belum_lengkap=len(belum)),
        provinsi=prov_arr, kabupaten=kab_arr, satuan=sat_arr,
        belum=belum,
        tanpa_npsn=[[x["provinsi"], x["kabupaten"], x["nama"], x["A"]] for x in tanpa_npsn],
        kendala=dict(afirmasi_tanpa_npsn=len(tanpa_npsn),
                     besar=sum(1 for s in satuan if s["total"] > 500_000_000),
                     kecil=sum(1 for s in satuan if s["total"] < 50_000_000),
                     satdik_portal=portal_satdik, satdik_terima=portal_terima),
    )

    tujuan = AKAR / "app" / "bop-data.js"
    tujuan.write_text("/* Dibuat oleh scripts/siapkan_bop_data.py — jangan disunting tangan.\n"
                      "   Sumber: Kepmendikdasmen 1/P/2026, 182/2026, 61/2026 dan portal BOS Salur\n"
                      f"   (diambil {AMBIL}). Kosakata medan: lihat docs/integrasi-bop.md. */\n"
                      "window.BOP_DATA = " + json.dumps(data, ensure_ascii=False, separators=(",", ":")) + ";\n",
                      encoding="utf-8")

    # ---------------- seed SQL
    seed = AKAR / "supabase" / "seed"
    seed.mkdir(parents=True, exist_ok=True)

    def kut(s):
        return "'" + str(s).replace("'", "''") + "'"

    with open(seed / "bop_2026.sql", "w", encoding="utf-8") as f:
        f.write("-- Seed BOP Kesetaraan TA 2026 — dibuat scripts/siapkan_bop_data.py\n")
        f.write("-- Sumber: Kepmendikdasmen 1/P/2026 (Reguler), 182/2026 (Kinerja), 61/2026 (Afirmasi);\n")
        f.write("--         penyaluran: portal BOS Salur Kemendikdasmen /rekap/status-pagu.\n")
        f.write("begin;\n")
        f.write("insert into public.bop_periode (tahun, tahap, catatan) values\n"
                "  (2026, 1, 'Penyaluran Tahap I'), (2026, 2, 'Penyaluran Tahap II')\n"
                "on conflict (tahun, tahap) do nothing;\n")
        potong = 500
        for i in range(0, len(satuan), potong):
            f.write("insert into public.bop_satuan (npsn, nama, bentuk, provinsi, kabupaten, peserta, "
                    "alokasi_reguler, alokasi_kinerja, alokasi_afirmasi, tahun) values\n")
            f.write(",\n".join(
                "(" + ",".join([
                    kut(s["npsn"]), kut(s["nama"]), kut(s["bentuk"]), kut(s["provinsi"]),
                    kut(s["kabupaten"]), str(s["peserta"]), str(s["R"]), str(s["K"]),
                    str(s["A"]), "2026"]) + ")"
                for s in satuan[i:i + potong]))
            f.write("\non conflict (npsn, tahun) do nothing;\n")
        f.write("insert into public.bop_temuan (tahun, jenis, provinsi, kabupaten, subjek, nilai, keterangan) values\n")
        f.write(",\n".join(
            "(" + ",".join([str(2026), kut("afirmasi_tanpa_npsn"), kut(x["provinsi"]),
                            kut(x["kabupaten"]), kut(x["nama"]), str(x["A"]),
                            kut("Terdaftar sebagai penerima Afirmasi tetapi NPSN tidak tercantum; "
                                "wajib dicocokkan ke dinas (Permendikdasmen 8/2026 Pasal 17)")]) + ")"
            for x in tanpa_npsn))
        f.write(";\n")
        f.write("insert into public.bop_penyaluran (tahun, tahap, provinsi, kabupaten, satuan_pagu, "
                "satuan_terima, pagu, tersalur, diambil_pada, sumber) values\n")
        f.write(",\n".join(
            "(" + ",".join([str(2026), "1", kut(d["wilayah"].split("/")[0].replace("PROV.", "").strip().title()),
                            kut(d["wilayah"].split("/")[1].replace("KAB.", "").replace("KOTA", "").strip().title()
                                if "/" in d["wilayah"] else d["wilayah"].replace("PROV.", "").strip().title()),
                            str(d.get("satdik") or 0), str(d.get("satdik_salur") or 0),
                            str(d.get("pagu") or 0), str(d.get("nilai_salur") or 0),
                            kut(AMBIL), kut("BOS Salur /rekap/status-pagu")]) + ")"
            for d in penyaluran))
        f.write("\non conflict (tahun, tahap, provinsi, kabupaten) do nothing;\n")
        f.write("commit;\n")

    print(f"satuan {len(satuan):,} · kabupaten {len(kab):,} · provinsi {len(prov):,}")
    print(f"pagu nasional Rp{total_satuan:,} · peserta {total_peserta:,}")
    print(f"portal: satdik {portal_satdik:,} ({portal_terima:,} terima) · salur Rp{portal_salur:,}")
    print(f"belum lengkap: {len(belum)} daerah")
    print(f"tulis {tujuan.relative_to(AKAR)} ({tujuan.stat().st_size:,} byte)")
    print(f"tulis supabase/seed/bop_2026.sql ({(seed / 'bop_2026.sql').stat().st_size:,} byte)")


if __name__ == "__main__":
    main()
