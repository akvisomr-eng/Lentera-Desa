/* Lentera Desa — dasbor manajemen PKBM & desa
   Mode demo: seluruh data di bawah adalah contoh di dalam berkas ini.
   Mode nyata: isi URL + anon key di menu Koneksi, lalu login.             */

const DESA = {
  nama: "Desa Sumbermakmur",
  wilayah: "Kec. Puri · Kab. Mojokerto · Jawa Timur",
  tahun: 2026,
  pengguna: { nama: "Sulastri", peran: "Bendahara Desa", inisial: "SU" },
};

// ---------------------------------------------------------------- data demo
const D = {
  kpi: {
    pagu: 1240000000, realisasi: 793600000, peserta: 148, kelas: 6, tutor: 9,
    kehadiran: 87.4, sertifikat: 63, pengaduanBaru: 5, risiko: 12,
  },
  anggaran: [
    { kode: "1.1.01", uraian: "Honor tutor & pengajar", pagu: 120000000, realisasi: 86400000 },
    { kode: "1.1.02", uraian: "Alat tulis & bahan ajar", pagu: 60000000, realisasi: 31200000 },
    { kode: "1.2.01", uraian: "Kegiatan PKBM & pelatihan", pagu: 240000000, realisasi: 168000000 },
    { kode: "2.1.01", uraian: "Pembangunan sarana belajar", pagu: 380000000, realisasi: 286000000 },
    { kode: "2.2.01", uraian: "Pemeliharaan gedung & aset", pagu: 140000000, realisasi: 72000000 },
    { kode: "5.1.01", uraian: "Bantuan sosial warga belajar", pagu: 300000000, realisasi: 150000000 },
  ],
  transaksi: [
    { nomor: "TU-2026-0142", tanggal: "2026-12-24", uraian: "Honor tutor Paket B — Desember", kode: "1.1.01", nilai: 1200000, status: "menunggu", pemohon: "Sulastri", penyetuju: "Hariyanto" },
    { nomor: "TU-2026-0141", tanggal: "2026-12-22", uraian: "Pengadaan modul cetak Paket C", kode: "1.1.02", nilai: 4850000, status: "disetujui", pemohon: "Sulastri", penyetuju: "Hariyanto" },
    { nomor: "TU-2026-0140", tanggal: "2026-12-19", uraian: "Perbaikan atap ruang belajar", kode: "2.2.01", nilai: 12750000, status: "diposting", pemohon: "Sulastri", penyetuju: "Hariyanto" },
    { nomor: "TU-2026-0139", tanggal: "2026-12-15", uraian: "Konsumsi pelatihan tutor", kode: "1.2.01", nilai: 2350000, status: "ditolak", pemohon: "Sulastri", penyetuju: "Hariyanto", catatan: "Nota tidak sesuai jumlah peserta" },
    { nomor: "TU-2026-0138", tanggal: "2026-12-11", uraian: "Bantuan transport warga belajar", kode: "5.1.01", nilai: 9000000, status: "diposting", pemohon: "Sulastri", penyetuju: "Hariyanto" },
  ],
  jurnal: [
    { seq: 141, rekening: "2.2.01", debit: 12750000, kredit: 0, hash: "9f2c…41ab" },
    { seq: 142, rekening: "1.1.02", debit: 0, kredit: 12750000, hash: "1c07…b8e2" },
  ],
  kelas: [
    { id: "k1", nama: "Paket B — Kejar Kesetaraan", program: "Kesetaraan", tutor: "Bu Retno", peserta: 34, kapasitas: 40, kehadiran: 91, progress: 68, modul: 6, materi: 24, kuis: 5 },
    { id: "k2", nama: "Paket C — Kejar Kesetaraan", program: "Kesetaraan", tutor: "Pak Anwar", peserta: 28, kapasitas: 35, kehadiran: 84, progress: 54, modul: 8, materi: 31, kuis: 7 },
    { id: "k3", nama: "Keterampilan — Menjahit", program: "Keterampilan", tutor: "Bu Yati", peserta: 21, kapasitas: 25, kehadiran: 88, progress: 72, modul: 4, materi: 15, kuis: 3 },
    { id: "k4", nama: "Literasi Digital Dasar", program: "Literasi", tutor: "Mas Dimas", peserta: 42, kapasitas: 50, kehadiran: 79, progress: 41, modul: 5, materi: 18, kuis: 4 },
    { id: "k5", nama: "Paket A — Kejar Kesetaraan", program: "Kesetaraan", tutor: "Bu Sri", peserta: 17, kapasitas: 25, kehadiran: 93, progress: 80, modul: 5, materi: 20, kuis: 4 },
    { id: "k6", nama: "Keterampilan — Tata Boga", program: "Keterampilan", tutor: "Bu Ningsih", peserta: 6, kapasitas: 20, kehadiran: 71, progress: 22, modul: 3, materi: 9, kuis: 2 },
  ],
  kurikulum: [
    {
      judul: "Modul 1 · Literasi Fungsional", materi: [
        { judul: "Membaca teks pendek sehari-hari", jenis: "teks", durasi: 20, selesai: true },
        { judul: "Menulis kalimat sederhana", jenis: "teks", durasi: 25, selesai: true },
        { judul: "Video: membaca papan pengumuman", jenis: "video", durasi: 8, selesai: true },
        { judul: "Latihan: melengkapi formulir", jenis: "ujian", durasi: 15, selesai: false },
      ],
    },
    {
      judul: "Modul 2 · Numerasi Praktis", materi: [
        { judul: "Operasi hitung dasar", jenis: "teks", durasi: 30, selesai: true },
        { judul: "Menghitung belanja harian", jenis: "teks", durasi: 25, selesai: false },
        { judul: "Kuis numerasi (10 soal)", jenis: "ujian", durasi: 20, selesai: false },
      ],
    },
    {
      judul: "Modul 3 · Keterampilan Hidup", materi: [
        { judul: "Mengelola keuangan rumah tangga", jenis: "teks", durasi: 35, selesai: false },
        { judul: "Menggunakan ponsel untuk layanan publik", jenis: "video", durasi: 12, selesai: false },
      ],
    },
  ],
  kuis: [
    { id: "q1", judul: "Kuis Modul 1 — Literasi", jenis: "latihan", soal: 10, rata: 78.5, lulus: 82, dikerjakan: 31 },
    { id: "q2", judul: "Ujian Tengah Paket B", jenis: "ujian", soal: 25, rata: 71.2, lulus: 68, dikerjakan: 29 },
    { id: "q3", judul: "Kuis Numerasi", jenis: "latihan", soal: 10, rata: 64.8, lulus: 55, dikerjakan: 26 },
    { id: "q4", judul: "Ujian Akhir Paket B", jenis: "ujian", soal: 40, rata: 0, lulus: 0, dikerjakan: 0, aktif: false },
  ],
  soal: [
    { nomor: 1, jenis: "pilihan_ganda", teks: "Ibu kota Provinsi Jawa Timur adalah…", opsi: ["Surabaya", "Malang", "Kediri", "Madiun"], benar: 0 },
    { nomor: 2, jenis: "benar_salah", teks: "Satu tahun terdiri dari dua belas bulan.", opsi: ["Benar", "Salah"], benar: 0 },
    { nomor: 3, jenis: "jawaban_singkat", teks: "Tuliskan hasil dari 25 + 17.", opsi: [], benar: -1, kunci: "42" },
  ],
  peserta: [
    { nama: "Siti Rohmah", dusun: "Krajan", kelas: "Paket B", progress: 92, risiko: 0.12, status: "aktif", kehadiran: 96 },
    { nama: "Ahmad Fauzi", dusun: "Krajan", kelas: "Paket B", progress: 74, risiko: 0.31, status: "aktif", kehadiran: 88 },
    { nama: "Nur Aini", dusun: "Sumberrejo", kelas: "Paket C", progress: 48, risiko: 0.58, status: "aktif", kehadiran: 67 },
    { nama: "Bagas Pratama", dusun: "Ngampel", kelas: "Paket B", progress: 31, risiko: 0.72, status: "aktif", kehadiran: 52 },
    { nama: "Wulan Sari", dusun: "Krajan", kelas: "Menjahit", progress: 88, risiko: 0.14, status: "aktif", kehadiran: 94 },
    { nama: "Rizky Maulana", dusun: "Sumberrejo", kelas: "Literasi Digital", progress: 22, risiko: 0.81, status: "aktif", kehadiran: 41 },
    { nama: "Dewi Anggraini", dusun: "Ngampel", kelas: "Paket A", progress: 97, risiko: 0.08, status: "lulus", kehadiran: 98 },
    { nama: "Joko Susilo", dusun: "Krajan", kelas: "Paket C", progress: 55, risiko: 0.44, status: "cuti", kehadiran: 61 },
  ],
  kehadiran: [86, 91, 88, 79, 94, 87],
  kehadiranBulan: ["Jul", "Agu", "Sep", "Okt", "Nov", "Des"],
  sertifikat: [
    { nomor: "LD/2026/0063", nama: "Dewi Anggraini", judul: "Sertifikat Paket A", terbit: "2026-12-18", status: "aktif" },
    { nomor: "LD/2026/0062", nama: "Siti Rohmah", judul: "Sertifikat Menjahit Dasar", terbit: "2026-12-16", status: "aktif" },
    { nomor: "LD/2026/0061", nama: "Joko Susilo", judul: "Sertifikat Literasi Digital", terbit: "2026-11-30", status: "dicabut", catatan: "Data nilai keliru" },
  ],
  aset: [
    { kode: "AST-001", nama: "Gedung PKBM (tanah + bangunan)", kategori: "bangunan", tahun: 2019, nilai: 420000000, kondisi: "baik", status: "aktif" },
    { kode: "AST-002", nama: "Laptop pelatihan (10 unit)", kategori: "peralatan", tahun: 2024, nilai: 75000000, kondisi: "baik", status: "aktif" },
    { kode: "AST-003", nama: "Meja kursi belajar (40 set)", kategori: "peralatan", tahun: 2021, nilai: 32000000, kondisi: "rusak_ringan", status: "aktif" },
    { kode: "AST-004", nama: "Motor operasional desa", kategori: "kendaraan", tahun: 2018, nilai: 18000000, kondisi: "rusak_berat", status: "aktif" },
    { kode: "AST-005", nama: "Mesin jahit (6 unit)", kategori: "peralatan", tahun: 2022, nilai: 21000000, kondisi: "baik", status: "dipinjamkan" },
  ],
  surat: [
    { nomor: "K-034/2026", jenis: "keterangan", tanggal: "2026-12-24", perihal: "Surat keterangan domisili", pemohon: "Siti Rohmah", status: "terbit" },
    { nomor: "M-012/2026", jenis: "masuk", tanggal: "2026-12-23", perihal: "Undangan rapat koordinasi PKBM kabupaten", pemohon: "Dinas Pendidikan", status: "selesai" },
    { nomor: "KL-021/2026", jenis: "keluar", tanggal: "2026-12-20", perihal: "Undangan musyawarah desa", pemohon: "Sekretaris Desa", status: "terbit" },
    { nomor: null, jenis: "keterangan", tanggal: "2026-12-24", perihal: "Surat keterangan usaha", pemohon: "Ahmad Fauzi", status: "draf" },
  ],
  pengaduan: [
    { tanggal: "2026-12-23", kategori: "infrastruktur", isi: "Lampu jalan Dusun Krajan mati sejak sepekan.", status: "diproses", tanggapan: "Diteruskan ke petugas, dijadwalkan pekan ini." },
    { tanggal: "2026-12-22", kategori: "pkbm", isi: "Jadwal kelas Paket C bentrok dengan jam kerja.", status: "baru", tanggapan: null },
    { tanggal: "2026-12-20", kategori: "keuangan", isi: "Mohon rincian realisasi bantuan warga belajar.", status: "selesai", tanggapan: "Rincian sudah diunggah di papan informasi desa." },
    { tanggal: "2026-12-18", kategori: "layanan", isi: "Pengurusan surat keterangan lama.", status: "diproses", tanggapan: "Sedang diverifikasi data kependudukan." },
    { tanggal: "2026-12-17", kategori: "pkbm", isi: "Materi daring sulit dibuka di dusun terpencil.", status: "baru", tanggapan: null },
  ],
  rencana: [
    { tahun: 2027, bidang: "Pendidikan", kegiatan: "Penambahan ruang belajar PKBM", pagu: 250000000, prioritas: 1, status: "disetujui" },
    { tahun: 2027, bidang: "Infrastruktur", kegiatan: "Paving jalan lingkungan Krajan", pagu: 180000000, prioritas: 2, status: "disetujui" },
    { tahun: 2027, bidang: "Kesehatan", kegiatan: "Posyandu & gizi balita", pagu: 95000000, prioritas: 2, status: "usulan" },
    { tahun: 2027, bidang: "Ekonomi", kegiatan: "Pelatihan keterampilan menjahit lanjutan", pagu: 75000000, prioritas: 3, status: "usulan" },
  ],
  indikator: [
    { kode: "IPM", nama: "Indeks Pembangunan Manusia", nilai: 71.4, target: 73, satuan: "poin" },
    { kode: "AMH", nama: "Angka Melek Huruf 15+", nilai: 96.8, target: 98, satuan: "%" },
    { kode: "APK", nama: "Angka Partisipasi Kasar PKBM", nilai: 62.3, target: 75, satuan: "%" },
    { kode: "RTLH", nama: "Rumah tidak layak huni", nilai: 84, target: 60, satuan: "unit" },
  ],
};

