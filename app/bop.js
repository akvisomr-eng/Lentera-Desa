/* Lentera Desa — Modul BOP Kesetaraan (v0.8)
   Dasbor berlapis: nasional (super admin) → provinsi → kabupaten/kota → kecamatan → desa → warga.

   Sumber angka:
     - penetapan   : Kepmendikdasmen 1/P/2026 (Reguler), 182/2026 (Kinerja), 61/2026 (Afirmasi)
     - penyaluran  : portal BOS Salur Kemendikdasmen /rekap/status-pagu (publik, agregat kabupaten)
   Data tertanam ada di app/bop-data.js (dibuat scripts/siapkan_bop_data.py). Bila pengguna login,
   dasbor memakai views Supabase (v_bop_*) yang sudah dibatasi RLS menurut bop_scope_members.

   BATAS YANG TIDAK BOLEH DILANGGAR MODUL INI:
     1. Realisasi per NPSN tidak pernah dikarang. Kolom "diterima per satuan" hanya terisi bila ada
        konfirmasi resmi (bop_verifikasi_desa) — selain itu ditulis "belum ada data".
     2. Rupiah basis portal dan basis Kepmen tidak pernah dijumlahkan; bila keduanya tampil, diberi
        penanda "basis berbeda" beserta kelipatannya.
*/

const BOPD = window.BOP_DATA;

const BOP = {
  peran: "kabupaten",
  prov: "Jawa Timur",
  kab: "Mojokerto",
  kec: "Puri",
  desa: "Desa Sumbermakmur",
  cari: "",
  hal: 0,
  ukuran: 25,
  saring: "semua",
  laporanTerbuka: "",
  verif: [],
  tindak: {},
  nyata: { aktif: false, kabupaten: null, satuan: null, deteksi: null, galat: "" },
};

// ------------------------------------------------------------------ peran & wilayah
const BOP_PERAN = [
  ["nasional", "Super admin / nasional", "Semua provinsi, 9.542 satuan"],
  ["provinsi", "Admin provinsi", "Satu provinsi"],
  ["kabupaten", "Admin kabupaten/kota", "Satu kabupaten/kota"],
  ["kecamatan", "Admin kecamatan", "Satu kecamatan"],
  ["desa", "Admin desa", "Satu desa"],
  ["warga", "Warga / peserta didik", "Hanya wilayahnya"],
];

const bopLabelPeran = () => (BOP_PERAN.find((p) => p[0] === BOP.peran) || BOP_PERAN[2])[1];
const bopKabIdx = () => BOPD.kabupaten.findIndex((k) => k[1] === BOP.kab && BOPD.provinsi[k[0]][0] === BOP.prov);
const bopProvIdx = () => BOPD.provinsi.findIndex((p) => p[0] === BOP.prov);
const bopKabRow = () => {
  const i = bopKabIdx();
  return i < 0 ? null : { idx: i, prov: BOPD.provinsi[BOPD.kabupaten[i][0]][0], kab: BOPD.kabupaten[i][1], d: BOPD.kabupaten[i] };
};
const bopSatuanKab = (kabIdx) => BOPD.satuan.filter((s) => s[3] === kabIdx);
const rpJt = (n) => (n >= 1e12 ? "Rp " + (n / 1e12).toFixed(2) + " T" : rpPendek(n));

// ------------------------------------------------------------------ sumber data (nyata vs tertanam)
async function bopMuatNyata() {
  if (typeof SESI === "undefined" || !SESI.aktif) return false;
  const kepala = { apikey: SESI.anon, authorization: "Bearer " + SESI.token };
  const ambil = async (jalur) => {
    const r = await fetch(SESI.url + "/rest/v1/" + jalur, { headers: kepala });
    if (!r.ok) throw new Error(jalur.split("?")[0] + " → " + r.status);
    return r.json();
  };
  try {
    const [kab, det] = await Promise.all([
      ambil("v_bop_kabupaten?select=*&order=alokasi.desc&limit=600"),
      ambil("v_bop_deteksi?select=jenis,bobot,provinsi,kabupaten,subjek,nilai,keterangan&limit=2000"),
    ]);
    BOP.nyata = { aktif: true, kabupaten: kab, satuan: null, deteksi: det, galat: "" };
    return true;
  } catch (e) {
    BOP.nyata = { aktif: false, kabupaten: null, satuan: null, deteksi: null, galat: e.message };
    return false;
  }
}

const bopSumber = () =>
  BOP.nyata.aktif
    ? `<span class="pil hijau">data nyata · Supabase (RLS)</span>`
    : `<span class="pil emas">data tertanam · ${BOPD.ambil}</span>`;

// ------------------------------------------------------------------ angka menurut peran
function bopRingkas() {
  const n = BOPD.nasional;
  const kb = bopKabRow();
  const pi = bopProvIdx();
  const prov = pi >= 0 ? BOPD.provinsi[pi] : null;
  const belumDiProvinsi = (nama) => BOPD.belum.filter(([w]) =>
    w.toUpperCase().replace("PROV. ", "").startsWith(String(nama).toUpperCase().slice(0, 10))).length;

  const kabPerProv = prov ? BOPD.kabupaten.filter((k) => k[0] === pi) : [];
  const belumProv = prov ? belumDiProvinsi(prov[0]) : 0;
  const kabBelum = BOPD.belum.length;

  if (BOP.peran === "nasional") {
    return {
      judul: "Nasional",
      sub: `${n.provinsi} provinsi · ${n.kabupaten} kabupaten/kota berisi satuan`,
      kpi: [
        ["Alokasi 2026 (3 Kepmen)", rpJt(n.total), `${n.satuan.toLocaleString("id-ID")} satuan`, "Rp1,96 T · penetapan Menteri"],
        ["Peserta didik", n.peserta.toLocaleString("id-ID") + " orang", "Rata-rata " + rpPendek(Math.round(n.total / Math.max(n.peserta, 1))) + "/peserta", "Dapodik 31 Agu 2025"],
        ["Satuan sudah menerima", BOPD.kendala.satdik_terima.toLocaleString("id-ID"), `dari ${BOPD.kendala.satdik_portal.toLocaleString("id-ID")} menurut portal`, `${persen(BOPD.kendala.satdik_terima, BOPD.kendala.satdik_portal)}% · Tahap I`],
        ["Daerah belum lengkap", kabBelum + " daerah", "Masih ada satuan belum menerima", "lihat lembar deteksi", "turun"],
      ],
    };
  }
  if (BOP.peran === "provinsi" && prov) {
    return {
      judul: prov[0],
      sub: `${prov[4]} kabupaten/kota · ${prov[1].toLocaleString("id-ID")} satuan`,
      kpi: [
        ["Alokasi provinsi", rpJt(prov[3]), `${prov[1].toLocaleString("id-ID")} satuan`, "Menurut tiga Kepmen"],
        ["Peserta didik", prov[2].toLocaleString("id-ID") + " orang", "Rata-rata " + rpPendek(Math.round(prov[3] / Math.max(prov[2], 1))) + "/peserta", ""],
        ["Daerah diawasi", String(kabPerProv.length), "Kabupaten/kota", "Cakupan admin provinsi"],
        ["Daerah belum lengkap", belumProv + " daerah", "Perlu konfirmasi dinas kab/kota", "deteksi", "turun"],
      ],
    };
  }
  if (BOP.peran === "kabupaten" && kb) {
    const d = kb.d;
    return {
      judul: "Kab. " + kb.kab,
      sub: `${d[2]} satuan penerima · ${d[8]} PKBM · ${d[9]} SKB`,
      kpi: [
        ["Alokasi kabupaten", rpJt(d[7]), `Reguler ${rpPendek(d[4])} · Kinerja ${rpPendek(d[5])} · Afirmasi ${rpPendek(d[6])}`, "Kepmen 1/P, 182, 61 tahun 2026"],
        ["Peserta didik", d[3].toLocaleString("id-ID") + " orang", `${d[2]} satuan`, ""],
        ["Satuan sudah menerima", d[11] === null ? "belum ada data" : `${d[11]} / ${d[10]}`, d[12] === null ? "portal belum memuat daerah ini" : `${d[12]}% menurut portal`, d[11] === null ? "" : (d[10] - d[11]) + " satuan belum", d[12] !== null && d[12] < 100 ? "turun" : ""],
        ["Dana cair (basis portal)", d[14] === null ? "belum ada data" : rpJt(d[14]), d[13] === null ? "" : `pagu portal ${rpJt(d[13])} · ${persen(d[14], d[13])}%`, d[13] ? "Tahap I (±50%)" : ""],
      ],
    };
  }
  if (BOP.peran === "kecamatan") {
    const kecSatuan = BOPD.satuan.filter((s) => s[3] === (kb ? kb.idx : -1));
    return {
      judul: "Kec. " + BOP.kec,
      sub: `Kab. ${BOP.kab} · ${BOP.prov} — data BOP per kecamatan belum tersedia publik`,
      kpi: [
        ["Satuan di kabupaten", String(kb ? kb.d[2] : 0), "Belum terpetakan ke kecamatan", "perlu isian dinas/desa"],
        ["Alokasi kabupaten", kb ? rpJt(kb.d[7]) : "—", "Konteks wilayah", ""],
        ["Satuan kecamatan terlacak", String(kecSatuan.length), "Kolom kecamatan masih kosong", "lihat catatan merah"],
        ["Konfirmasi desa", String(BOP.verif.filter((v) => v.kec === BOP.kec).length), "Dari admin desa", "bop_verifikasi_desa"],
      ],
    };
  }
  if (BOP.peran === "desa") {
    const punyaVerif = BOP.verif.filter((v) => v.desa === BOP.desa);
    return {
      judul: BOP.desa,
      sub: `Kec. ${BOP.kec} · Kab. ${BOP.kab} · ${BOP.prov}`,
      kpi: [
        ["Satuan melayani kecamatan", String(punyaVerif.length ? punyaVerif.length : 0), "Hasil konfirmasi desa", "bukan data pusat"],
        ["Warga terdaftar (konfirmasi)", String(punyaVerif.reduce((a, v) => a + (v.peserta || 0), 0)), "orang", "diisi admin desa"],
        ["Alokasi kabupaten", kb ? rpJt(kb.d[7]) : "—", "Konteks wilayah", ""],
        ["Status penyaluran kab.", kb && kb.d[12] !== null ? kb.d[12] + "%" : "belum ada data", "menurut portal BOS Salur", ""],
      ],
    };
  }
  return {
    judul: "Warga · " + BOP.desa,
    sub: `Kec. ${BOP.kec} · Kab. ${BOP.kab}`,
    kpi: [
      ["Satuan penerima di kabupaten", kb ? String(kb.d[2]) : "—", "Bisa dicek NPSN-nya", ""],
      ["Alokasi kabupaten", kb ? rpJt(kb.d[7]) : "—", "Dana BOP Kesetaraan 2026", ""],
      ["Satuan sudah menerima", kb && kb.d[11] !== null ? `${kb.d[11]} / ${kb.d[10]}` : "belum ada data", "menurut portal", ""],
      ["Konfirmasi warga", String(BOP.verif.filter((v) => v.desa === BOP.desa).length), "kali warga melapor", ""],
    ],
  };
}

// ------------------------------------------------------------------ potongan tampilan
const bopChipPeran = () => `
  <div class="baris-aksi" style="flex-wrap:wrap;gap:6px">
    ${BOP_PERAN.map(([id, label]) => `<button class="tombol ${BOP.peran === id ? "utama" : ""}" data-aksi="bop-peran" data-peran="${id}">${label}</button>`).join("")}
  </div>
  <div class="catatan" style="margin-top:8px">
    Mode demo: peran dipilih manual untuk memperlihatkan perbedaan cakupan. Di server, peran & wilayah
    diambil dari <span class="kode">bop_scope_members</span> (JWT) dan RLS memotong data otomatis —
    admin kabupaten tidak bisa membaca kabupaten lain.
  </div>`;

const bopTabelWilayah = (baris, judul) => `
  <section class="kartu">
    <h3>${judul}</h3>
    <div class="tabel-bungkus" style="border:0">
      <table>
        <thead><tr><th>Wilayah</th><th class="angka">Satuan</th><th class="angka">Peserta</th>
          <th class="angka">Alokasi</th><th style="width:26%">Satuan sudah terima</th></tr></thead>
        <tbody>${baris.join("")}</tbody>
      </table>
    </div>
  </section>`;

const bopBarisWilayah = (nama, satuan, peserta, alokasi, terima, pagu, belum) => {
  const pct = pagu ? persen(terima, pagu) : null;
  return `<tr>
    <td><b>${esc(nama)}</b>${belum ? `<div style="font-size:11px;color:var(--merah)">${belum} satuan belum menerima</div>` : ""}</td>
    <td class="angka">${satuan.toLocaleString("id-ID")}</td>
    <td class="angka">${peserta.toLocaleString("id-ID")}</td>
    <td class="angka">${rpPendek(alokasi)}</td>
    <td>${pct === null ? `<span style="font-size:11px;color:var(--ink-3)">belum ada data portal</span>`
      : `${bar(pct, pct < 100 ? "emas" : "")}<span style="font-size:11px;color:var(--ink-3)">${terima}/${pagu} · ${pct}%</span>`}</td>
  </tr>`;
};