// ---------------------------------------------------------------- utilitas
const rp = (n) => "Rp " + Number(n).toLocaleString("id-ID");
const rpPendek = (n) => {
  if (n >= 1e9) return "Rp " + (n / 1e9).toLocaleString("id-ID", { maximumFractionDigits: 2 }) + " M";
  if (n >= 1e6) return "Rp " + (n / 1e6).toLocaleString("id-ID", { maximumFractionDigits: 1 }) + " jt";
  return rp(n);
};
const persen = (a, b) => (b ? Math.round((a / b) * 1000) / 10 : 0);
const tgl = (s) => new Date(s + "T00:00:00").toLocaleDateString("id-ID", { day: "2-digit", month: "short", year: "numeric" });
const esc = (s) => String(s ?? "").replace(/[&<>"]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;" }[c]));

const PIL = {
  menunggu: ["emas", "menunggu verifikasi"], disetujui: ["biru", "disetujui"], diposting: ["hijau", "diposting"],
  ditolak: ["merah", "ditolak"], draf: ["abu", "draf"], terbit: ["hijau", "terbit"], selesai: ["hijau", "selesai"],
  diproses: ["emas", "diproses"], baru: ["biru", "baru"], aktif: ["hijau", "aktif"], ditinjau: ["emas", "ditinjau"],
  dicabut: ["merah", "dicabut"], lulus: ["hijau", "lulus"], cuti: ["emas", "cuti"], usulan: ["emas", "usulan"],
  baik: ["hijau", "baik"], rusak_ringan: ["emas", "rusak ringan"], rusak_berat: ["merah", "rusak berat"],
  dipinjamkan: ["biru", "dipinjamkan"], dihapusbukukan: ["abu", "dihapusbukukan"],
  pilihan_ganda: ["biru", "pilihan ganda"], benar_salah: ["emas", "benar/salah"], jawaban_singkat: ["hijau", "jawaban singkat"],
};
const pil = (k) => { const p = PIL[k] || ["abu", k]; return `<span class="pil ${p[0]}">${p[1]}</span>`; };

function bar(pct, warna = "") {
  const p = Math.max(0, Math.min(100, pct));
  return `<div class="bar ${warna}"><span style="width:${p}%"></span></div>`;
}

function donut(parts, ukuran = 132) {
  const total = parts.reduce((s, p) => s + p.nilai, 0) || 1;
  const r = ukuran / 2 - 12, c = 2 * Math.PI * r;
  let geser = 0;
  const warna = ["#12503c", "#2f8a68", "#b27d21", "#2b5f8a", "#a33a2c", "#8a9390"];
  const busur = parts.map((p, i) => {
    const panjang = (p.nilai / total) * c;
    const el = `<circle cx="${ukuran / 2}" cy="${ukuran / 2}" r="${r}" fill="none"
      stroke="${warna[i % warna.length]}" stroke-width="14"
      stroke-dasharray="${panjang} ${c - panjang}" stroke-dashoffset="${-geser}"
      transform="rotate(-90 ${ukuran / 2} ${ukuran / 2})"></circle>`;
    geser += panjang;
    return el;
  }).join("");
  const legenda = parts.map((p, i) =>
    `<span><i style="background:${warna[i % warna.length]}"></i>${esc(p.label)} · ${Math.round((p.nilai / total) * 100)}%</span>`
  ).join("");
  return `<div style="display:flex;gap:16px;align-items:center;flex-wrap:wrap">
    <svg width="${ukuran}" height="${ukuran}" viewBox="0 0 ${ukuran} ${ukuran}">${busur}
      <text x="${ukuran / 2}" y="${ukuran / 2 - 2}" text-anchor="middle" font-size="17" font-weight="800" fill="#15211c">${total}</text>
      <text x="${ukuran / 2}" y="${ukuran / 2 + 14}" text-anchor="middle" font-size="9.5" fill="#7b8880">unit</text>
    </svg><div class="legenda" style="flex-direction:column;gap:6px">${legenda}</div></div>`;
}

function area(nilai, labels, w = 420, h = 120) {
  const max = Math.max(...nilai) * 1.15, min = Math.min(...nilai) * 0.7;
  const x = (i) => 10 + (i * (w - 20)) / (nilai.length - 1);
  const y = (v) => h - 18 - ((v - min) / (max - min)) * (h - 34);
  const garis = nilai.map((v, i) => `${i ? "L" : "M"}${x(i)},${y(v)}`).join(" ");
  const isi = `${garis} L${x(nilai.length - 1)},${h - 18} L${x(0)},${h - 18} Z`;
  const titik = nilai.map((v, i) => `<circle cx="${x(i)}" cy="${y(v)}" r="3" fill="#12503c"></circle>`).join("");
  const teks = labels.map((l, i) => `<text x="${x(i)}" y="${h - 4}" font-size="9" fill="#7b8880" text-anchor="middle">${l}</text>`).join("");
  return `<svg viewBox="0 0 ${w} ${h}" width="100%" height="${h}">
    <path d="${isi}" fill="rgba(18,80,60,.10)"></path>
    <path d="${garis}" fill="none" stroke="#12503c" stroke-width="2"></path>${titik}${teks}</svg>`;
}