// ------------------------------------------------------------------ 1. DASBOR BERLAPIS
V.bop = () => {
  const r = bopRingkas();
  const n = BOPD.nasional;
  let tabel = "";
  if (BOP.peran === "nasional") {
    const urut = BOPD.provinsi.slice().sort((a, b) => b[3] - a[3]).slice(0, 12);
    tabel = bopTabelWilayah(urut.map((p) => {
      const kabProv = BOPD.kabupaten.filter((k) => k[0] === BOPD.provinsi.indexOf(p));
      const pagu = kabProv.reduce((a, k) => a + (k[10] || 0), 0);
      const terima = kabProv.reduce((a, k) => a + (k[11] || 0), 0);
      return bopBarisWilayah(p[0], p[1], p[2], p[3], terima, pagu, belumDiProvinsi(p[0]));
    }), "12 provinsi dengan alokasi terbesar");
  } else if (BOP.peran === "provinsi") {
    const pi = bopProvIdx();
    const urut = BOPD.kabupaten.filter((k) => k[0] === pi).sort((a, b) => b[7] - a[7]).slice(0, 20);
    tabel = bopTabelWilayah(urut.map((k) => bopBarisWilayah(
      k[1], k[2], k[3], k[7], k[11] || 0, k[10] || 0, k[10] ? k[10] - (k[11] || 0) : 0
    )), `Kabupaten/kota di ${esc(BOP.prov)}`);
  } else if (BOP.peran === "kabupaten" || BOP.peran === "kecamatan" || BOP.peran === "desa" || BOP.peran === "warga") {
    const kb = bopKabRow();
    if (!kb) {
      tabel = `<section class="kartu"><h3>Daftar satuan</h3><div class="kosong">Kabupaten ${esc(BOP.kab)} tidak ditemukan pada data tertanam.</div></section>`;
    } else {
      const rows = bopSatuanKab(kb.idx).slice(0, 12).map((s) => `
        <tr>
          <td><b>${esc(s[1])}</b><div style="font-size:11px;color:var(--ink-3)">${esc(s[0])} · ${esc(s[4] || "—")} · ${s[5]} peserta</div></td>
          <td class="angka">${rpPendek(s[6])}</td>
          <td class="angka">${s[7] ? rpPendek(s[7]) : "—"}</td>
          <td class="angka">${s[8] ? rpPendek(s[8]) : "—"}</td>
          <td class="angka"><b>${rpPendek(s[9])}</b></td>
          <td>${bopStatusSatuan(s)}</td>
        </tr>`);
      tabel = `<section class="kartu">
        <h3>Satuan penerima di Kab. ${esc(BOP.kab)} ${BOP.peran === "kecamatan" ? `— belum bisa dipersempit ke Kec. ${esc(BOP.kec)}` : ""}</h3>
        <div class="tabel-bungkus" style="border:0">
          <table>
            <thead><tr><th>Satuan</th><th class="angka">Reguler</th><th class="angka">Kinerja</th>
              <th class="angka">Afirmasi</th><th class="angka">Total</th><th>Realisasi</th></tr></thead>
            <tbody>${rows.join("")}</tbody>
          </table>
        </div>
        <div class="catatan" style="margin-top:10px">
          Kolom <b>Realisasi</b> hanya terisi bila ada konfirmasi resmi (desa/satuan/dinas) lewat
          <span class="kode">bop_verifikasi_desa</span>. Portal publik tidak memuat realisasi per NPSN,
          jadi tidak ada angka yang dikarang di sini.
        </div>
      </section>`;
    }
  }

  return `
  <div class="kartu" style="margin-bottom:16px">
    <div style="display:flex;justify-content:space-between;gap:12px;flex-wrap:wrap;align-items:center">
      <div>
        <div style="font-size:11px;letter-spacing:.08em;text-transform:uppercase;color:var(--ink-3)">Dasbor berlapis · ${esc(bopLabelPeran())}</div>
        <h2 style="margin:2px 0 2px">${esc(r.judul)}</h2>
        <div class="ket">${esc(r.sub)}</div>
      </div>
      <div style="text-align:right">${bopSumber()}<div class="ket" style="margin-top:6px">Tahun anggaran 2026</div></div>
    </div>
    ${bopChipPeran()}
  </div>

  <div class="grid-kpi">
    ${r.kpi.map((k) => kpi(k[0], k[1], k[2], k[3], k[4] || "")).join("")}
  </div>

  <div class="grid-2">
    ${tabel}
    <section class="kartu">
      <h3>Perlu tindak lanjut</h3>
      <div style="display:grid;gap:10px">
        ${tindak("Daerah dengan satuan belum menerima", n.belum_lengkap + " daerah", "terburuk: Yalimo 0/1", "bop-uji")}
        ${tindak("Penerima Afirmasi tanpa NPSN", "39 satuan", "Rp45 jt/satuan · cek ke dinas", "bop-uji")}
        ${tindak("Alokasi di atas Rp500 juta", "740 satuan", "prioritas uji petik", "bop-uji")}
        ${tindak("Rekonsiliasi portal vs Kepmen", "beda 4,5–9×", "jangan dijumlahkan", "bop-uji")}
        ${tindak("Laporan pemerintah", "8 laporan", "siap cetak per wilayah", "bop-laporan")}
      </div>
    </section>
  </div>

  <section class="kartu" style="margin-top:16px">
    <h3>Batas data yang dinyatakan terbuka</h3>
    <div class="grid-2" style="gap:14px">
      <div>
        <b style="font-size:12.5px">Yang sudah bisa dipantau</b>
        <ul style="margin:6px 0 0 16px;font-size:12px;line-height:1.7;color:var(--ink-2)">
          <li>Alokasi resmi per NPSN (${n.satuan.toLocaleString("id-ID")} satuan) — tiga Kepmendikdasmen.</li>
          <li>Penyaluran agregat per kabupaten/kota (${BOPD.kendala.satdik_portal.toLocaleString("id-ID")} satuan menurut portal).</li>
          <li>Deteksi anomali: daerah belum lengkap, alokasi ekstrem, penerima tanpa NPSN, beda basis angka.</li>
        </ul>
      </div>
      <div>
        <b style="font-size:12.5px">Yang belum ada dan tidak dikarang</b>
        <ul style="margin:6px 0 0 16px;font-size:12px;line-height:1.7;color:var(--ink-2)">
          <li>Realisasi per satuan — hanya lewat login NPSN atau konfirmasi desa.</li>
          <li>Pemetaan satuan ke kecamatan/desa — belum ada di dokumen pusat.</li>
          <li>Serapan (dana yang sudah dibelanjakan) — itu dari buku besar satuan, bukan penyaluran.</li>
        </ul>
      </div>
    </div>
  </section>`;
};

// ------------------------------------------------------------------ 2. DAFTAR SATUAN
const bopStatusSatuan = (s) => {
  const v = BOP.verif.find((x) => x.npsn === s[0]);
  if (!v) return `<span class="pil abu">belum diverifikasi</span>`;
  if (v.status === "cocok") return `<span class="pil hijau">cocok · ${v.nominal ? rpPendek(v.nominal) : "—"}</span>`;
  if (v.status === "tidak_cocok") return `<span class="pil merah">tidak cocok</span>`;
  return `<span class="pil emas">menunggu</span>`;
};

V["bop-satuan"] = () => {
  const kb = bopKabRow();
  const lingkup = BOP.peran === "nasional" ? BOPD.satuan
    : BOP.peran === "provinsi" ? BOPD.satuan.filter((s) => s[2] === bopProvIdx())
    : kb ? bopSatuanKab(kb.idx) : [];
  const q = BOP.cari.trim().toUpperCase();
  let rows = lingkup;
  if (q) rows = rows.filter((s) => s[0].includes(q) || String(s[1]).toUpperCase().includes(q));
  if (BOP.saring === "besar") rows = rows.filter((s) => s[9] > 500000000);
  if (BOP.saring === "kecil") rows = rows.filter((s) => s[9] < 50000000);
  if (BOP.saring === "tanpa_peserta") rows = rows.filter((s) => s[5] === 0);
  if (BOP.saring === "belum_verif") rows = rows.filter((s) => !BOP.verif.find((v) => v.npsn === s[0]));

  const total = rows.reduce((a, s) => a + s[9], 0);
  const mulai = BOP.hal * BOP.ukuran;
  const potong = rows.slice(mulai, mulai + BOP.ukuran);
  const halaman = Math.max(1, Math.ceil(rows.length / BOP.ukuran));

  return `
  <section class="kartu">
    <div style="display:flex;gap:10px;flex-wrap:wrap;align-items:center;justify-content:space-between">
      <div>
        <h3 style="margin:0">Daftar satuan &amp; alokasi</h3>
        <div class="ket">${rows.length.toLocaleString("id-ID")} satuan · total ${rpJt(total)} · cakupan ${esc(bopLabelPeran())}</div>
      </div>
      <div class="baris-aksi">
        <input id="bopCari" class="sunting" style="min-width:230px" placeholder="Cari NPSN atau nama satuan…" value="${esc(BOP.cari)}" data-bop-cari="1">
        <select id="bopSaring" class="sunting">
          ${[["semua", "Semua satuan"], ["besar", "Alokasi > Rp500 jt"], ["kecil", "Alokasi < Rp50 jt"],
             ["tanpa_peserta", "Peserta 0"], ["belum_verif", "Belum diverifikasi"]]
            .map(([v, t]) => `<option value="${v}" ${BOP.saring === v ? "selected" : ""}>${t}</option>`).join("")}
        </select>
      </div>
    </div>
    <div class="tabel-bungkus" style="margin-top:12px">
      <table>
        <thead><tr><th>NPSN</th><th>Satuan pendidikan</th><th>Wilayah</th><th class="angka">Peserta</th>
          <th class="angka">Reguler</th><th class="angka">Kinerja</th><th class="angka">Afirmasi</th>
          <th class="angka">Total hak</th><th>Realisasi</th></tr></thead>
        <tbody>
          ${potong.map((s) => `<tr>
            <td class="kode">${esc(s[0])}</td>
            <td><b>${esc(s[1])}</b><div style="font-size:11px;color:var(--ink-3)">${esc(s[4] || "—")} · ${esc(s[10] || "")}</div></td>
            <td style="font-size:11.5px">${esc(BOPD.kabupaten[s[3]][1])}<div style="color:var(--ink-3)">${esc(BOPD.provinsi[s[2]][0])}</div></td>
            <td class="angka">${s[5]}</td>
            <td class="angka">${s[6] ? rpPendek(s[6]) : "—"}</td>
            <td class="angka">${s[7] ? rpPendek(s[7]) : "—"}</td>
            <td class="angka">${s[8] ? rpPendek(s[8]) : "—"}</td>
            <td class="angka"><b>${rpPendek(s[9])}</b></td>
            <td>${bopStatusSatuan(s)}</td>
          </tr>`).join("") || `<tr><td colspan="9"><div class="kosong">Tidak ada satuan yang cocok dengan saringan ini.</div></td></tr>`}
        </tbody>
      </table>
    </div>
    <div class="baris-aksi" style="margin-top:12px;justify-content:space-between">
      <div class="ket">Halaman ${BOP.hal + 1} dari ${halaman}</div>
      <div class="baris-aksi">
        <button class="tombol" data-aksi="bop-hal" data-hal="${Math.max(0, BOP.hal - 1)}">← Sebelumnya</button>
        <button class="tombol" data-aksi="bop-hal" data-hal="${Math.min(halaman - 1, BOP.hal + 1)}">Berikutnya →</button>
      </div>
    </div>
  </section>`;
};

// ------------------------------------------------------------------ 3. DETEKSI & UJI PETIK
function bopDeteksi() {
  if (BOP.nyata.aktif && BOP.nyata.deteksi) {
    return BOP.nyata.deteksi.map((d) => ({ jenis: d.jenis, bobot: d.bobot, prov: d.provinsi, kab: d.kabupaten, subjek: d.subjek, nilai: d.nilai, ket: d.keterangan }));
  }
  const hasil = [];
  BOPD.belum.forEach(([w, pagu, terima, pct]) => {
    const [prov, kab] = w.replace("PROV. ", "").split("/").map((x) => x.replace("KAB. ", "").replace("KOTA ", "").trim());
    hasil.push({ jenis: "daerah_belum_lengkap", bobot: pct === 0 ? "tinggi" : "sedang", prov, kab: kab || prov,
      subjek: null, nilai: pagu - terima, ket: `Portal: ${terima} dari ${pagu} satuan sudah menerima (${pct}%)` });
  });
  BOPD.tanpa_npsn.forEach(([prov, kab, nama, nilai]) => hasil.push({
    jenis: "afirmasi_tanpa_npsn", bobot: "tinggi", prov, kab, subjek: nama, nilai,
    ket: "Penerima Afirmasi tanpa NPSN — wajib dicocokkan ke dinas (Permendikdasmen 8/2026 Pasal 17)",
  }));
  BOPD.satuan.filter((s) => s[9] > 500000000).forEach((s) => hasil.push({
    jenis: "alokasi_di_atas_ambang", bobot: "sedang", prov: BOPD.provinsi[s[2]][0], kab: BOPD.kabupaten[s[3]][1],
    subjek: s[1], nilai: s[9], ket: "Alokasi di atas Rp500 juta — prioritas uji petik bukti kinerja",
  }));
  BOPD.satuan.filter((s) => s[9] < 50000000).forEach((s) => hasil.push({
    jenis: "alokasi_di_bawah_ambang", bobot: "rendah", prov: BOPD.provinsi[s[2]][0], kab: BOPD.kabupaten[s[3]][1],
    subjek: s[1], nilai: s[9], ket: "Alokasi di bawah Rp50 juta — cek kelayakan jumlah peserta",
  }));
  return hasil;
}