// ---------------------------------------------------------------- navigasi
const NAV = [
  { grup: "Ringkasan", item: [{ rute: "ringkasan", label: "Dasbor", ikon: "▦" }] },
  {
    grup: "PKBM", item: [
      { rute: "kelas", label: "Kelas & program", ikon: "◫", lencana: "6" },
      { rute: "materi", label: "Kurikulum & materi", ikon: "☰" },
      { rute: "kuis", label: "Kuis & bank soal", ikon: "✎" },
      { rute: "peserta", label: "Peserta & kemajuan", ikon: "☺", lencana: "148" },
      { rute: "kehadiran", label: "Kehadiran", ikon: "✓" },
      { rute: "sertifikat", label: "Sertifikat", ikon: "◈" },
    ],
  },
  {
    grup: "Pemerintahan desa", item: [
      { rute: "anggaran", label: "Anggaran & realisasi", ikon: "▤" },
      { rute: "transaksi", label: "Transaksi & jurnal", ikon: "⇄", lencana: "3", emas: true },
      { rute: "aset", label: "Aset desa", ikon: "▣" },
      { rute: "surat", label: "Surat & layanan", ikon: "✉" },
      { rute: "pengaduan", label: "Pengaduan warga", ikon: "!", lencana: "5", emas: true },
      { rute: "perencanaan", label: "Perencanaan (RKP)", ikon: "◈" },
      { rute: "indikator", label: "Indikator desa", ikon: "▲" },
    ],
  },
  { grup: "Sistem", item: [{ rute: "koneksi", label: "Koneksi & data", ikon: "⚙" }] },
];

const JUDUL = {
  ringkasan: ["Dasbor", "Ringkasan kinerja PKBM dan pemerintahan desa"],
  kelas: ["Kelas & program", "Program kesetaraan, keterampilan, dan literasi"],
  materi: ["Kurikulum & materi", "Modul berjenjang dan materi pembelajaran"],
  kuis: ["Kuis & bank soal", "Latihan, ujian, dan penilaian otomatis"],
  peserta: ["Peserta & kemajuan", "Progres belajar, kehadiran, dan risiko putus sekolah"],
  kehadiran: ["Kehadiran", "Rekap per kelas dan per pertemuan"],
  sertifikat: ["Sertifikat", "Penerbitan, pencabutan, dan verifikasi publik"],
  anggaran: ["Anggaran & realisasi", "Pagu, realisasi, dan sisa per mata anggaran"],
  transaksi: ["Transaksi & jurnal", "Alur pengajuan, verifikasi, dan posting buku besar"],
  aset: ["Aset desa", "Inventaris, kondisi, dan penghapusbukuan"],
  surat: ["Surat & layanan", "Surat masuk, keluar, dan keterangan bernomor"],
  pengaduan: ["Pengaduan warga", "Kanal aduan dengan alur tanggapan"],
  perencanaan: ["Perencanaan (RKP)", "Usulan kegiatan dan prioritas pembangunan"],
  indikator: ["Indikator desa", "Capaian dibanding target"],
  koneksi: ["Koneksi & data", "Hubungkan ke Supabase atau tetap di mode demo"],
};

// ---------------------------------------------------------------- mode nyata
// Bila pengguna login, daftar surat/pengaduan/aset diambil dari Supabase memakai
// token pengguna (RLS berlaku), dan setiap aksi dikirim ke Edge Function app-api —
// bukan INSERT dari peramban.
const SESI = {
  url: (localStorage.getItem("ld_url") || "").replace(/\/$/, ""),
  anon: localStorage.getItem("ld_anon") || "",
  token: sessionStorage.getItem("ld_token") || "",
  email: sessionStorage.getItem("ld_email") || "",
  get aktif() { return Boolean(this.url && this.anon && this.token); },
};

const NYATA = { surat: [], pengaduan: [], aset: [], galat: "", dimuat: false };

const kepalaNyata = () => ({ apikey: SESI.anon, authorization: "Bearer " + SESI.token });

async function muatNyata() {
  if (!SESI.aktif) return false;
  try {
    const [rs, rp, ra] = await Promise.all([
      fetch(SESI.url + "/rest/v1/letters?select=id,nomor,jenis,tanggal,perihal,status&order=tanggal.desc&limit=100", { headers: kepalaNyata() }),
      fetch(SESI.url + "/rest/v1/complaints?select=id,kategori,isi,status,tanggapan,created_at&order=created_at.desc&limit=100", { headers: kepalaNyata() }),
      fetch(SESI.url + "/rest/v1/assets?select=id,kode,nama,kategori,tahun_perolehan,nilai_perolehan,kondisi,status&order=kode.asc&limit=200", { headers: kepalaNyata() }),
    ]);
    if (!rs.ok || !rp.ok || !ra.ok) {
      throw new Error("baca ditolak (" + rs.status + "/" + rp.status + "/" + ra.status + ")");
    }
    NYATA.surat = (await rs.json()).map((r) => ({
      id: r.id, nomor: r.nomor, jenis: r.jenis, tanggal: r.tanggal || "2026-01-01",
      perihal: r.perihal, pemohon: "—", status: r.status,
    }));
    NYATA.pengaduan = (await rp.json()).map((r) => ({
      id: r.id, tanggal: String(r.created_at).slice(0, 10), kategori: r.kategori,
      isi: r.isi, status: r.status, tanggapan: r.tanggapan,
    }));
    NYATA.aset = (await ra.json()).map((r) => ({
      id: r.id, kode: r.kode, nama: r.nama, kategori: r.kategori,
      tahun: r.tahun_perolehan, nilai: Number(r.nilai_perolehan || 0),
      kondisi: r.kondisi, status: r.status,
    }));
    NYATA.dimuat = true;
    NYATA.galat = "";
    return true;
  } catch (e) {
    NYATA.galat = e.message;
    toast("Gagal memuat data nyata: " + e.message);
    return false;
  }
}

// satu-satunya jalur tulis dari aplikasi
async function aksiNyata(nama, params) {
  const r = await fetch(SESI.url + "/functions/v1/app-api", {
    method: "POST",
    headers: { ...kepalaNyata(), "content-type": "application/json" },
    body: JSON.stringify({ action: nama, params }),
  });
  let j = { ok: false, error: "respons tidak terbaca (" + r.status + ")" };
  try { j = await r.json(); } catch { /* biarkan pesan bawaan */ }
  if (j.ok) {
    toast("Berhasil: " + nama + " diterima server.");
    await muatNyata();
  } else {
    toast("Ditolak server: " + (j.error || r.status));
  }
  state.panel = null;
  render();
  return j;
}

const suratData = () => (SESI.aktif ? NYATA.surat : D.surat);
const aduanData = () => (SESI.aktif ? NYATA.pengaduan : D.pengaduan);
const asetData = () => (SESI.aktif ? NYATA.aset : D.aset);

function kosong(judul, ket) {
  return `<div class="kosong"><b style="display:block;color:var(--ink-2);margin-bottom:4px">${judul}</b>${ket}</div>`;
}

// ---------------------------------------------------------------- tampilan
const state = { rute: "ringkasan", panel: null, kuisTerbuka: 0 };

const V = {};