const BOP_JENIS = {
  daerah_belum_lengkap: ["Daerah belum lengkap", "tinggi", "Portal: masih ada satuan yang belum menerima dana"],
  afirmasi_tanpa_npsn: ["Afirmasi tanpa NPSN", "tinggi", "Nama penerima ada, NPSN tidak tercantum"],
  alokasi_di_atas_ambang: ["Alokasi > Rp500 juta", "sedang", "Nilai besar, wajib bukti kinerja"],
  alokasi_di_bawah_ambang: ["Alokasi < Rp50 juta", "rendah", "Cek kelayakan jumlah peserta"],
  rekonsiliasi_basis: ["Beda basis angka", "tinggi", "Portal vs Kepmen tidak sebanding"],
  satuan_tanpa_peserta: ["Alokasi tanpa peserta", "sedang", "Peserta 0 tetapi ada alokasi"],
};

V["bop-uji"] = () => {
  const semua = bopDeteksi();
  const dalamLingkup = semua.filter((d) =>
    BOP.peran === "nasional" ? true
      : BOP.peran === "provinsi" ? (d.prov || "").toUpperCase().includes(BOP.prov.toUpperCase())
      : (d.kab || "").toUpperCase().includes(BOP.kab.toUpperCase()));
  const perJenis = {};
  dalamLingkup.forEach((d) => { perJenis[d.jenis] = (perJenis[d.jenis] || 0) + 1; });
  const dipilih = BOP.saringUji && BOP.saringUji !== "semua" ? dalamLingkup.filter((d) => d.jenis === BOP.saringUji) : dalamLingkup;
  const tampil = dipilih.slice(0, 40);

  // uji petik deterministik: urutkan menurut hash NPSN, ambil n pertama (dapat diaudit ulang)
  const lingkupSatuan = BOP.peran === "nasional" ? BOPD.satuan
    : bopKabRow() ? bopSatuanKab(bopKabRow().idx) : [];
  const hash = (t) => { let h = 2166136261; for (let i = 0; i < t.length; i++) { h ^= t.charCodeAt(i); h = Math.imul(h, 16777619); } return h >>> 0; };
  const sampel = lingkupSatuan.slice().sort((a, b) => hash(a[0]) - hash(b[0])).slice(0, 12);

  return `
  <div class="kartu" style="margin-bottom:16px">
    <h2 style="margin:0 0 4px">Deteksi &amp; uji petik</h2>
    <div class="ket">Aturan deteksi dijalankan di basis data (<span class="kode">v_bop_deteksi</span>) agar hasilnya bisa diaudit ulang, bukan hasil hitung di layar.</div>
    <div class="baris-aksi" style="margin-top:12px;flex-wrap:wrap">
      <button class="tombol ${!BOP.saringUji || BOP.saringUji === "semua" ? "utama" : ""}" data-aksi="bop-saring-uji" data-jenis="semua">Semua (${dalamLingkup.length})</button>
      ${Object.entries(perJenis).map(([j, n]) => `<button class="tombol ${BOP.saringUji === j ? "utama" : ""}" data-aksi="bop-saring-uji" data-jenis="${j}">${(BOP_JENIS[j] || [j])[0]} (${n})</button>`).join("")}
    </div>
  </div>

  <section class="kartu">
    <h3>Temuan dalam cakupan ${esc(bopLabelPeran())}</h3>
    <div class="tabel-bungkus" style="border:0">
      <table>
        <thead><tr><th>Jenis</th><th>Wilayah</th><th>Subjek</th><th class="angka">Nilai/ satuan</th><th>Keterangan</th><th>Tindakan</th></tr></thead>
        <tbody>
          ${tampil.map((d, i) => `<tr>
            <td><span class="pil ${d.bobot === "tinggi" ? "merah" : d.bobot === "sedang" ? "emas" : "abu"}">${esc((BOP_JENIS[d.jenis] || [d.jenis])[0])}</span></td>
            <td style="font-size:11.5px">${esc(d.kab || "—")}<div style="color:var(--ink-3)">${esc(d.prov || "")}</div></td>
            <td style="font-size:11.5px">${esc(d.subjek || "—")}</td>
            <td class="angka">${d.jenis.startsWith("alokasi") ? rpPendek(d.nilai) : (d.nilai || 0).toLocaleString("id-ID")}</td>
            <td style="font-size:11.5px">${esc(d.ket || "")}</td>
            <td>${BOP.tindak[d.jenis + "|" + (d.subjek || d.kab)] ? `<span class="pil hijau">ditindaklanjuti</span>`
              : `<button class="tombol" data-aksi="bop-tindak" data-kunci="${esc(d.jenis + "|" + (d.subjek || d.kab))}">Tandai</button>`}</td>
          </tr>`).join("") || `<tr><td colspan="6"><div class="kosong">Tidak ada temuan pada cakupan ini.</div></td></tr>`}
        </tbody>
      </table>
    </div>
    ${dipilih.length > 40 ? `<div class="catatan">Ditampilkan 40 dari ${dipilih.length} temuan. Persempit dengan tombol jenis di atas.</div>` : ""}
  </section>

  <section class="kartu" style="margin-top:16px">
    <h3>Uji petik otomatis (12 satuan)</h3>
    <div class="ket">Sampel diambil dengan hash FNV-1a atas NPSN lalu diurutkan — metode sama akan menghasilkan sampel sama, sehingga auditor bisa mengulang dan membuktikan tidak ada pemilihan sepihak.</div>
    <div class="tabel-bungkus" style="border:0;margin-top:10px">
      <table>
        <thead><tr><th>#</th><th>NPSN</th><th>Satuan</th><th class="angka">Total hak</th><th>Yang diminta saat uji petik</th></tr></thead>
        <tbody>
          ${sampel.map((s, i) => `<tr>
            <td class="angka">${i + 1}</td>
            <td class="kode">${esc(s[0])}</td>
            <td>${esc(s[1])}</td>
            <td class="angka">${rpPendek(s[9])}</td>
            <td style="font-size:11.5px">Rekening koran tahap I–II · bukti belanja · daftar hadir peserta · laporan realisasi (Permendikdasmen 8/2026 Pasal 56)</td>
          </tr>`).join("") || `<tr><td colspan="5"><div class="kosong">Cakupan ini belum punya satuan.</div></td></tr>`}
        </tbody>
      </table>
    </div>
    <div class="baris-aksi" style="margin-top:12px">
      <button class="tombol" data-aksi="bop-cetak-uji">Cetak lembar uji petik</button>
      <button class="tombol" data-aksi="demo" data-pesan="Di server: sampel dikirim ke dinas/inspektorat lewat bop_laporan_catat() dan tercatat di audit log.">Kirim ke inspektorat</button>
    </div>
  </section>`;
};

// ------------------------------------------------------------------ 4. LAPORAN PEMERINTAH
const BOP_LAPORAN = [
  ["rekap-nasional", "Rekap Nasional BOP Kesetaraan 2026", "Tahunan", "Kemendikdasmen, Inspektorat Jenderal",
   "Alokasi tiga Kepmen, jumlah satuan/peserta per provinsi, penyaluran portal, daerah belum lengkap."],
  ["rekap-kabupaten", "Rekap Kabupaten/Kota: Alokasi vs Penyaluran", "Bulanan", "Dinas pendidikan kab/kota",
   "Satu baris per kabupaten: satuan, peserta, alokasi, satuan sudah terima, persen, penanda beda basis."],
  ["daftar-satuan", "Daftar Satuan Penerima per NPSN", "Tahunan", "Dinas pendidikan, satuan pendidikan",
   "Lampiran kerja: NPSN, nama, reguler/kinerja/afirmasi, total hak, kolom tanda tangan penerima."],
  ["belum-cair", "Daftar Daerah &amp; Satuan Belum Menerima", "Bulanan", "Dinas pendidikan, inspektorat",
   "Daerah dengan satuan belum menerima + temuan afirmasi tanpa NPSN."],
  ["rekonsiliasi", "Laporan Rekonsiliasi Portal vs Kepmen", "Per tahap", "Direktorat Pembinaan SMA/Ditjen",
   "Selisih basis angka per daerah beserta kelipatannya — bahan klarifikasi resmi."],
  ["uji-petik", "Lembar Uji Petik &amp; Berita Acara", "Per kegiatan", "Inspektorat, BPK/BPKP",
   "Sampel hash, daftar dokumen yang diminta, kolom temuan, tanda tangan pemeriksa &amp; satuan."],
  ["serapan-desa", "Rekap Konfirmasi Desa (Serapan per Wilayah)", "Bulanan", "Pemdes, kecamatan",
   "Hasil bop_verifikasi_desa: satuan yang melayani warga desa, peserta, nominal diterima, status cocok."],
  ["tindak-lanjut", "Laporan Tindak Lanjut Temuan", "Triwulan", "Inspektorat, Kemendikdasmen",
   "Temuan yang sudah/ belum ditindaklanjuti beserta penanggung jawab dan tanggal."],
];

V["bop-laporan"] = () => `
  <div class="kartu" style="margin-bottom:16px">
    <h2 style="margin:0 0 4px">Laporan untuk pemerintah</h2>
    <div class="ket">Setiap laporan yang dicetak dicatat di <span class="kode">bop_laporan</span> (jenis, periode, wilayah, pembuat, hash berkas) — sehingga tidak ada laporan "liar" yang tidak bisa ditelusuri.</div>
    <div class="catatan" style="margin-top:10px">
      Cakupan otomatis mengikuti peran: admin kabupaten hanya bisa mencetak laporan kabupatennya, admin desa
      hanya desanya. Berkas contoh hasil generator: <span class="kode">artifacts/laporan-bop/</span>.
    </div>
  </div>

  <div class="grid-2">
    ${BOP_LAPORAN.map(([id, judul, periode, penerima, isi]) => `
      <section class="kartu">
        <div style="display:flex;justify-content:space-between;gap:8px">
          <h3 style="margin:0">${judul}</h3>
          <span class="pil biru">${periode}</span>
        </div>
        <div class="ket" style="margin:6px 0 8px">Penerima: ${penerima}</div>
        <div style="font-size:12px;line-height:1.6;color:var(--ink-2)">${isi}</div>
        <div class="baris-aksi" style="margin-top:12px">
          <button class="tombol" data-aksi="bop-pratinjau" data-id="${id}">Pratinjau</button>
          <button class="tombol utama" data-aksi="bop-cetak" data-id="${id}">Cetak / unduh</button>
        </div>
      </section>`).join("")}
  </div>

  ${BOP.laporanTerbuka ? bopPratinjau(BOP.laporanTerbuka) : ""}`;