V.ringkasan = () => {
  const k = D.kpi;
  const realisasiPct = persen(k.realisasi, k.pagu);
  const kelasAktif = D.kelas.map((x) => `
    <tr data-aksi="buka-kelas" data-id="${x.id}" style="cursor:pointer">
      <td><b>${esc(x.nama)}</b><div class="ket" style="font-size:11px;color:var(--ink-3)">${x.modul} modul · ${x.materi} materi · ${x.kuis} kuis</div></td>
      <td>${esc(x.tutor)}</td><td class="angka">${x.peserta}/${x.kapasitas}</td>
      <td style="min-width:110px">${bar(x.kehadiran)}<span style="font-size:11px;color:var(--ink-3)">${x.kehadiran}% hadir</span></td>
      <td style="min-width:110px">${bar(x.progress, "emas")}<span style="font-size:11px;color:var(--ink-3)">${x.progress}% materi</span></td>
    </tr>`).join("");

  return `
  <div class="grid-kpi">
    ${kpi("Pagu anggaran", rpPendek(k.pagu), `Realisasi ${realisasiPct}%`, `Tahun ${DESA.tahun}`)}
    ${kpi("Realisasi", rpPendek(k.realisasi), `Sisa ${rpPendek(k.pagu - k.realisasi)}`, "Terposting di buku besar")}
    ${kpi("Warga belajar", k.peserta + " orang", `+14 bulan ini`, `${k.kelas} kelas · ${k.tutor} tutor`, "naik")}
    ${kpi("Tingkat kehadiran", k.kehadiran + "%", "2,1 poin di atas November", "Rata-rata 6 bulan", "naik")}
  </div>

  <div class="grid-2">
    <section class="kartu">
      <h3>Realisasi per mata anggaran</h3>
      <div class="tabel-bungkus" style="border:0">
        <table>
          <thead><tr><th>Rekening</th><th class="angka">Pagu</th><th class="angka">Realisasi</th><th style="width:34%">Serapan</th></tr></thead>
          <tbody>
            ${D.anggaran.map((a) => `<tr>
              <td><b>${a.kode}</b> ${esc(a.uraian)}</td>
              <td class="angka">${rpPendek(a.pagu)}</td>
              <td class="angka">${rpPendek(a.realisasi)}</td>
              <td>${bar(persen(a.realisasi, a.pagu), persen(a.realisasi, a.pagu) > 80 ? "emas" : "")}
                  <span style="font-size:11px;color:var(--ink-3)">${persen(a.realisasi, a.pagu)}%</span></td>
            </tr>`).join("")}
          </tbody>
        </table>
      </div>
    </section>

    <div style="display:grid;gap:18px">
      <section class="kartu">
        <h3>Tingkat kehadiran PKBM</h3>
        <div class="ket">Persentase kehadiran enam bulan terakhir</div>
        ${area(D.kehadiran, D.kehadiranBulan)}
      </section>
      <section class="kartu">
        <h3>Komposisi aset desa</h3>
        ${donut([
          { label: "Bangunan", nilai: 1 }, { label: "Peralatan", nilai: 3 },
          { label: "Kendaraan", nilai: 1 },
        ])}
      </section>
    </div>
  </div>

  <div class="grid-2">
    <section class="kartu">
      <h3>Kelas aktif</h3>
      <div class="tabel-bungkus" style="border:0">
        <table><thead><tr><th>Kelas</th><th>Tutor</th><th class="angka">Peserta</th><th>Kehadiran</th><th>Materi</th></tr></thead>
        <tbody>${kelasAktif}</tbody></table>
      </div>
    </section>
    <section class="kartu">
      <h3>Perlu tindak lanjut</h3>
      <div style="display:grid;gap:10px">
        ${tindak("Peserta berisiko putus belajar", k.risiko + " orang", "risiko > 0,5", "peserta")}
        ${tindak("Transaksi menunggu verifikasi", "3 dokumen", "tertua 2 hari", "transaksi")}
        ${tindak("Pengaduan belum ditanggapi", k.pengaduanBaru + " aduan", "tertua 2 hari", "pengaduan")}
        ${tindak("Surat masih draf tanpa nomor", "1 surat", "menunggu diterbitkan", "surat")}
        ${tindak("Aset perlu perhatian", "2 unit", "kondisi rusak", "aset")}
      </div>
    </section>
  </div>`;
};

const kpi = (label, nilai, delta, ket, arah = "") => `
  <section class="kartu kpi">
    <div class="label">${label}</div>
    <div class="nilai">${nilai}</div>
    <div class="delta ${arah === "turun" ? "turun" : ""}">${delta}</div>
    <div class="ket" style="margin-top:6px">${ket}</div>
  </section>`;

const tindak = (judul, angka, ket, rute) => `
  <div data-aksi="pergi" data-rute="${rute}" style="display:flex;gap:12px;align-items:center;padding:10px 12px;border:1px solid var(--line);border-radius:10px;cursor:pointer">
    <div style="flex:1"><b style="font-size:12.8px">${judul}</b><div style="font-size:11.5px;color:var(--ink-3)">${ket}</div></div>
    <span class="pil emas">${angka}</span>
  </div>`;

V.kelas = () => `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px">
      <button class="tombol utama" data-aksi="demo" data-pesan="Mode demo: form tambah kelas belum mengirim data.">+ Kelas baru</button>
      <button class="tombol" data-aksi="demo" data-pesan="Mode demo: ekspor daftar kelas (CSV) tidak dijalankan.">Ekspor</button>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Kelas</th><th>Program</th><th>Tutor</th><th class="angka">Peserta</th><th>Kehadiran</th><th>Kemajuan</th><th></th></tr></thead>
        <tbody>
          ${D.kelas.map((x) => `<tr>
            <td><b>${esc(x.nama)}</b><div style="font-size:11px;color:var(--ink-3)">${x.modul} modul · ${x.materi} materi · ${x.kuis} kuis</div></td>
            <td><span class="pil biru">${esc(x.program)}</span></td>
            <td>${esc(x.tutor)}</td>
            <td class="angka">${x.peserta}/${x.kapasitas}</td>
            <td style="min-width:100px">${bar(x.kehadiran)}<span style="font-size:11px;color:var(--ink-3)">${x.kehadiran}%</span></td>
            <td style="min-width:100px">${bar(x.progress, "emas")}<span style="font-size:11px;color:var(--ink-3)">${x.progress}%</span></td>
            <td><button class="tombol kecil" data-aksi="buka-kelas" data-id="${x.id}">Detail</button></td>
          </tr>`).join("")}
        </tbody>
      </table>
    </div>
  </section>`;

V.materi = () => `
  <div class="grid-2">
    <section class="kartu">
      <div class="baris-aksi" style="margin-bottom:12px">
        <select class="sunting"><option>Paket B — Kejar Kesetaraan</option><option>Paket C — Kejar Kesetaraan</option></select>
        <button class="tombol" data-aksi="demo" data-pesan="Mode demo: tambah modul tidak dijalankan.">+ Modul</button>
        <button class="tombol" data-aksi="demo" data-pesan="Mode demo: tambah materi tidak dijalankan.">+ Materi</button>
      </div>
      <div class="materi-pohon">
        ${D.kurikulum.map((m, i) => `
          <div class="modul">
            <div class="kepala" data-aksi="lipat" data-target="modul-${i}">
              <b>${esc(m.judul)}</b>
              <span class="pil abu" style="margin-left:auto">${m.materi.filter((x) => x.selesai).length}/${m.materi.length} selesai</span>
              <span style="color:var(--ink-3)">▾</span>
            </div>
            <div id="modul-${i}">
              ${m.materi.map((x) => `
                <div class="materi-baris">
                  <span class="ikon ${x.jenis === "ujian" ? "ujian" : x.jenis}">${x.jenis === "teks" ? "T" : x.jenis === "video" ? "▶" : "?"}</span>
                  <span class="judul">${esc(x.judul)}</span>
                  <span style="color:var(--ink-3);font-size:11.5px">${x.durasi} mnt</span>
                  ${x.selesai ? '<span class="pil hijau">selesai</span>' : '<span class="pil abu">belum</span>'}
                </div>`).join("")}
            </div>
          </div>`).join("")}
      </div>
    </section>
    <section class="kartu">
      <h3>Pratinjau materi</h3>
      <div class="ket">Peserta membaca materi di perangkat, dan kemajuannya dicatat per materi — bukan per kelas.</div>
      <div style="margin-top:12px;padding:14px;border:1px solid var(--line);border-radius:10px;background:var(--surface-2)">
        <b style="font-size:13px">Membaca teks pendek sehari-hari</b>
        <p style="font-size:12.5px;line-height:1.7;color:var(--ink-2);margin:8px 0 0">
          Papan pengumuman di balai desa memuat jadwal posyandu. Bacalah dengan tenang, lalu jawab pertanyaan:
          kapan posyandu dibuka? Siapa yang boleh datang?
        </p>
        <div style="display:flex;gap:8px;margin-top:12px;flex-wrap:wrap">
          <span class="pil biru">teks</span><span class="pil abu">20 menit</span><span class="pil hijau">wajib</span>
        </div>
      </div>
      <div class="catatan" style="margin-top:12px">Materi bisa berupa teks, video, tautan, atau berkas. Berkas disimpan di storage dengan sidik jari SHA-256.</div>
    </section>
  </div>`;

V.kuis = () => `
  <div class="grid-2">
    <section class="kartu">
      <h3>Daftar kuis & ujian</h3>
      <div class="tabel-bungkus" style="border:0">
        <table style="min-width:560px">
          <thead><tr><th>Judul</th><th>Jenis</th><th class="angka">Soal</th><th class="angka">Rata-rata</th><th class="angka">Lulus</th><th></th></tr></thead>
          <tbody>
            ${D.kuis.map((q, i) => `<tr>
              <td><b>${esc(q.judul)}</b><div style="font-size:11px;color:var(--ink-3)">${q.dikerjakan} peserta mengerjakan</div></td>
              <td>${q.jenis === "ujian" ? '<span class="pil emas">ujian</span>' : '<span class="pil biru">latihan</span>'}</td>
              <td class="angka">${q.soal}</td>
              <td class="angka">${q.rata || "—"}</td>
              <td class="angka">${q.lulus ? q.lulus + "%" : "—"}</td>
              <td><button class="tombol kecil" data-aksi="lihat-soal" data-idx="${i}">Bank soal</button></td>
            </tr>`).join("")}
          </tbody>
        </table>
      </div>
      <div class="catatan" style="margin-top:12px">
        Penilaian dijalankan di server. Kunci jawaban tidak pernah dikirim ke perangkat peserta —
        naskah soal diterima lewat fungsi <span class="kode">quiz_paper()</span> yang membuang kolom kunci.
      </div>
    </section>

    <section class="kartu">
      <h3>Bank soal — pratinjau staf</h3>
      <div class="ket" style="margin-bottom:10px">Tampilan ini hanya untuk tutor dan kepala PKBM; jawaban benar ditandai.</div>
      ${D.soal.map((s) => `
        <div class="soal">
          <div class="kepala"><span class="nomor">${s.nomor}</span>${pil(s.jenis)}</div>
          <div style="font-size:12.8px;margin-bottom:8px">${esc(s.teks)}</div>
          ${s.opsi.map((o, i) => `<div class="opsi ${i === s.benar ? "benar" : ""}"><span class="huruf">${String.fromCharCode(65 + i)}</span>${esc(o)}</div>`).join("")}
          ${s.benar === -1 ? `<div class="opsi benar"><span class="huruf">=</span>Kunci: ${esc(s.kunci)}</div>` : ""}
        </div>`).join("")}
    </section>
  </div>`;