function bopPratinjau(id) {
  const kb = bopKabRow();
  const isi = [];
  if (id === "rekap-kabupaten" || id === "belum-cair") {
    const baris = BOPD.kabupaten
      .filter((k) => BOP.peran === "nasional" || (kb && k[1] === kb.kab))
      .filter((k) => (id === "belum-cair" ? k[10] !== null && k[11] < k[10] : true))
      .sort((a, b) => (a[12] === null ? 100 : a[12]) - (b[12] === null ? 100 : b[12]))
      .slice(0, 25);
    isi.push(`<table><thead><tr><th>Kabupaten/Kota</th><th class="angka">Satuan</th><th class="angka">Alokasi</th>
      <th class="angka">Sudah terima</th><th class="angka">%</th></tr></thead><tbody>
      ${baris.map((k) => `<tr><td>${esc(k[1])}</td><td class="angka">${k[2]}</td><td class="angka">${rpPendek(k[7])}</td>
        <td class="angka">${k[11] === null ? "—" : k[11]}</td><td class="angka">${k[12] === null ? "—" : k[12] + "%"}</td></tr>`).join("")}
      </tbody></table>`);
  } else if (id === "daftar-satuan" || id === "uji-petik") {
    const lingkup = BOP.peran === "nasional" ? BOPD.satuan : kb ? bopSatuanKab(kb.idx) : [];
    isi.push(`<table><thead><tr><th>NPSN</th><th>Satuan</th><th class="angka">Reguler</th><th class="angka">Kinerja</th>
      <th class="angka">Afirmasi</th><th class="angka">Total</th></tr></thead><tbody>
      ${lingkup.slice(0, 25).map((s) => `<tr><td class="kode">${esc(s[0])}</td><td>${esc(s[1])}</td>
        <td class="angka">${rpPendek(s[6] || 0)}</td><td class="angka">${rpPendek(s[7] || 0)}</td>
        <td class="angka">${rpPendek(s[8] || 0)}</td><td class="angka">${rpPendek(s[9])}</td></tr>`).join("")}
      </tbody></table>`);
  } else if (id === "rekonsiliasi") {
    const contoh = BOPD.kabupaten.filter((k) => k[10] && k[2]).slice(0, 18);
    isi.push(`<table><thead><tr><th>Kabupaten/Kota</th><th class="angka">Satuan Kepmen</th><th class="angka">Satuan portal</th>
      <th class="angka">Kelipatan</th></tr></thead><tbody>
      ${contoh.map((k) => `<tr><td>${esc(k[1])}</td><td class="angka">${k[2]}</td><td class="angka">${k[10]}</td>
        <td class="angka">${(k[10] / k[2]).toFixed(1)}×</td></tr>`).join("")}
      </tbody></table>
      <div class="catatan" style="margin-top:8px">Angka portal tidak boleh dipakai sebagai alokasi. Laporan ini bahan klarifikasi, bukan dasar perhitungan sisa dana.</div>`);
  } else if (id === "serapan-desa") {
    isi.push(BOP.verif.length
      ? `<table><thead><tr><th>Desa</th><th>NPSN</th><th class="angka">Peserta</th><th class="angka">Nominal</th><th>Status</th></tr></thead><tbody>
        ${BOP.verif.map((v) => `<tr><td>${esc(v.desa)}</td><td class="kode">${esc(v.npsn)}</td><td class="angka">${v.peserta || 0}</td>
          <td class="angka">${v.nominal ? rpPendek(v.nominal) : "—"}</td><td>${esc(v.status)}</td></tr>`).join("")}</tbody></table>`
      : `<div class="kosong">Belum ada konfirmasi desa. Isi lewat menu Warga → Konfirmasi, atau RPC bop_verifikasi_desa_catat().</div>`);
  } else if (id === "tindak-lanjut") {
    const kunci = Object.keys(BOP.tindak);
    isi.push(kunci.length
      ? `<table><thead><tr><th>Temuan</th><th>Status</th></tr></thead><tbody>
         ${kunci.map((k) => `<tr><td>${esc(k)}</td><td><span class="pil hijau">ditindaklanjuti ${esc(BOP.tindak[k])}</span></td></tr>`).join("")}</tbody></table>`
      : `<div class="kosong">Belum ada temuan yang ditandai ditindaklanjuti.</div>`);
  } else {
    const n = BOPD.nasional;
    isi.push(`<table><thead><tr><th>Uraian</th><th class="angka">Nilai</th></tr></thead><tbody>
      <tr><td>Jumlah satuan penerima</td><td class="angka">${n.satuan.toLocaleString("id-ID")}</td></tr>
      <tr><td>Peserta didik</td><td class="angka">${n.peserta.toLocaleString("id-ID")}</td></tr>
      <tr><td>Alokasi Reguler</td><td class="angka">${rp(n.R)}</td></tr>
      <tr><td>Alokasi Kinerja</td><td class="angka">${rp(n.K)}</td></tr>
      <tr><td>Alokasi Afirmasi</td><td class="angka">${rp(n.A)}</td></tr>
      <tr><td><b>Total alokasi</b></td><td class="angka"><b>${rp(n.total)}</b></td></tr>
      <tr><td>Satuan sudah menerima (portal)</td><td class="angka">${BOPD.kendala.satdik_terima.toLocaleString("id-ID")} / ${BOPD.kendala.satdik_portal.toLocaleString("id-ID")}</td></tr>
      <tr><td>Dana cair basis portal</td><td class="angka">${rp(n.portal_salur)}</td></tr>
      <tr><td>Daerah belum lengkap</td><td class="angka">${n.belum_lengkap}</td></tr>
      </tbody></table>`);
  }
  return `<section class="kartu" style="margin-top:16px">
    <div style="display:flex;justify-content:space-between;align-items:center">
      <h3 style="margin:0">Pratinjau · ${esc(id)}</h3>
      <button class="tombol" data-aksi="bop-pratinjau" data-id="">Tutup</button>
    </div>
    <div class="ket" style="margin:6px 0 10px">Cakupan: ${esc(bopLabelPeran())} · sumber ${BOP.nyata.aktif ? "Supabase" : "tertanam"} · disiapkan untuk dicetak A4/F4.</div>
    <div class="tabel-bungkus" style="border:0">${isi.join("")}</div>
  </section>`;
}

// ------------------------------------------------------------------ 5. WARGA
V["bop-warga"] = () => {
  const kb = bopKabRow();
  const cari = BOP.cari.trim().toUpperCase();
  const hasil = cari && kb ? bopSatuanKab(kb.idx).filter((s) => s[0].includes(cari) || String(s[1]).toUpperCase().includes(cari)).slice(0, 8) : [];
  return `
  <div class="grid-2">
    <section class="kartu">
      <h2 style="margin:0 0 4px">Hak BOP Kesetaraan saya</h2>
      <div class="ket">Tampilan warga: hanya wilayah sendiri, tanpa NIK, tanpa data pribadi lain.</div>
      <div style="margin-top:14px;display:grid;gap:10px">
        <label style="font-size:12px;font-weight:600">Cari satuan tempat saya belajar (NPSN atau nama)</label>
        <input id="bopCari" class="sunting" placeholder="mis. P2962 atau PKBM Melati" value="${esc(BOP.cari)}" data-bop-cari="1">
        ${hasil.length ? `<div class="tabel-bungkus"><table><thead><tr><th>NPSN</th><th>Satuan</th><th class="angka">Total hak 2026</th><th>Status</th></tr></thead>
          <tbody>${hasil.map((s) => `<tr><td class="kode">${esc(s[0])}</td><td>${esc(s[1])}<div style="font-size:11px;color:var(--ink-3)">${s[5]} peserta</div></td>
            <td class="angka">${rpPendek(s[9])}</td><td>${bopStatusSatuan(s)}</td></tr>`).join("")}</tbody></table></div>`
          : `<div class="kosong" style="padding:14px">${cari ? "Tidak ada satuan yang cocok di kabupaten ini." : "Ketik NPSN/nama satuan untuk melihat hak dan status penerimaannya."}</div>`}
      </div>
      <div class="catatan" style="margin-top:12px">
        Status "belum diverifikasi" berarti pusat belum menerbitkan realisasi per satuan. Tanyakan ke satuan
        pendidikan Anda dengan menyebut NPSN; satuan bisa mengunduh bukti penyaluran dari portal BOSP memakai
        akun NPSN-nya.
      </div>
    </section>

    <div style="display:grid;gap:16px">
      <section class="kartu">
        <h3>Konfirmasi penerimaan</h3>
        <div class="ket">Warga/desa mencatat bukti: dana sudah masuk atau belum. Catatan ini masuk ke <span class="kode">bop_verifikasi_desa</span> dan dipakai desa untuk laporan serapan.</div>
        <div class="baris-aksi" style="margin-top:12px">
          <button class="tombol utama" data-aksi="bop-konfirmasi">Saya sudah menerima</button>
          <button class="tombol" data-aksi="bop-konfirmasi" data-status="tidak_cocok">Belum menerima</button>
        </div>
        <div class="ket" style="margin-top:10px">Tercatat: ${BOP.verif.length} konfirmasi${BOP.verif.length ? ` · terakhir ${esc(BOP.verif[BOP.verif.length - 1].npsn)}` : ""}.</div>
      </section>

      <section class="kartu">
        <h3>Transparansi wilayah</h3>
        <div class="ket">Bukan data pribadi — agregat kabupaten menurut portal resmi.</div>
        <div style="margin-top:10px;font-size:12.5px;line-height:1.9">
          <div>Satuan penerima: <b>${kb ? kb.d[2] : "—"}</b></div>
          <div>Alokasi kabupaten: <b>${kb ? rpJt(kb.d[7]) : "—"}</b></div>
          <div>Satuan sudah menerima: <b>${kb && kb.d[11] !== null ? `${kb.d[11]} / ${kb.d[10]}` : "belum ada data"}</b></div>
          <div>Daerah belum lengkap se-Indonesia: <b>${BOPD.nasional.belum_lengkap}</b></div>
        </div>
      </section>

      <section class="kartu">
        <h3>Kalau ada masalah</h3>
        <div style="display:grid;gap:8px;margin-top:8px">
          ${tindak("Laporkan ke desa", "buka", "pengaduan warga diteruskan ke dinas", "pengaduan")}
          ${tindak("Minta rekap resmi", "PPID", "UU 14/2008 · maks 10 hari kerja", "bop-laporan")}
        </div>
      </section>
    </div>
  </div>`;
};