V.peserta = () => `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px">
      <select class="sunting" id="filterKelas">
        <option value="">Semua kelas</option>
        ${[...new Set(D.peserta.map((p) => p.kelas))].map((k) => `<option ${state.filterKelas === k ? "selected" : ""}>${k}</option>`).join("")}
      </select>
      <button class="tombol" data-aksi="demo" data-pesan="Mode demo: pengingat WhatsApp tidak dikirim.">Kirim pengingat</button>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Peserta</th><th>Kelas</th><th style="width:16%">Kemajuan</th><th class="angka">Kehadiran</th><th>Risiko</th><th>Status</th></tr></thead>
        <tbody>
          ${D.peserta.filter((p) => !state.filterKelas || p.kelas === state.filterKelas).map((p) => `
            <tr>
              <td><b>${esc(p.nama)}</b><div style="font-size:11px;color:var(--ink-3)">Dusun ${esc(p.dusun)}</div></td>
              <td>${esc(p.kelas)}</td>
              <td>${bar(p.progress)}<span style="font-size:11px;color:var(--ink-3)">${p.progress}%</span></td>
              <td class="angka">${p.kehadiran}%</td>
              <td>${p.risiko > 0.5 ? `<span class="pil merah">tinggi ${Math.round(p.risiko * 100)}</span>`
                : p.risiko > 0.3 ? `<span class="pil emas">sedang ${Math.round(p.risiko * 100)}</span>`
                : `<span class="pil hijau">rendah ${Math.round(p.risiko * 100)}</span>`}</td>
              <td>${pil(p.status)}</td>
            </tr>`).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">Skor risiko dihitung dari kehadiran, kemajuan materi, dan jeda aktivitas terakhir.</div>
  </section>`;

V.kehadiran = () => `
  <div class="grid-2">
    <section class="kartu">
      <h3>Rekap per pertemuan</h3>
      <div class="tabel-bungkus" style="border:0">
        <table>
          <thead><tr><th>Pertemuan</th><th>Kelas</th><th>Tanggal</th><th class="angka">Hadir</th><th class="angka">Izin</th><th class="angka">Alpa</th></tr></thead>
          <tbody>
            ${[["Sesi 8", "Paket B", "2026-12-24", 26, 4, 4], ["Sesi 8", "Paket C", "2026-12-23", 22, 3, 3],
               ["Sesi 3", "Menjahit", "2026-12-23", 19, 1, 1], ["Sesi 5", "Literasi Digital", "2026-12-22", 31, 6, 5],
               ["Sesi 6", "Paket A", "2026-12-22", 16, 1, 0]].map((r) => `
              <tr><td><b>${r[0]}</b></td><td>${r[1]}</td><td>${tgl(r[2])}</td>
                <td class="angka">${r[3]}</td><td class="angka">${r[4]}</td><td class="angka">${r[5]}</td></tr>`).join("")}
          </tbody>
        </table>
      </div>
      <div class="catatan" style="margin-top:12px">Kehadiran dicatat tutor di kelas, juga saat perangkat sedang offline — masuk antrean lalu disinkronkan.</div>
    </section>
    <section class="kartu">
      <h3>Tren kehadiran</h3>
      ${area(D.kehadiran, D.kehadiranBulan)}
      <div class="legenda">Rata-rata tahun ini <b style="color:var(--hijau);margin-left:4px">87,4%</b></div>
      <div style="margin-top:14px">
        ${["Hadir", "Izin", "Sakit", "Alpa"].map((l, i) => {
          const v = [87, 6, 4, 3][i];
          return `<div style="display:flex;gap:10px;align-items:center;margin-bottom:8px">
            <span style="width:52px;font-size:12px;color:var(--ink-2)">${l}</span>
            <div style="flex:1">${bar(v, i === 3 ? "merah" : i === 0 ? "" : "emas")}</div>
            <span style="width:34px;text-align:right;font-size:11.5px;color:var(--ink-3)">${v}%</span>
          </div>`;
        }).join("")}
      </div>
    </section>
  </div>`;

V.sertifikat = () => `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px">
      <button class="tombol utama" data-aksi="demo" data-pesan="Mode demo: penerbitan memakai RPC issue_credential di server.">Terbitkan sertifikat</button>
      <button class="tombol" data-aksi="demo" data-pesan="Mode demo: halaman verifikasi publik ada di /verify-credential.">Buka verifikasi publik</button>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Nomor</th><th>Penerima</th><th>Sertifikat</th><th>Terbit</th><th>Status</th><th></th></tr></thead>
        <tbody>
          ${D.sertifikat.map((s) => `<tr>
            <td><b>${esc(s.nomor)}</b></td><td>${esc(s.nama)}</td><td>${esc(s.judul)}</td><td>${tgl(s.terbit)}</td>
            <td>${pil(s.status)}${s.catatan ? `<div style="font-size:11px;color:var(--ink-3)">${esc(s.catatan)}</div>` : ""}</td>
            <td><button class="tombol kecil" data-aksi="demo" data-pesan="Mode demo: verifikasi publik memakai RPC verify_credential.">Verifikasi</button></td>
          </tr>`).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">
      Nomor sertifikat dibuat di server dengan kunci agar dua penerbitan tidak bertabrakan. Sertifikat tidak pernah dihapus — hanya dicabut, dan status cabut terlihat oleh publik.
    </div>
  </section>`;

V.anggaran = () => {
  const total = D.anggaran.reduce((s, a) => s + a.pagu, 0);
  const real = D.anggaran.reduce((s, a) => s + a.realisasi, 0);
  return `
  <div class="grid-kpi">
    ${kpi("Total pagu", rpPendek(total), "6 mata anggaran", "Tahun " + DESA.tahun)}
    ${kpi("Total realisasi", rpPendek(real), persen(real, total) + "% dari pagu", "Hanya transaksi terposting")}
    ${kpi("Sisa anggaran", rpPendek(total - real), "Tersedia untuk Desember", "Belum terikat")}
    ${kpi("Serapan tertinggi", "5.1.01", "50% bantuan sosial", "Perlu percepatan")}
  </div>
  <section class="kartu">
    <h3>Rincian per rekening</h3>
    <div class="tabel-bungkus" style="border:0">
      <table>
        <thead><tr><th>Rekening</th><th class="angka">Pagu</th><th class="angka">Realisasi</th><th class="angka">Sisa</th><th style="width:26%">Serapan</th><th>Status</th></tr></thead>
        <tbody>
          ${D.anggaran.map((a) => {
            const p = persen(a.realisasi, a.pagu);
            return `<tr>
              <td><b>${a.kode}</b> ${esc(a.uraian)}</td>
              <td class="angka">${rp(a.pagu)}</td>
              <td class="angka">${rp(a.realisasi)}</td>
              <td class="angka">${rp(a.pagu - a.realisasi)}</td>
              <td>${bar(p, p > 80 ? "emas" : "", )}<span style="font-size:11px;color:var(--ink-3)">${p}%</span></td>
              <td>${p > 80 ? '<span class="pil emas">perlu percepatan</span>' : '<span class="pil hijau">sehat</span>'}</td>
            </tr>`;
          }).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">Angka realisasi dihitung dari <span class="kode">v_budget_realisasi</span> yang hanya menghitung transaksi berstatus disetujui.</div>
  </section>`;
};

V.transaksi = () => `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px">
      <button class="tombol utama" data-aksi="demo" data-pesan="Mode demo: draf dibuat lewat RPC transaction_create_draft.">+ Transaksi</button>
      <span class="pil emas">3 menunggu verifikasi</span>
      <span class="pil hijau">2 terposting</span>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Nomor</th><th>Tanggal</th><th>Uraian</th><th>Rekening</th><th class="angka">Nilai</th><th>Status</th><th></th></tr></thead>
        <tbody>
          ${D.transaksi.map((t) => `<tr>
            <td><b>${esc(t.nomor)}</b></td><td>${tgl(t.tanggal)}</td>
            <td>${esc(t.uraian)}<div style="font-size:11px;color:var(--ink-3)">${esc(t.pemohon)} → ${esc(t.penyetuju)}</div></td>
            <td>${t.kode}</td><td class="angka">${rp(t.nilai)}</td>
            <td>${pil(t.status)}</td>
            <td><button class="tombol kecil" data-aksi="buka-transaksi" data-nomor="${esc(t.nomor)}">Detail</button></td>
          </tr>`).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">
      Jalur uang dikunci: pemohon tidak boleh menyetujui, transaksi terkunci setelah diajukan, dan jurnal hanya bisa diposting sekali.
    </div>
  </section>`;

V.aset = () => {
  const data = asetData();
  const totalNilai = data.reduce((s, a) => s + a.nilai, 0);
  const perhatian = data.filter((a) => a.kondisi !== "baik").length;
  return `
  <div class="grid-kpi">
    ${kpi("Jumlah aset", data.length + " unit", "5 kategori", "Inventaris desa")}
    ${kpi("Nilai perolehan", rpPendek(totalNilai), "Nilai buku", "Sebelum penyusutan")}
    ${kpi("Perlu perhatian", perhatian + " unit", "kondisi rusak", "Perlu tindak lanjut", "turun")}
    ${kpi("Dipinjamkan", "1 unit", "mesin jahit PKBM", "Kembali 30 Des")}
  </div>
  <div class="grid-2">
    <section class="kartu">
      <h3>Daftar aset</h3>
      <div class="tabel-bungkus" style="border:0">
        <table style="min-width:620px">
          <thead><tr><th>Kode</th><th>Nama</th><th>Kategori</th><th class="angka">Nilai</th><th>Kondisi</th><th>Status</th><th></th></tr></thead>
          <tbody>
            ${data.length === 0 ? `<tr><td colspan="7">${kosong("Belum ada aset", SESI.aktif ? "Tabel assets kosong untuk desa ini." : "Mode demo.")}</td></tr>` : ""}
            ${data.map((a) => `<tr>
              <td><b>${a.kode}</b></td><td>${esc(a.nama)}<div style="font-size:11px;color:var(--ink-3)">Perolehan ${a.tahun}</div></td>
              <td>${esc(a.kategori)}</td><td class="angka">${rpPendek(a.nilai)}</td>
              <td>${pil(a.kondisi)}</td><td>${pil(a.status)}</td>
              <td>${a.status === "aktif" ? `<button class="tombol kecil" data-aksi="hapusbuku" data-kode="${a.kode}" data-id="${a.id || ""}">Hapus buku</button>` : ""}</td>
            </tr>`).join("")}
          </tbody>
        </table>
      </div>
    </section>
    <section class="kartu">
      <h3>Komposisi kategori</h3>
      ${donut([{ label: "Bangunan", nilai: 1 }, { label: "Peralatan", nilai: 3 }, { label: "Kendaraan", nilai: 1 }])}
      <div class="catatan" style="margin-top:14px">Penghapusbukuan tidak menghapus baris aset: status berubah dan jejak alasannya tercatat di <span class="kode">asset_logs</span>.</div>
    </section>
  </div>`;
};

V.surat = () => `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px">
      <button class="tombol utama" data-aksi="demo" data-pesan="Mode demo: surat baru dibuat sebagai draf.">+ Surat baru</button>
      <select class="sunting"><option>Semua jenis</option><option>Masuk</option><option>Keluar</option><option>Keterangan</option></select>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Nomor</th><th>Jenis</th><th>Tanggal</th><th>Perihal</th><th>Pihak</th><th>Status</th><th></th></tr></thead>
        <tbody>
          ${suratData().length === 0 ? `<tr><td colspan="7">${kosong("Belum ada surat", SESI.aktif ? "Data nyata dari Supabase: tabel letters masih kosong untuk desa ini." : "Mode demo.")}</td></tr>` : ""}
          ${suratData().map((s) => `<tr>
            <td>${s.nomor ? `<b>${esc(s.nomor)}</b>` : '<span style="color:var(--ink-3)">belum bernomor</span>'}</td>
            <td>${esc(s.jenis)}</td><td>${tgl(s.tanggal)}</td><td>${esc(s.perihal)}</td><td>${esc(s.pemohon)}</td>
            <td>${pil(s.status)}</td>
            <td>${s.status === "draf" ? `<button class="tombol kecil" data-aksi="terbitkan-surat" data-id="${s.id || ""}" data-perihal="${esc(s.perihal)}">Terbitkan nomor</button>` : ""}</td>
          </tr>`).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">Nomor surat dibuat di server dengan penghitung berurutan per desa per tahun, dilindungi kunci agar tidak dobel.</div>
  </section>`;

V.pengaduan = () => `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px">
      <span class="pil biru">${aduanData().filter((p) => p.status === "baru").length} baru</span>
      <span class="pil emas">${aduanData().filter((p) => p.status === "diproses").length} diproses</span>
      <span class="pil hijau">${aduanData().filter((p) => p.status === "selesai").length} selesai</span>
      <span class="catatan" style="margin-left:auto">${SESI.aktif ? "data nyata" : "data contoh"}</span>
    </div>
    ${aduanData().length === 0 ? kosong("Belum ada pengaduan", SESI.aktif ? "Tabel complaints kosong untuk desa ini." : "Mode demo.") : ""}
    <div style="display:grid;gap:12px">
      ${aduanData().map((p, i) => `
        <div style="border:1px solid var(--line);border-radius:11px;padding:14px;background:var(--surface)">
          <div style="display:flex;gap:10px;align-items:center;flex-wrap:wrap">
            <b style="font-size:12.8px">${esc(p.isi)}</b>
            <span style="margin-left:auto">${pil(p.status)}</span>
          </div>
          <div style="font-size:11.5px;color:var(--ink-3);margin-top:6px">${tgl(p.tanggal)} · kategori ${esc(p.kategori)}</div>
          ${p.tanggapan ? `<div style="margin-top:10px;padding:10px 12px;background:var(--hijau-soft);border-radius:9px;font-size:12.3px;color:var(--hijau)">${esc(p.tanggapan)}</div>` : ""}
          ${!p.tanggapan ? `<div style="margin-top:10px"><button class="tombol kecil" data-aksi="tanggapi" data-idx="${i}" data-id="${p.id || ""}">Tanggapi</button></div>` : ""}
        </div>`).join("")}
    </div>
  </section>`;

V.perencanaan = () => `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px">
      <select class="sunting"><option>Tahun 2027</option><option>Tahun 2026</option></select>
      <button class="tombol utama" data-aksi="demo" data-pesan="Mode demo: usulan baru disimpan sebagai draf perencanaan.">+ Usulan kegiatan</button>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Bidang</th><th>Kegiatan</th><th class="angka">Pagu indikatif</th><th>Prioritas</th><th>Status</th></tr></thead>
        <tbody>
          ${D.rencana.map((r) => `<tr>
            <td>${esc(r.bidang)}</td><td>${esc(r.kegiatan)}</td>
            <td class="angka">${rp(r.pagu)}</td>
            <td>${r.prioritas === 1 ? '<span class="pil merah">1 · tinggi</span>' : r.prioritas === 2 ? '<span class="pil emas">2 · sedang</span>' : '<span class="pil abu">3 · biasa</span>'}</td>
            <td>${pil(r.status)}</td>
          </tr>`).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">Usulan warga masuk ke daftar ini lewat modul usulan, lalu dibahas di musyawarah desa.</div>
  </section>`;

V.indikator = () => `
  <section class="kartu">
    <h3>Indikator pembangunan</h3>
    <div class="tabel-bungkus" style="border:0">
      <table>
        <thead><tr><th>Kode</th><th>Indikator</th><th class="angka">Capaian</th><th class="angka">Target</th><th style="width:28%">Jarak ke target</th></tr></thead>
        <tbody>
          ${D.indikator.map((i) => {
            const capai = i.kode === "RTLH" ? 100 - persen(i.nilai, i.target) : persen(i.nilai, i.target);
            return `<tr>
              <td><b>${i.kode}</b></td><td>${esc(i.nama)}</td>
              <td class="angka">${i.nilai} ${i.satuan}</td><td class="angka">${i.target} ${i.satuan}</td>
              <td>${bar(Math.min(100, capai), capai >= 95 ? "" : capai >= 80 ? "emas" : "merah")}
                  <span style="font-size:11px;color:var(--ink-3)">${Math.round(capai)}% target</span></td>
            </tr>`;
          }).join("")}
        </tbody>
      </table>
    </div>
  </section>`;