// ------------------------------------------------------------------ aksi interaktif
document.addEventListener("click", (e) => {
  const el = e.target.closest("[data-aksi]");
  if (!el) return;
  const a = el.dataset.aksi;
  if (!a.startsWith("bop-")) return;

  if (a === "bop-peran") {
    BOP.peran = el.dataset.peran; BOP.hal = 0; BOP.saringUji = "semua";
    state.rute = "bop"; render();
    if (BOP.peran === "nasional") toast("Cakupan nasional: seluruh 38 provinsi.");
  } else if (a === "bop-hal") {
    BOP.hal = Number(el.dataset.hal || 0); render();
  } else if (a === "bop-saring-uji") {
    BOP.saringUji = el.dataset.jenis; render();
  } else if (a === "bop-tindak") {
    const k = el.dataset.kunci;
    BOP.tindak[k] = new Date().toISOString().slice(0, 10);
    try { localStorage.setItem("ld_bop_tindak", JSON.stringify(BOP.tindak)); } catch (_) {}
    render();
    toast(SESI.aktif ? "Dikirim ke server (bop_temuan_tindak)." : "Mode demo: temuan ditandai di peramban ini saja.");
  } else if (a === "bop-pratinjau") {
    BOP.laporanTerbuka = el.dataset.id || ""; render();
  } else if (a === "bop-cetak" || a === "bop-cetak-uji") {
    const id = el.dataset.id || "uji-petik";
    if (SESI.aktif) {
      aksiNyata("bop.laporan", { p_jenis: id, p_periode: "2026", p_level: BOP.peran, p_wilayah: BOP.peran === "nasional" ? "Nasional" : BOP.kab });
    }
    try { window.print(); } catch (_) {}
    toast(`Laporan "${id}" disiapkan untuk dicetak. Di server, pencetakan dicatat di bop_laporan.`);
  } else if (a === "bop-konfirmasi") {
    const kb = bopKabRow();
    const cari = (BOP.cari || "").trim().toUpperCase();
    const s = kb ? bopSatuanKab(kb.idx).find((x) => x[0] === cari) || bopSatuanKab(kb.idx).find((x) => String(x[1]).toUpperCase().includes(cari)) : null;
    if (!s) { toast("Cari dan pilih satuan lebih dulu (isi NPSN atau nama)."); return; }
    const status = el.dataset.status || "cocok";
    BOP.verif.push({ npsn: s[0], desa: BOP.desa, kec: BOP.kec, kab: BOP.kab, peserta: s[5], nominal: null, status, tanggal: new Date().toISOString().slice(0, 10) });
    try { localStorage.setItem("ld_bop_verif", JSON.stringify(BOP.verif)); } catch (_) {}
    render();
    toast(SESI.aktif
      ? "Terkirim ke bop_verifikasi_desa_catat() — menunggu pemeriksaan desa."
      : `Mode demo: konfirmasi ${s[0]} dicatat di peramban. Di server, RPC memeriksa NPSN benar-benar penerima 2026.`);
  }
});

// pencarian: satu pendengar untuk semua kotak BOP
document.addEventListener("input", (e) => {
  const t = e.target;
  if (!t || !t.dataset || !t.dataset.bopCari) return;
  BOP.cari = t.value; BOP.hal = 0;
  const isi = document.getElementById("isi");
  if (state.rute === "bop-satuan" || state.rute === "bop-warga") {
    const posisi = t.selectionStart;
    render();
    const baru = document.getElementById("bopCari");
    if (baru) { baru.focus(); try { baru.setSelectionRange(posisi, posisi); } catch (_) {} }
  }
});

document.addEventListener("change", (e) => {
  if (e.target && e.target.id === "bopSaring") { BOP.saring = e.target.value; BOP.hal = 0; render(); }
});

// keadaan awal dari penyimpanan lokal (tahan refresh)
try {
  BOP.tindak = JSON.parse(localStorage.getItem("ld_bop_tindak") || "{}") || {};
  BOP.verif = JSON.parse(localStorage.getItem("ld_bop_verif") || "[]") || [];
} catch (_) {}

// ------------------------------------------------------------------ pendaftaran menu
NAV.splice(NAV.length - 1, 0, {
  grup: "Dana BOP",
  item: [
    { rute: "bop", label: "Dasbor berlapis", ikon: "◉", lencana: String(BOPD.nasional.belum_lengkap), emas: true },
    { rute: "bop-satuan", label: "Satuan & alokasi", ikon: "▤" },
    { rute: "bop-uji", label: "Deteksi & uji petik", ikon: "⚑" },
    { rute: "bop-laporan", label: "Laporan pemerintah", ikon: "▦" },
    { rute: "bop-warga", label: "Tampilan warga", ikon: "☺" },
  ],
});
Object.assign(JUDUL, {
  bop: ["Dasbor BOP Kesetaraan", "Berlapis: nasional → provinsi → kabupaten → kecamatan → desa → warga"],
  "bop-satuan": ["Satuan & alokasi", "Alokasi resmi per NPSN dari tiga Kepmendikdasmen 2026"],
  "bop-uji": ["Deteksi & uji petik", "Aturan deteksi di basis data + sampel audit yang bisa diulang"],
  "bop-laporan": ["Laporan pemerintah", "Delapan laporan siap cetak, tercatat di bop_laporan"],
  "bop-warga": ["Tampilan warga", "Hak BOP, konfirmasi penerimaan, dan transparansi wilayah"],
});

// app.js sudah memanggil render() sebelum berkas ini dimuat; gambar ulang agar
// grup menu "Dana BOP" langsung terlihat tanpa perlu memuat ulang halaman.
try { render(); } catch (_) {}