V.koneksi = () => `
  <div class="grid-2">
    <section class="kartu">
      <h3>Mode data</h3>
      <p class="catatan">Aplikasi ini berjalan dalam <b>mode demo</b>: seluruh angka berasal dari berkas demo dan tidak ada data yang dikirim.
      Hubungkan ke proyek Supabase Anda untuk membaca data nyata (baca saja pada versi ini).</p>
      <div class="baris-koneksi">
        <div><label>URL proyek</label><br><input class="sunting" id="urlSupabase" style="width:100%" placeholder="https://xxxx.supabase.co" value="${esc(localStorage.getItem("ld_url") || "")}"></div>
        <div><label>Anon key</label><br><input class="sunting" id="anonSupabase" style="width:100%" placeholder="eyJhbGciOi…" value="${esc(localStorage.getItem("ld_anon") || "")}"></div>
        <div><label>Email</label><br><input class="sunting" id="emailSupabase" style="width:100%" placeholder="nama@desa.id"></div>
        <div><label>Kata sandi</label><br><input class="sunting" id="sandiSupabase" type="password" style="width:100%"></div>
        <div class="baris-aksi">
          <button class="tombol utama" data-aksi="simpan-koneksi">Simpan</button>
          <button class="tombol" data-aksi="masuk-supabase">Masuk &amp; sambungkan</button>
          ${SESI.aktif ? `<button class="tombol" data-aksi="keluar-sesi">Keluar dari data nyata</button>` : ""}
        </div>
        <div id="statusKoneksi" class="catatan">${state.statusKoneksi || ""}</div>
      </div>
    </section>
    <section class="kartu">
      <h3>Yang sudah ada di server</h3>
      <div style="display:grid;gap:9px;font-size:12.5px;color:var(--ink-2)">
        ${[["56 tabel · 6 view · 11 migrasi", "termasuk 15 tabel baru untuk LMS dan modul desa"],
           ["139 kebijakan RLS", "semua tabel kecuali spatial_ref_sys milik PostGIS"],
           ["7 RPC transaksi & sertifikat", "uang dan sertifikat hanya lewat server"],
           ["5 RPC pembelajaran", "quiz_paper, quiz_start, quiz_answer, quiz_submit, lesson_complete"],
           ["3 RPC modul desa", "letter_issue, complaint_respond, asset_dispose"],
           ["2 Edge Function", "sync-ingest (offline), verify-credential (publik)"]].map(([a, b]) => `
          <div style="display:flex;gap:10px"><span class="pil hijau" style="flex:0 0 auto">✓</span><div><b>${a}</b><div style="color:var(--ink-3);font-size:11.5px">${b}</div></div></div>`).join("")}
      </div>
      <div class="catatan" style="margin-top:14px">Versi ini sengaja baca saja dari sisi aplikasi. Semua penulisan tetap lewat RPC di server agar aturan tidak bisa dilewati dari peramban.</div>
    </section>
  </div>`;

// ---------------------------------------------------------------- panel
function panelKelas(id) {
  const k = D.kelas.find((x) => x.id === id);
  if (!k) return "";
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>${esc(k.nama)}</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        <div class="grid-kpi" style="grid-template-columns:1fr 1fr">
          ${kpi("Peserta", k.peserta + "/" + k.kapasitas, "terisi " + persen(k.peserta, k.kapasitas) + "%", "Kapasitas kelas")}
          ${kpi("Kehadiran", k.kehadiran + "%", "6 pertemuan terakhir", "Rata-rata kelas")}
        </div>
        <div>
          <b style="font-size:13px">Kemajuan materi</b>
          ${bar(k.progress, "emas")}
          <div class="catatan">${k.modul} modul · ${k.materi} materi · ${k.kuis} kuis · tutor ${esc(k.tutor)}</div>
        </div>
        <div>
          <b style="font-size:13px">Kurikulum</b>
          ${D.kurikulum.map((m) => `
            <div style="margin-top:10px;padding:10px 12px;border:1px solid var(--line);border-radius:9px">
              <b style="font-size:12.5px">${esc(m.judul)}</b>
              <div style="font-size:11.5px;color:var(--ink-3);margin-top:4px">${m.materi.length} materi · ${m.materi.filter((x) => x.selesai).length} selesai</div>
            </div>`).join("")}
        </div>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="demo" data-pesan="Mode demo: pembukaan kuis tidak dijalankan.">Buka kuis</button>
        <button class="tombol utama" data-aksi="demo" data-pesan="Mode demo: penambahan peserta tidak dijalankan.">Tambah peserta</button>
      </div>
    </div>
  </div>`;
}

function panelTransaksi(nomor) {
  const t = D.transaksi.find((x) => x.nomor === nomor);
  if (!t) return "";
  const adaJurnal = t.status === "diposting";
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>${esc(t.nomor)}</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        <div style="display:flex;gap:8px;align-items:center">${pil(t.status)}<span class="catatan">${tgl(t.tanggal)}</span></div>
        <div class="kartu" style="box-shadow:none">
          <div style="font-size:13px"><b>${esc(t.uraian)}</b></div>
          <div style="display:grid;grid-template-columns:1fr 1fr;gap:8px;margin-top:10px;font-size:12.3px;color:var(--ink-2)">
            <div>Pemohon<br><b>${esc(t.pemohon)}</b></div>
            <div>Penyetuju<br><b>${esc(t.penyetuju)}</b></div>
            <div>Rekening<br><b>${t.kode}</b></div>
            <div>Nilai<br><b>${rp(t.nilai)}</b></div>
          </div>
          ${t.catatan ? `<div style="margin-top:10px;padding:9px 11px;background:var(--merah-soft);color:var(--merah);border-radius:8px;font-size:12.2px">${esc(t.catatan)}</div>` : ""}
        </div>
        <div>
          <b style="font-size:13px">Alur status</b>
          <div style="display:flex;gap:6px;margin-top:8px;flex-wrap:wrap">
            ${["draf", "diajukan", "disetujui", "diposting"].map((s, i) => {
              const aktif = ["draf", "menunggu", "disetujui", "diposting"].indexOf(t.status) >= i;
              return `<span class="pil ${aktif ? "hijau" : "abu"}">${i + 1}. ${s}</span>${i < 3 ? '<span style="color:var(--ink-3)">→</span>' : ""}`;
            }).join("")}
          </div>
        </div>
        <div>
          <b style="font-size:13px">Jurnal buku besar</b>
          ${adaJurnal ? `
            <div class="tabel-bungkus" style="margin-top:8px">
              <table><thead><tr><th>Seq</th><th>Rekening</th><th class="angka">Debit</th><th class="angka">Kredit</th><th>Hash</th></tr></thead>
              <tbody>${D.jurnal.map((j) => `<tr><td>${j.seq}</td><td>${j.rekening}</td>
                <td class="angka">${j.debit ? rp(j.debit) : "—"}</td>
                <td class="angka">${j.kredit ? rp(j.kredit) : "—"}</td>
                <td><span class="kode">${j.hash}</span></td></tr>`).join("")}</tbody></table>
            </div>
            <div class="catatan" style="margin-top:8px">Rantai hash utuh: setiap entri menyimpan hash entri sebelumnya.</div>`
          : `<div class="catatan" style="margin-top:8px">Belum diposting. Jurnal hanya dibuat setelah transaksi disetujui.</div>`}
        </div>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="tutup-panel">Tutup</button>
        ${t.status === "menunggu" ? `<button class="tombol utama" data-aksi="demo" data-pesan="Mode demo: keputusan memakai RPC transaction_decide.">Setujui</button>` : ""}
      </div>
    </div>
  </div>`;
}

function panelTanggapi(idx) {
  const p = D.pengaduan[idx];
  if (!p) return "";
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>Tanggapi pengaduan</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        <div class="kartu" style="box-shadow:none"><b style="font-size:12.8px">${esc(p.isi)}</b>
          <div class="catatan">${tgl(p.tanggal)} · ${esc(p.kategori)}</div></div>
        <div><label style="font-size:12px;font-weight:700;color:var(--ink-2)">Tanggapan</label>
          <textarea class="sunting" id="isiTanggapan" style="width:100%;min-height:100px;margin-top:6px">Sudah kami tindak lanjuti. Petugas akan datang pekan ini.</textarea></div>
        <div><label style="font-size:12px;font-weight:700;color:var(--ink-2)">Status</label>
          <select class="sunting" id="statusTanggapan" style="width:100%;margin-top:6px">
            <option value="diproses">Diproses</option><option value="selesai">Selesai</option><option value="ditolak">Ditolak</option>
          </select></div>
        <div class="catatan">Penolakan wajib disertai alasan minimal 10 karakter — diperiksa di server.</div>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="tutup-panel">Batal</button>
        <button class="tombol utama" data-aksi="kirim-tanggapan" data-idx="${idx}" data-id="${state.panel?.id || ""}">Kirim tanggapan</button>
      </div>
    </div>
  </div>`;
}

function panelHapusBuku(id, kode) {
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>Hapus buku ${esc(kode)}</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        <div class="catatan">Aset tidak dihapus. Statusnya menjadi <b>dihapusbukukan</b>, alasannya dicatat di <span class="kode">asset_logs</span>, dan riwayatnya tetap bisa dibaca.</div>
        <div><label style="font-size:12px;font-weight:700;color:var(--ink-2)">Alasan penghapusbukuan</label>
          <textarea class="sunting" id="alasanHapus" style="width:100%;min-height:88px;margin-top:6px">Rusak berat, biaya perbaikan melebihi nilai aset.</textarea></div>
        <div class="catatan">Server menolak alasan kurang dari 5 karakter.</div>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="tutup-panel">Batal</button>
        <button class="tombol utama" data-aksi="hapusbuku-kirim" data-id="${id}" data-kode="${esc(kode)}">Hapusbukukan</button>
      </div>
    </div>
  </div>`;
}

// ---------------------------------------------------------------- render
function render() {
  const [judul, sub] = JUDUL[state.rute] || JUDUL.ringkasan;
  const nav = NAV.map((g) => `
    <div class="nav-label">${g.grup}</div>
    ${g.item.map((i) => `
      <div class="nav">
        <a data-aksi="pergi" data-rute="${i.rute}" class="${state.rute === i.rute ? "aktif" : ""}">
          <span style="width:16px;text-align:center;opacity:.9">${i.ikon}</span>${i.label}
          ${i.lencana ? `<span class="lencana ${i.emas ? "emas" : ""}">${i.lencana}</span>` : ""}
        </a>
      </div>`).join("")}`).join("");

  document.getElementById("sidebar").innerHTML = `
    <div class="brand"><div class="lambang">LD</div><div><b>Lentera Desa</b><small>Manajemen PKBM & desa</small></div></div>
    ${nav}
    <div class="kaki">${SESI.aktif
      ? `Data nyata · ${esc(SESI.email)}<br>tulis lewat app-api → RPC`
      : "Mode demo · data contoh<br>belum tersambung"}</div>`;

  document.getElementById("topbar").innerHTML = `
    <div><h1>${judul}</h1><div class="sub">${sub}</div></div>
    <div class="kanan">
      ${SESI.aktif
        ? `<span class="pil hijau" data-aksi="pergi" data-rute="koneksi" style="cursor:pointer">Data nyata · ${esc(SESI.email || "masuk")}</span>`
        : `<span class="pil abu" data-aksi="pergi" data-rute="koneksi" style="cursor:pointer">Mode demo</span>`}
      <select class="pilih-desa"><option>${SESI.aktif ? "Supabase · " + (NYATA.surat.length + NYATA.pengaduan.length + NYATA.aset.length) + " baris" : DESA.nama}</option></select>
      <div class="chip-user"><div class="av">${DESA.pengguna.inisial}</div>
        <div><b>${DESA.pengguna.nama}</b><small>${DESA.pengguna.peran}</small></div></div>
    </div>`;

  document.getElementById("isi").innerHTML = (V[state.rute] || V.ringkasan)();

  document.getElementById("panel").innerHTML =
    state.panel?.jenis === "kelas" ? panelKelas(state.panel.id)
    : state.panel?.jenis === "transaksi" ? panelTransaksi(state.panel.nomor)
    : state.panel?.jenis === "tanggapi" ? panelTanggapi(state.panel.idx)
    : state.panel?.jenis === "hapusbuku" ? panelHapusBuku(state.panel.id, state.panel.kode)
    : "";

  const fk = document.getElementById("filterKelas");
  if (fk) fk.addEventListener("change", (e) => { state.filterKelas = e.target.value; render(); });
}

// ---------------------------------------------------------------- interaksi
let jamToast;
function toast(pesan) {
  const el = document.getElementById("toast");
  el.textContent = pesan;
  el.classList.add("tampil");
  clearTimeout(jamToast);
  jamToast = setTimeout(() => el.classList.remove("tampil"), 2600);
}

document.addEventListener("click", (e) => {
  const el = e.target.closest("[data-aksi]");
  if (!el) return;
  const aksi = el.dataset.aksi;

  if (aksi === "pergi") { state.rute = el.dataset.rute; state.panel = null; render(); window.scrollTo(0, 0); }
  else if (aksi === "lipat") {
    const t = document.getElementById(el.dataset.target);
    if (t) t.style.display = t.style.display === "none" ? "" : "none";
  }
  else if (aksi === "demo") toast(el.dataset.pesan || "Mode demo: aksi tidak dikirim ke server.");
  else if (aksi === "buka-kelas") { state.panel = { jenis: "kelas", id: el.dataset.id }; render(); }
  else if (aksi === "buka-transaksi") { state.panel = { jenis: "transaksi", nomor: el.dataset.nomor }; render(); }
  else if (aksi === "tanggapi") {
    state.panel = { jenis: "tanggapi", idx: Number(el.dataset.idx), id: el.dataset.id || "" };
    render();
  }
  else if (aksi === "tutup-panel") { state.panel = null; render(); }
  else if (aksi === "lihat-soal") {
    state.rute = "kuis"; render();
    toast("Bank soal ditampilkan di panel kanan (tampilan staf).");
  }
  else if (aksi === "kirim-tanggapan") {
    const isi = document.getElementById("isiTanggapan")?.value.trim() || "";
    const status = document.getElementById("statusTanggapan")?.value || "diproses";
    if (status === "ditolak" && isi.length < 10) { toast("Penolakan wajib disertai alasan minimal 10 karakter."); return; }
    const id = el.dataset.id || "";
    if (SESI.aktif && id) {
      aksiNyata("complaint.respond", { p_complaint_id: id, p_tanggapan: isi, p_status: status });
      return;
    }
    state.panel = null; render();
    toast("Mode demo: tanggapan tervalidasi klien. Di server, aturan yang sama diperiksa ulang oleh complaint_respond().");
  }
  else if (aksi === "terbitkan-surat") {
    const id = el.dataset.id || "";
    if (SESI.aktif && id) { aksiNyata("letter.issue", { p_letter_id: id }); return; }
    toast(`Mode demo: nomor surat "${el.dataset.perihal}" akan dibuat server (K-035/2026).`);
  }
  else if (aksi === "hapusbuku") {
    const id = el.dataset.id || "";
    if (SESI.aktif && id) {
      state.panel = { jenis: "hapusbuku", id, kode: el.dataset.kode };
      render();
      return;
    }
    toast(`Mode demo: ${el.dataset.kode} akan dihapusbukukan lewat asset_dispose() dan alasannya dicatat.`);
  }
  else if (aksi === "hapusbuku-kirim") {
    const alasan = document.getElementById("alasanHapus")?.value.trim() || "";
    if (alasan.length < 5) { toast("Alasan wajib diisi minimal 5 karakter."); return; }
    aksiNyata("asset.dispose", { p_asset_id: el.dataset.id, p_alasan: alasan });
  }
  else if (aksi === "simpan-koneksi") {
    const url = document.getElementById("urlSupabase")?.value.trim() || "";
    const anon = document.getElementById("anonSupabase")?.value.trim() || "";
    localStorage.setItem("ld_url", url); localStorage.setItem("ld_anon", anon);
    toast("Alamat dan kunci disimpan di peramban ini saja.");
  }
  else if (aksi === "masuk-supabase") { ujiKoneksi(); }
  else if (aksi === "keluar-sesi") {
    sessionStorage.removeItem("ld_token"); sessionStorage.removeItem("ld_email");
    SESI.token = ""; SESI.email = ""; NYATA.surat = []; NYATA.pengaduan = []; NYATA.aset = [];
    NYATA.dimuat = false; state.statusKoneksi = ""; render(); toast("Kembali ke mode demo.");
  }
});

document.addEventListener("click", (e) => {
  if (e.target.classList && e.target.classList.contains("tirai")) { state.panel = null; render(); }
});

async function ujiKoneksi() {
  const url = document.getElementById("urlSupabase")?.value.trim().replace(/\/$/, "") || "";
  const anon = document.getElementById("anonSupabase")?.value.trim() || "";
  const email = document.getElementById("emailSupabase")?.value.trim() || "";
  const sandi = document.getElementById("sandiSupabase")?.value || "";
  const tulisStatus = (html) => {
    state.statusKoneksi = html;
    const el = document.getElementById("statusKoneksi");
    if (el) el.innerHTML = html;
  };
  if (!url || !anon) { tulisStatus("Isi URL proyek dan anon key lebih dulu."); return; }
  tulisStatus("Menghubungi server…");
  try {
    const r = await fetch(`${url}/auth/v1/token?grant_type=password`, {
      method: "POST",
      headers: { "content-type": "application/json", apikey: anon },
      body: JSON.stringify({ email, password: sandi }),
    });
    const j = await r.json();
    if (!r.ok) throw new Error(j.error_description || j.msg || "login gagal");
    SESI.url = url; SESI.anon = anon; SESI.token = j.access_token; SESI.email = email;
    sessionStorage.setItem("ld_token", j.access_token);
    sessionStorage.setItem("ld_email", email);
    await muatNyata();
    tulisStatus(`Terhubung sebagai <b>${esc(email)}</b>.<br>
      Terbaca lewat RLS: <b>${NYATA.surat.length} surat</b>, <b>${NYATA.pengaduan.length} pengaduan</b>,
      <b>${NYATA.aset.length} aset</b>.${NYATA.galat ? `<br><span style="color:var(--merah)">${esc(NYATA.galat)}</span>` : ""}<br>
      <span style="color:var(--ink-3)">Tombol tulis sekarang memanggil Edge Function <span class="kode">app-api</span> → RPC; tidak ada INSERT dari peramban.</span>`);
    render();
  } catch (err) {
    tulisStatus(`<span style="color:var(--merah)">Gagal: ${esc(err.message)}</span>`);
  }
}

render();
