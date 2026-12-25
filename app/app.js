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

// -------------------------------------------- v0.7 · graf kompetensi & SKK
// Kode kompetensi di sini sama dengan yang benar-benar ada di migrasi v0.7
// (LIT-01, LIT-02, NUM-01, DIG-01, FIN-01) supaya layar demo dan layar nyata
// berbicara tentang hal yang sama.
Object.assign(D, {
  kerangka: {
    nama: "Kerangka Kompetensi PKBM Fase D",
    dasar: "Permendikdasmen 13/2025 · BSKAP 046/H/KR/2025",
    versi: "1",
    berlaku: "2025-07-01",
  },
  kompetensi: [
    {
      kode: "LIT-01", nama: "Membaca teks sederhana", fase: "D", mapel: "Bahasa Indonesia",
      elemen: "Membaca & memirsa", skk: 2, indikator: 3, tercapai: 27, peserta: 34,
      rubrik: [
        "Masih mengeja suku kata, kalimat utuh belum terbaca",
        "Membaca lancar, pemahaman isi belum tepat",
        "Membaca lancar dan menjelaskan isi teks dengan tepat",
        "Menjelaskan isi serta menilai maksud dan keandalan penulis",
      ],
    },
    {
      kode: "LIT-02", nama: "Menulis kalimat sederhana", fase: "D", mapel: "Bahasa Indonesia",
      elemen: "Menulis", skk: 1.5, indikator: 2, tercapai: 21, peserta: 34,
      rubrik: [
        "Menulis kata lepas, ejaan belum konsisten",
        "Menulis kalimat sederhana, tanda baca sebagian tepat",
        "Menulis paragraf pendek dengan ejaan dan tanda baca tepat",
        "Menulis paragraf padu dan menyunting tulisan sendiri",
      ],
    },
    {
      kode: "NUM-01", nama: "Operasi hitung dasar", fase: "D", mapel: "Matematika",
      elemen: "Bilangan", skk: 2, indikator: 3, tercapai: 24, peserta: 34,
      rubrik: [
        "Menghitung satuan dengan bantuan jari/benda",
        "Menghitung penjumlahan dan pengurangan bilangan puluhan",
        "Menghitung operasi campuran dan menerapkannya pada belanja harian",
        "Menyusun soal cerita dan memeriksa kembali hasil hitungannya",
      ],
    },
    {
      kode: "DIG-01", nama: "Menggunakan ponsel untuk layanan publik", fase: "D",
      mapel: "Literasi digital", elemen: "Kewargaan digital", skk: 1, indikator: 2, tercapai: 18, peserta: 42,
      rubrik: [
        "Belum berani membuka aplikasi sendiri",
        "Membuka aplikasi dengan pendampingan tutor",
        "Mengurus layanan publik lewat ponsel secara mandiri",
        "Membantu warga lain mengurus layanan dan menjelaskan langkahnya",
      ],
    },
    {
      kode: "FIN-01", nama: "Mencatat pemasukan dan pengeluaran rumah tangga", fase: "D",
      mapel: "Keterampilan hidup", elemen: "Literasi finansial", skk: 1.5, indikator: 2, tercapai: 12, peserta: 21,
      rubrik: [
        "Menyimpan nota tanpa mencatat",
        "Mencatat pemasukan dan pengeluaran tanpa rekap",
        "Mencatat dan merekap kas mingguan dengan benar",
        "Menyusun anggaran bulanan dan menjelaskan selisihnya",
      ],
    },
  ],
  portofolio: [
    { id: "", peserta: "Siti Rohmah", kelas: "Paket B", kompetensi: "LIT-01", jenis: "foto", isi: "Foto halaman bacaan + catatan pinggir", tanggal: "2026-12-23", status: "dinilai", level: 3 },
    { id: "", peserta: "Ahmad Fauzi", kelas: "Paket B", kompetensi: "NUM-01", jenis: "teks", isi: "Perhitungan belanja warung selama sepekan", tanggal: "2026-12-23", status: "dinilai", level: 4 },
    { id: "", peserta: "Nur Aini", kelas: "Paket C", kompetensi: "LIT-02", jenis: "teks", isi: "Surat izin untuk orang tua", tanggal: "2026-12-22", status: "dinilai", level: 2 },
    { id: "", peserta: "Wulan Sari", kelas: "Menjahit", kompetensi: "FIN-01", jenis: "proyek", isi: "Buku kas jahitan bulan Desember", tanggal: "2026-12-22", status: "menunggu", level: 0 },
    { id: "", peserta: "Rizky Maulana", kelas: "Literasi Digital", kompetensi: "DIG-01", jenis: "video", isi: "Rekaman layar mengurus surat lewat ponsel", tanggal: "2026-12-21", status: "menunggu", level: 0 },
  ],
  kredit: [
    { id: "", tanggal: "2026-12-24", peserta: "Siti Rohmah", kompetensi: "LIT-01", skk: 2, dasar: "kelas", oleh: "Bu Retno", catatan: "Terbit ulang sesudah asesmen akhir tuntas", terbitUlang: true },
    { id: "", tanggal: "2026-12-24", peserta: "Siti Rohmah", kompetensi: "LIT-01", skk: -2, dasar: "kelas", oleh: "Bu Retno", catatan: "Pembalik entri 2026-12-23 — SKK terbit sebelum asesmen akhir", pembalik: true },
    { id: "", tanggal: "2026-12-23", peserta: "Siti Rohmah", kompetensi: "LIT-01", skk: 2, dasar: "kelas", oleh: "Bu Retno", catatan: "Bukti level 3", dibalik: true },
    { id: "", tanggal: "2026-12-23", peserta: "Ahmad Fauzi", kompetensi: "NUM-01", skk: 2, dasar: "kelas", oleh: "Bu Retno", catatan: "Bukti level 4" },
    { tanggal: "2026-12-18", peserta: "Wulan Sari", kompetensi: "FIN-01", skk: 1.5, dasar: "rpl", oleh: "Pak Anwar", catatan: "Klaim RPL diterima: enam tahun mengelola kas jahitan" },
  ],
  rpl: [
    { pemohon: "Wulan Sari", kompetensi: "FIN-01", sumber: "Enam tahun mencatat kas usaha jahitan", status: "diterima", penilai: "Pak Anwar", catatan: "Portofolio buku kas 2024–2026 diperiksa", tanggal: "2026-12-18" },
    { pemohon: "Bagas Pratama", kompetensi: "DIG-01", sumber: "Mengelola ponsel untuk jualan online dua tahun", status: "diajukan", penilai: "", catatan: "", tanggal: "2026-12-22" },
    { pemohon: "Joko Susilo", kompetensi: "NUM-01", sumber: "Menghitung kas warung", status: "ditolak", penilai: "Bu Retno", catatan: "Bukti belum memadai: tidak ada catatan tertulis", tanggal: "2026-12-15" },
  ],
  pustaka: [
    { id: "", judul: "Paket B · Modul Literasi", penulis: "Kemendikdasmen", jenis: "buku", bahasa: "id", stok: 12, aksesibilitas: ["teks_besar"], halaman: 148 },
    { id: "", judul: "Paket B · Modul Numerasi", penulis: "Kemendikdasmen", jenis: "buku", bahasa: "id", stok: 8, aksesibilitas: ["teks_besar"], halaman: 132 },
    { id: "", judul: "Berhitung untuk Hidup Sehari-hari", penulis: "BSKAP", jenis: "ebook", bahasa: "id", stok: 0, aksesibilitas: ["audio", "teks_besar"], halaman: 96 },
    { id: "", judul: "Cerita Rakyat Jawa Timur", penulis: "Balai Bahasa Jatim", jenis: "audio", bahasa: "id", stok: 0, aksesibilitas: ["audio"], halaman: 0 },
    { id: "", judul: "Simulasi Layanan Publik lewat Ponsel", penulis: "PKBM Sumbermakmur", jenis: "video", bahasa: "id", stok: 0, aksesibilitas: ["teks", "audio"], halaman: 0 },
  ],
  pinjaman: [
    { judul: "Paket B · Modul Literasi", peminjam: "Siti Rohmah", mulai: "2026-12-20", tempo: "2027-01-03", status: "dipinjam" },
    { judul: "Paket B · Modul Numerasi", peminjam: "Ahmad Fauzi", mulai: "2026-12-10", tempo: "2026-12-24", status: "dipinjam" },
  ],
  rapor: [
    {
      peserta: "Siti Rohmah", kelas: "Paket B — Kejar Kesetaraan", nis: "PB-2026-014", wali: "Bu Retno",
      baris: [
        { kode: "LIT-01", kompetensi: "Membaca teks sederhana", skk: 2, level: 3, tercapai: true },
        { kode: "LIT-02", kompetensi: "Menulis kalimat sederhana", skk: 1.5, level: 2, tercapai: false },
        { kode: "NUM-01", kompetensi: "Operasi hitung dasar", skk: 2, level: 3, tercapai: true },
        { kode: "DIG-01", kompetensi: "Menggunakan ponsel untuk layanan publik", skk: 1, level: 3, tercapai: true },
        { kode: "FIN-01", kompetensi: "Mencatat pemasukan dan pengeluaran rumah tangga", skk: 1.5, level: 1, tercapai: false },
      ],
    },
  ],
});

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
  diajukan: ["emas", "diajukan"], dibatalkan: ["abu", "dibatalkan"],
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
  {
    grup: "Kompetensi & SKK", item: [
      { rute: "kompetensi", label: "Graf kompetensi", ikon: "◎" },
      { rute: "portofolio", label: "Portofolio bukti", ikon: "❑", lencana: "2", emas: true },
      { rute: "penilaian", label: "Penilaian rubrik", ikon: "✎" },
      { rute: "kredit", label: "Buku kredit SKK", ikon: "◍" },
      { rute: "rpl", label: "RPL & pengalaman", ikon: "↺" },
      { rute: "rapor", label: "Rapor kompetensi", ikon: "▤" },
      { rute: "pustaka", label: "Perpustakaan", ikon: "❏" },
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
  kompetensi: ["Graf kompetensi", "Kerangka Fase D, indikator ketercapaian, dan rubrik 4 level"],
  portofolio: ["Portofolio bukti", "Bukti belajar peserta: teks, foto, video, audio, proyek, sensor"],
  penilaian: ["Penilaian rubrik", "Verdict tutor atas bukti — level 3 ke atas berarti tercapai"],
  kredit: ["Buku kredit SKK", "Satuan kredit kompetensi: append-only, tidak bisa diubah"],
  rpl: ["RPL & pengalaman", "Rekognisi pembelajaran lampau dengan bukti dan keputusan penilai"],
  rapor: ["Rapor kompetensi", "Capaian per kompetensi beserta SKK dan level rubrik"],
  pustaka: ["Perpustakaan", "Katalog buku/ebook/audio/video, peminjaman, dan progres baca"],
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

const NYATA = {
  surat: [], pengaduan: [], aset: [], kuis: [],
  transaksi: [], sertifikat: [], tahunAnggaran: [], mataAnggaran: [], pendaftaran: [],
  rapor: [], progres: [], pustaka: [], evidence: [], klaim: [],
  kompetensiGalat: "", galat: "", dimuat: false,
};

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
    try {
      const rk = await fetch(
        SESI.url + "/rest/v1/quizzes?select=id,judul,jenis,nilai_lulus,waktu_menit&aktif=eq.true&order=judul.asc&limit=100",
        { headers: kepalaNyata() },
      );
      NYATA.kuis = rk.ok
        ? (await rk.json()).map((r) => ({
            id: r.id, judul: r.judul, jenis: r.jenis,
            nilaiLulus: Number(r.nilai_lulus || 70), waktu: r.waktu_menit,
          }))
        : [];
    } catch { NYATA.kuis = []; }
    try {
      const [rt, rc, ry, rl, re, rr] = await Promise.all([
        fetch(SESI.url + "/rest/v1/transactions?select=id,nomor_dokumen,tanggal,uraian,nilai,status,catatan_status&order=tanggal.desc&limit=100", { headers: kepalaNyata() }),
        fetch(SESI.url + "/rest/v1/credentials?select=id,nomor,judul,status,issued_at,revoke_reason,resident_id&order=issued_at.desc&limit=100", { headers: kepalaNyata() }),
        fetch(SESI.url + "/rest/v1/budget_years?select=id,tahun,status&order=tahun.desc&limit=20", { headers: kepalaNyata() }),
        fetch(SESI.url + "/rest/v1/budget_lines?select=id,budget_year_id,kode_rekening,uraian,pagu&order=kode_rekening.asc&limit=300", { headers: kepalaNyata() }),
        fetch(SESI.url + "/rest/v1/enrollments?select=id,resident_id,status&status=eq.aktif&limit=200", { headers: kepalaNyata() }),
        fetch(SESI.url + "/rest/v1/residents?select=id,nama&limit=400", { headers: kepalaNyata() }),
      ]);
      NYATA.transaksi = rt.ok ? (await rt.json()).map((r) => ({
        id: r.id, nomor: r.nomor_dokumen, tanggal: r.tanggal || "2026-01-01",
        uraian: r.uraian, nilai: Number(r.nilai || 0), status: r.status,
        catatan: r.catatan_status || "",
      })) : [];
      NYATA.tahunAnggaran = ry.ok ? await ry.json() : [];
      NYATA.mataAnggaran = rl.ok ? (await rl.json()).map((r) => ({
        id: r.id, tahunId: r.budget_year_id, kode: r.kode_rekening, uraian: r.uraian, pagu: Number(r.pagu || 0),
      })) : [];
      const namaWarga = new Map();
      if (rr.ok) for (const r of await rr.json()) namaWarga.set(r.id, r.nama);
      NYATA.pendaftaran = re.ok ? (await re.json()).map((r) => ({
        id: r.id, nama: namaWarga.get(r.resident_id) || "Peserta",
      })) : [];
      NYATA.sertifikat = rc.ok ? (await rc.json()).map((r) => ({
        id: r.id, nomor: r.nomor, judul: r.judul, status: r.status,
        terbit: String(r.issued_at || "").slice(0, 10), catatan: r.revoke_reason || "",
        nama: namaWarga.get(r.resident_id) || "—",
      })) : [];
    } catch { /* data tambahan bersifat pelengkap; layar tetap memakai data contoh */ }
    await muatKompetensiNyata();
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
// Pemanggil aksi untuk alur bertahap (mis. kuis: naskah → jawab → kumpul).
// Tidak menutup panel dan tidak memuat ulang seluruh data seperti aksiNyata().
async function panggilAksi(nama, params) {
  const r = await fetch(SESI.url + "/functions/v1/app-api", {
    method: "POST",
    headers: { ...kepalaNyata(), "content-type": "application/json" },
    body: JSON.stringify({ action: nama, params }),
  });
  let j = { ok: false, error: "respons tidak terbaca (" + r.status + ")" };
  try { j = await r.json(); } catch { /* pesan bawaan dipakai */ }
  return j;
}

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
const transaksiData = () => (SESI.aktif ? NYATA.transaksi : D.transaksi);
const sertifikatData = () => (SESI.aktif ? NYATA.sertifikat : D.sertifikat);

function kosong(judul, ket) {
  return `<div class="kosong"><b style="display:block;color:var(--ink-2);margin-bottom:4px">${judul}</b>${ket}</div>`;
}

// ---------------------------------------------------------------- tampilan
const state = { rute: "ringkasan", panel: null, kuisTerbuka: 0 };

const V = {};

// ------------------------------------------- v0.7 · sumber data layar kompetensi
// Mode demo: data contoh di berkas ini. Mode nyata: baris yang benar-benar
// terbaca lewat RLS (view v_competency_report / v_competency_progress, tabel
// library_items, evidence, rpl_claims). Bila belum ada baris, jatuh ke contoh.
const buktiData = () => {
  if (SESI.aktif && NYATA.evidence.length) {
    return NYATA.evidence.map((e) => ({
      id: e.id,
      peserta: e.peserta || "—",
      kelas: "—",
      kompetensi: e.kode || (e.competency_id ? String(e.competency_id).slice(0, 8) : "—"),
      jenis: e.jenis,
      isi: e.catatan || (e.sha256 ? "berkas sha256 " + String(e.sha256).slice(0, 12) + "…" : "—"),
      tanggal: String(e.uploaded_at || "").slice(0, 10),
      status: e.level_rubrik ? "dinilai" : "menunggu",
      level: e.level_rubrik || 0,
    }));
  }
  return D.portofolio;
};

const pustakaData = () => {
  if (SESI.aktif && NYATA.pustaka.length) {
    return NYATA.pustaka.map((i) => ({
      id: i.id,
      judul: i.judul,
      penulis: i.penulis || "—",
      jenis: i.jenis,
      bahasa: i.bahasa || "id",
      stok: Number(i.stok_fisik || 0),
      aksesibilitas: i.aksesibilitas || [],
      halaman: Number(i.halaman || 0),
    }));
  }
  return D.pustaka;
};

const raporData = () => {
  if (SESI.aktif && NYATA.rapor.length) {
    const peta = new Map();
    for (const r of NYATA.rapor) {
      if (!peta.has(r.enrollment_id)) {
        peta.set(r.enrollment_id, {
          peserta: r.peserta, kelas: r.kelas || "—", nis: String(r.enrollment_id).slice(0, 8),
          wali: "—", baris: [],
        });
      }
      peta.get(r.enrollment_id).baris.push({
        kode: r.kode, kompetensi: r.kompetensi, skk: Number(r.skk || 0),
        level: r.level_rubrik || 0, tercapai: Boolean(r.tercapai),
        skkDiperoleh: Number(r.skk_diperoleh || 0),
      });
    }
    return [...peta.values()];
  }
  return D.rapor;
};

// ------------------------------------------- v0.7 · layar graf kompetensi
V.kompetensi = () => `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:14px">
      <div style="flex:1">
        <h3 style="margin:0 0 2px">${esc(D.kerangka.nama)}</h3>
        <div class="catatan">${esc(D.kerangka.dasar)} · versi ${esc(D.kerangka.versi)} · berlaku ${tgl(D.kerangka.berlaku)}</div>
      </div>
      <button class="tombol" data-aksi="demo" data-pesan="Kerangka nasional hanya dibaca. Versi desa dibuat lewat tabel competency_frameworks (kepala PKBM / admin desa).">+ Versi desa</button>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Kode</th><th>Kompetensi</th><th>Fase</th><th>Mapel · elemen</th><th class="angka">SKK</th><th>Capaian</th><th></th></tr></thead>
        <tbody>
          ${D.kompetensi.map((k) => `<tr>
            <td><b>${esc(k.kode)}</b></td>
            <td>${esc(k.nama)}<div style="font-size:11px;color:var(--ink-3)">${k.indikator} indikator ketercapaian</div></td>
            <td>${esc(k.fase)}</td>
            <td>${esc(k.mapel)}<div style="font-size:11px;color:var(--ink-3)">${esc(k.elemen)}</div></td>
            <td class="angka">${k.skk}</td>
            <td>${bar(persen(k.tercapai, k.peserta))}<span style="font-size:11px;color:var(--ink-3)">${k.tercapai}/${k.peserta} peserta</span></td>
            <td><button class="tombol kecil" data-aksi="lipat" data-target="rub-${esc(k.kode)}">Rubrik</button></td>
          </tr>
          <tr id="rub-${esc(k.kode)}" style="display:none"><td colspan="7" style="background:#faf7f0">
            <div style="font-size:12px;font-weight:600;margin-bottom:6px">Rubrik 4 level — ${esc(k.kode)}</div>
            ${k.rubrik.map((d, i) => `<div style="display:flex;gap:10px;align-items:flex-start;padding:3px 0;font-size:12px">
              <span class="pil ${i + 1 >= 3 ? "hijau" : i + 1 === 2 ? "emas" : "merah"}">level ${i + 1}</span>
              <span>${esc(d)}</span></div>`).join("")}
            <div class="catatan" style="margin-top:6px">Level 3 ke atas dinilai <b>tercapai</b>. SKK terbit hanya setelah ada bukti yang dinilai dengan rubrik ini.</div>
          </td></tr>`).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">Kompetensi dan pemetaan kelas diambil dari kurikulum Fase D (Paket B) dan keterampilan hidup PKBM; beban SKK menempel pada pemetaan kelas, bukan pada kompetensi.</div>
  </section>`;

V.portofolio = () => {
  const data = buktiData();
  const menunggu = data.filter((p) => p.status === "menunggu").length;
  return `
  <div class="kpi-baris" style="margin-bottom:14px">
    ${kpi("Bukti terkumpul", String(data.length), "", "portofolio peserta didik")}
    ${kpi("Menunggu penilaian", String(menunggu), "", "perlu verdict tutor", menunggu ? "naik" : "")}
    ${kpi("Sudah dinilai", String(data.length - menunggu), "", "punya catatan rubrik")}
  </div>
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px;justify-content:space-between">
      <div class="catatan" style="flex:1">Bukti belajar: teks, foto, video, audio, sensor lapangan, atau proyek. Berkas wajib disertai sha256; bukti teks wajib bercatatan minimal 10 karakter.</div>
      <button class="tombol" data-aksi="pergi" data-rute="penilaian">Tilai sekarang</button>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Peserta</th><th>Kompetensi</th><th>Jenis</th><th>Bukti</th><th>Tanggal</th><th>Status</th><th></th></tr></thead>
        <tbody>
          ${data.map((p, i) => `<tr>
            <td><b>${esc(p.peserta)}</b><div style="font-size:11px;color:var(--ink-3)">${esc(p.kelas)}</div></td>
            <td>${esc(p.kompetensi)}</td>
            <td><span class="pil abu">${esc(p.jenis)}</span></td>
            <td style="max-width:280px">${esc(p.isi)}</td>
            <td>${p.tanggal ? tgl(p.tanggal) : "—"}</td>
            <td>${p.status === "dinilai"
              ? `<span class="pil ${p.level >= 3 ? "hijau" : p.level === 2 ? "emas" : "merah"}">level ${p.level}${p.level >= 3 ? " · tercapai" : ""}</span>`
              : `<span class="pil emas">menunggu</span>`}</td>
            <td>${p.status === "menunggu"
              ? `<button class="tombol kecil" data-aksi="nilai-bukti" data-id="${esc(p.id || "")}" data-idx="${i}">Nilai</button>`
              : `<span style="font-size:11px;color:var(--ink-3)">terkunci</span>`}</td>
          </tr>`).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">Satu bukti dinilai tepat satu kali. Bila hasilnya belum memadai, peserta mengunggah bukti baru — bukan menimpa penilaian lama.</div>
  </section>`;
};

V.penilaian = () => {
  const menunggu = buktiData().filter((p) => p.status === "menunggu");
  return `
  <div class="grid-2">
    <section class="kartu">
      <h3>Menunggu verdict</h3>
      ${menunggu.length ? `<div class="tabel-bungkus" style="border:0">
        <table>
          <thead><tr><th>Peserta</th><th>Kompetensi</th><th>Bukti</th><th></th></tr></thead>
          <tbody>
            ${menunggu.map((p, i) => `<tr>
              <td><b>${esc(p.peserta)}</b></td>
              <td>${esc(p.kompetensi)}</td>
              <td style="max-width:220px">${esc(p.isi)}</td>
              <td><button class="tombol kecil utama" data-aksi="nilai-bukti" data-id="${esc(p.id || "")}" data-idx="${i}">Nilai</button></td>
            </tr>`).join("")}
          </tbody>
        </table>
      </div>` : `<div class="catatan">Tidak ada bukti yang menunggu penilaian.</div>`}
    </section>
    <section class="kartu">
      <h3>Aturan penilaian</h3>
      <ol style="font-size:12.5px;line-height:1.7;color:var(--ink-2);padding-left:18px;margin:0">
        <li>Bukti dinilai dengan rubrik kompetensi yang bersangkutan, level 1–4.</li>
        <li>Level 3 ke atas berarti <b>tercapai</b>; di bawahnya berarti belum.</li>
        <li>Hanya staf PKBM (kepala, tutor, kader, admin desa) yang boleh menilai.</li>
        <li>Peserta selalu bisa membaca rubrik dan catatan penilai.</li>
        <li>Kredit SKK baru terbit setelah verdict tercapai — dan tidak bisa diubah, hanya dibalik dengan entri baru.</li>
      </ol>
      <div class="catatan" style="margin-top:10px">Penilaian dijalankan RPC <span class="kode">verdict_record</span> lewat Edge Function <span class="kode">app-api</span>; peran diperiksa ulang di dalam database.</div>
    </section>
  </div>`;
};

V.kredit = () => {
  const total = D.kredit.reduce((a, k) => a + k.skk, 0);
  const kelas = D.kredit.filter((k) => k.dasar === "kelas").reduce((a, k) => a + k.skk, 0);
  const rpl = D.kredit.filter((k) => k.dasar === "rpl").reduce((a, k) => a + k.skk, 0);
  return `
  <div class="kpi-baris" style="margin-bottom:14px">
    ${kpi("SKK terbit", total.toFixed(2), "", "seluruh peserta")}
    ${kpi("Dari kelas", kelas.toFixed(2), "", "bukti dinilai rubrik")}
    ${kpi("Dari RPL", rpl.toFixed(2), "", "rekognisi pengalaman")}
    ${kpi("Entri buku kredit", String(D.kredit.length), "", "append-only")}
    ${kpi("Entri pembalik", String(D.kredit.filter((k) => k.pembalik).length), "", "koreksi tanpa hapus")}
  </div>
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px;justify-content:space-between">
      <div class="catatan" style="flex:1">Buku kredit bersifat <b>append-only</b>: UPDATE dan DELETE ditolak trigger database. Koreksi dilakukan dengan menerbitkan <b>entri pembalik</b> (RPC <span class="kode">credit_reverse</span>) — alasan wajib, nilainya harus kebalikan tepat, dan sesudah dibalik SKK baru boleh terbit ulang.</div>
      <button class="tombol utama" data-aksi="demo" data-pesan="Penerbitan SKK memakai RPC credit_award; syaratnya bukti yang dinilai tercapai (atau klaim RPL diterima).">Terbitkan SKK</button>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Tanggal</th><th>Peserta</th><th>Kompetensi</th><th class="angka">SKK</th><th>Dasar</th><th>Diputuskan</th><th>Catatan</th><th>Koreksi</th></tr></thead>
        <tbody>
          ${D.kredit.map((k, i) => `<tr>
            <td>${tgl(k.tanggal)}</td>
            <td><b>${esc(k.peserta)}</b></td>
            <td>${esc(k.kompetensi)}</td>
            <td class="angka"><b>${k.skk.toFixed(2)}</b></td>
            <td>${pil(k.dasar)}</td>
            <td>${esc(k.oleh)}</td>
            <td style="max-width:260px;font-size:12px;color:var(--ink-2)">${esc(k.catatan)}</td>
            <td>${k.pembalik
              ? `<span style="font-size:11px;color:var(--merah);font-weight:700">pembalik</span>`
              : k.dibalik
                ? `<span style="font-size:11px;color:var(--ink-3)">sudah dibalik</span>`
                : `<button class="tombol kecil" data-aksi="balik-kredit" data-id="${esc(k.id || "")}" data-idx="${i}">Balikkan</button>`}</td>
          </tr>`).join("")}
        </tbody>
      </table>
    </div>
  </section>`;
};

V.rpl = () => `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px;justify-content:space-between">
      <div class="catatan" style="flex:1">Rekognisi pembelajaran lampau: pengalaman kerja, pelatihan, atau belajar mandiri diakui sebagai capaian kompetensi — bila bukti dan sumbernya diperiksa penilai.</div>
      <button class="tombol" data-aksi="demo" data-pesan="Pengajuan klaim memakai RPC rpl_claim_submit atas nama warga yang login.">+ Ajukan klaim</button>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Pemohon</th><th>Kompetensi</th><th>Sumber pengalaman</th><th>Tanggal</th><th>Status</th><th>Penilai</th><th></th></tr></thead>
        <tbody>
          ${D.rpl.map((r, i) => `<tr>
            <td><b>${esc(r.pemohon)}</b></td>
            <td>${esc(r.kompetensi)}</td>
            <td style="max-width:280px;font-size:12px">${esc(r.sumber)}</td>
            <td>${tgl(r.tanggal)}</td>
            <td>${pil(r.status)}${r.catatan ? `<div style="font-size:11px;color:var(--ink-3);max-width:220px">${esc(r.catatan)}</div>` : ""}</td>
            <td>${esc(r.penilai || "—")}</td>
            <td>${r.status === "diajukan"
              ? `<button class="tombol kecil" data-aksi="putuskan-rpl" data-idx="${i}">Putuskan</button>`
              : `<span style="font-size:11px;color:var(--ink-3)">selesai</span>`}</td>
          </tr>`).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">Penolakan wajib disertai alasan minimal 10 karakter. Klaim yang diterima menjadi dasar pemberian SKK dengan dasar <span class="kode">rpl</span>.</div>
  </section>`;

V.rapor = () => {
  const daftar = raporData();
  return `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:14px;justify-content:space-between">
      <div class="catatan" style="flex:1">Rapor kompetensi: capaian per kompetensi beserta SKK, level rubrik, dan status ketercapaian — bahan cetak untuk wali dan arsip PKBM.</div>
      <button class="tombol" data-aksi="cetak">Cetak rapor</button>
    </div>
    ${daftar.map((r) => {
      const total = r.baris.reduce((a, b) => a + (b.skkDiperoleh ?? (b.tercapai ? b.skk : 0)), 0);
      const maks = r.baris.reduce((a, b) => a + b.skk, 0);
      const tercapai = r.baris.filter((b) => b.tercapai).length;
      return `
      <div style="border:1px solid var(--line);border-radius:12px;padding:14px;margin-bottom:14px">
        <div style="display:flex;gap:14px;align-items:flex-start;margin-bottom:10px">
          <div style="flex:1">
            <h3 style="margin:0 0 2px">${esc(r.peserta)}</h3>
            <div class="catatan">${esc(r.kelas)} · No. ${esc(r.nis)} · Wali kelas ${esc(r.wali)}</div>
          </div>
          <div style="text-align:right">
            <div style="font-size:20px;font-weight:700;color:var(--hijau)">${total.toFixed(2)}<span style="font-size:12px;color:var(--ink-3)"> / ${maks.toFixed(2)} SKK</span></div>
            <div class="catatan">${tercapai} dari ${r.baris.length} kompetensi tercapai</div>
          </div>
        </div>
        <div class="tabel-bungkus" style="border:0">
          <table>
            <thead><tr><th>Kode</th><th>Kompetensi</th><th class="angka">SKK</th><th>Level rubrik</th><th>Status</th></tr></thead>
            <tbody>
              ${r.baris.map((b) => `<tr>
                <td>${esc(b.kode)}</td>
                <td>${esc(b.kompetensi)}</td>
                <td class="angka">${b.skk.toFixed(2)}</td>
                <td>${b.level ? `<span class="pil ${b.level >= 3 ? "hijau" : b.level === 2 ? "emas" : "merah"}">level ${b.level}</span>` : `<span class="pil abu">belum dinilai</span>`}</td>
                <td>${b.tercapai ? `<b style="color:var(--hijau)">tercapai</b>` : `<span style="color:var(--ink-3)">belum tercapai</span>`}</td>
              </tr>`).join("")}
            </tbody>
          </table>
        </div>
      </div>`;
    }).join("")}
    <div class="catatan">Angka SKK diambil dari buku kredit (tidak boleh diubah). Level rubrik diambil dari verdict terakhir atas bukti yang sah.</div>
  </section>`;
};

V.pustaka = () => {
  const katalog = pustakaData();
  return `
  <div class="grid-2">
    <section class="kartu">
      <h3>Katalog</h3>
      <div class="baris-aksi" style="margin-bottom:10px">
        <input class="sunting" placeholder="Cari judul atau penulis…" style="flex:1">
        <button class="tombol" data-aksi="demo" data-pesan="Penambahan koleksi memakai tabel library_items (kepala PKBM/admin desa/sekretaris/tutor).">+ Koleksi</button>
      </div>
      <div class="tabel-bungkus" style="border:0">
        <table>
          <thead><tr><th>Judul</th><th>Jenis</th><th>Aksesibilitas</th><th class="angka">Stok</th><th></th></tr></thead>
          <tbody>
            ${katalog.map((b) => `<tr>
              <td><b>${esc(b.judul)}</b><div style="font-size:11px;color:var(--ink-3)">${esc(b.penulis)}${b.halaman ? " · " + b.halaman + " hlm" : ""}</div></td>
              <td><span class="pil abu">${esc(b.jenis)}</span></td>
              <td style="font-size:11px">${(b.aksesibilitas || []).length ? b.aksesibilitas.map((a) => `<span class="pil hijau">${esc(a)}</span>`).join(" ") : `<span style="color:var(--ink-3)">—</span>`}</td>
              <td class="angka">${b.jenis === "buku" ? b.stok : "digital"}</td>
              <td>${b.jenis !== "buku"
                ? `<button class="tombol kecil" data-aksi="demo" data-pesan="Koleksi digital langsung dibaca; progres baca disimpan di reading_progress.">Baca</button>`
                : b.stok > 0
                  ? `<button class="tombol kecil" data-aksi="pinjam-buku" data-id="${esc(b.id || "")}">Pinjam</button>`
                  : `<span style="font-size:11px;color:var(--merah)">habis</span>`}</td>
            </tr>`).join("")}
          </tbody>
        </table>
      </div>
    </section>
    <section class="kartu">
      <h3>Peminjaman aktif</h3>
      <div class="tabel-bungkus" style="border:0">
        <table>
          <thead><tr><th>Koleksi</th><th>Peminjam</th><th>Jatuh tempo</th><th></th></tr></thead>
          <tbody>
            ${D.pinjaman.map((p) => `<tr>
              <td><b>${esc(p.judul)}</b><div style="font-size:11px;color:var(--ink-3)">mulai ${tgl(p.mulai)}</div></td>
              <td>${esc(p.peminjam)}</td>
              <td>${tgl(p.tempo)}${p.status === "dipinjam" && p.tempo <= "2026-12-24" ? ` <span class="pil merah">jatuh tempo</span>` : ""}</td>
              <td><button class="tombol kecil" data-aksi="kembalikan-buku" data-id="">Kembalikan</button></td>
            </tr>`).join("")}
          </tbody>
        </table>
      </div>
      <div class="catatan" style="margin-top:12px">Pinjaman hanya untuk koleksi fisik berjenis <span class="kode">buku</span>. Satu orang tidak bisa memegang dua salinan judul yang sama; stok berkurang dan pulih otomatis.</div>
    </section>
  </div>`;
};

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
      <h3>Kerjakan kuis — layar peserta</h3>
      ${SESI.aktif
        ? (NYATA.kuis.length
            ? `<div class="tabel-bungkus" style="border:0"><table style="min-width:520px">
                 <thead><tr><th>Kuis</th><th>Jenis</th><th class="angka">Nilai lulus</th><th class="angka">Waktu</th><th></th></tr></thead>
                 <tbody>${NYATA.kuis.map((q) => `<tr>
                   <td><b>${esc(q.judul)}</b></td>
                   <td>${q.jenis === "ujian" ? '<span class="pil emas">ujian</span>' : '<span class="pil biru">latihan</span>'}</td>
                   <td class="angka">${q.nilaiLulus}</td>
                   <td class="angka">${q.waktu ? q.waktu + " mnt" : "—"}</td>
                   <td><button class="tombol kecil utama" data-aksi="kerjakan-kuis" data-id="${esc(q.id)}">Kerjakan</button></td>
                 </tr>`).join("")}</tbody>
               </table></div>`
            : `<div class="kosong"><b style="display:block;color:var(--ink-2);margin-bottom:4px">Belum ada kuis terbuka</b>
                 Kuis yang Anda buat untuk kelas Anda akan muncul di sini. Peserta hanya melihat kuis desanya sendiri.</div>`)
        : `<div class="catatan" style="margin-bottom:10px">Masuk lebih dulu untuk mengerjakan kuis sungguhan. Tanpa sesi, tombol Kerjakan hanya menjelaskan alurnya.</div>
           <button class="tombol" data-aksi="demo" data-pesan="Kuis dikerjakan peserta lewat quiz_paper → quiz_start → quiz_answer → quiz_submit. Kunci jawaban tidak pernah sampai ke perangkat.">Coba alur kuis</button>`}
      <div class="catatan" style="margin-top:12px">
        Urutan pemanggilan: <span class="kode">quiz_paper</span> (naskah tanpa kunci) →
        <span class="kode">quiz_start</span> (satu percobaan berjalan) →
        <span class="kode">quiz_answer</span> per soal → <span class="kode">quiz_submit</span> (dinilai di server).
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

V.sertifikat = () => {
  const data = sertifikatData();
  const aktif = data.filter((s) => s.status === "aktif").length;
  return `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px">
      <button class="tombol utama" data-aksi="${SESI.aktif ? "sertifikat-terbit" : "demo"}" ${SESI.aktif ? "" : 'data-pesan="Mode demo: penerbitan memakai RPC issue_credential di server."'}>Terbitkan sertifikat</button>
      <button class="tombol" data-aksi="demo" data-pesan="Verifikasi publik memakai fungsi verify-credential yang menerima nomor sertifikat tanpa login.">Buka verifikasi publik</button>
      <span class="pil hijau">${aktif} aktif</span>
      <span class="pil merah">${data.filter((s) => s.status === "dicabut").length} dicabut</span>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Nomor</th><th>Penerima</th><th>Sertifikat</th><th>Terbit</th><th>Status</th><th></th></tr></thead>
        <tbody>
          ${data.length === 0 ? `<tr><td colspan="6">${kosong("Belum ada sertifikat", SESI.aktif ? "Tabel credentials kosong untuk desa Anda." : "Mode demo.")}</td></tr>` : ""}
          ${data.map((s) => `<tr>
            <td><b>${esc(s.nomor)}</b></td><td>${esc(s.nama)}</td><td>${esc(s.judul)}</td><td>${tgl(s.terbit)}</td>
            <td>${pil(s.status)}${s.catatan ? `<div style="font-size:11px;color:var(--ink-3)">${esc(s.catatan)}</div>` : ""}</td>
            <td>${s.status === "aktif" && SESI.aktif && s.id
              ? `<button class="tombol kecil" data-aksi="sertifikat-cabut" data-id="${esc(s.id)}" data-nomor="${esc(s.nomor)}">Cabut</button>`
              : `<button class="tombol kecil" data-aksi="demo" data-pesan="Verifikasi publik memakai RPC verify_credential: siapa pun bisa memeriksa nomor tanpa login.">Verifikasi</button>`}</td>
          </tr>`).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">
      Nomor sertifikat dibuat di server dengan kunci agar dua penerbitan tidak bertabrakan. Sertifikat tidak pernah dihapus — hanya dicabut, dan status cabut terlihat oleh publik.
      ${SESI.aktif ? "Pencabutan wajib disertai alasan; nomor tetap tidak pernah dipakai ulang." : ""}
    </div>
  </section>`;
};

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

V.transaksi = () => {
  const data = transaksiData();
  const menunggu = data.filter((t) => t.status === "diajukan" || t.status === "menunggu").length;
  const disetujui = data.filter((t) => t.status === "disetujui").length;
  return `
  <section class="kartu">
    <div class="baris-aksi" style="margin-bottom:12px">
      <button class="tombol utama" data-aksi="${SESI.aktif ? "transaksi-baru" : "demo"}" ${SESI.aktif ? "" : 'data-pesan="Mode demo: draf dibuat lewat RPC transaction_create_draft."'}>+ Transaksi</button>
      <span class="pil emas">${menunggu} menunggu verifikasi</span>
      <span class="pil biru">${disetujui} siap diposting</span>
    </div>
    <div class="tabel-bungkus">
      <table>
        <thead><tr><th>Nomor</th><th>Tanggal</th><th>Uraian</th><th class="angka">Nilai</th><th>Status</th><th style="width:26%">Tindakan</th></tr></thead>
        <tbody>
          ${data.length === 0 ? `<tr><td colspan="6">${kosong("Belum ada transaksi", SESI.aktif ? "Tabel transactions kosong untuk desa Anda — mulai dengan tombol + Transaksi." : "Mode demo.")}</td></tr>` : ""}
          ${data.map((t) => `<tr>
            <td><b>${esc(t.nomor)}</b></td><td>${tgl(t.tanggal)}</td>
            <td>${esc(t.uraian)}${t.pemohon || t.penyetuju ? `<div style="font-size:11px;color:var(--ink-3)">${esc(t.pemohon || "")}${t.penyetuju ? " → " + esc(t.penyetuju) : ""}</div>` : ""}</td>
            <td class="angka">${rp(t.nilai)}</td>
            <td>${pil(t.status)}${t.catatan ? `<div style="font-size:11px;color:var(--ink-3);max-width:180px">${esc(t.catatan)}</div>` : ""}</td>
            <td>${tindakanTransaksi(t)}</td>
          </tr>`).join("")}
        </tbody>
      </table>
    </div>
    <div class="catatan" style="margin-top:12px">
      Jalur uang dikunci: pemohon tidak boleh menyetujui, transaksi terkunci setelah diajukan, dan jurnal hanya bisa diposting sekali.
      ${SESI.aktif ? "Tombol di atas memanggil RPC lewat <span class=\"kode\">app-api</span>; kewenangan diperiksa ulang di database, jadi tombol yang tidak berhak akan ditolak server." : ""}
    </div>
  </section>`;
};

// Tombol tindakan per transaksi — hanya muncul bila memang relevan dengan statusnya.
function tindakanTransaksi(t) {
  if (!SESI.aktif || !t.id) {
    return `<button class="tombol kecil" data-aksi="buka-transaksi" data-nomor="${esc(t.nomor)}">Detail</button>`;
  }
  const b = [];
  if (t.status === "draf") {
    b.push(`<button class="tombol kecil utama" data-aksi="transaksi-ajukan" data-id="${esc(t.id)}">Ajukan</button>`);
    b.push(`<button class="tombol kecil" data-aksi="transaksi-batal" data-id="${esc(t.id)}" data-nomor="${esc(t.nomor)}">Batalkan</button>`);
  } else if (t.status === "diajukan" || t.status === "menunggu") {
    b.push(`<button class="tombol kecil utama" data-aksi="transaksi-putus" data-keputusan="setuju" data-id="${esc(t.id)}">Setujui</button>`);
    b.push(`<button class="tombol kecil" data-aksi="transaksi-putus" data-keputusan="minta_bukti" data-id="${esc(t.id)}">Minta bukti</button>`);
    b.push(`<button class="tombol kecil" data-aksi="transaksi-tolak" data-id="${esc(t.id)}">Tolak</button>`);
  } else if (t.status === "disetujui") {
    b.push(`<button class="tombol kecil utama" data-aksi="transaksi-posting" data-id="${esc(t.id)}">Posting jurnal</button>`);
  }
  b.push(`<button class="tombol kecil" data-aksi="buka-transaksi" data-nomor="${esc(t.nomor)}">Detail</button>`);
  return b.join(" ");
}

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
      <p class="catatan">Tanpa koneksi, aplikasi berjalan dalam <b>mode demo</b>: seluruh angka berasal dari berkas demo dan tidak ada data yang dikirim.
      Setelah masuk, aplikasi membaca data nyata dan layar yang sudah punya jalur tulis (surat, pengaduan, aset &amp; hapus buku, kuis, <b>transaksi</b>, <b>sertifikat</b>) menulis lewat Edge Function <span class="kode">app-api</span> → RPC. Layar yang belum punya RPC tetap menampilkan data contoh dan menuliskannya pada tombol.</p>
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
        ${[["66 tabel · 8 view · 18 migrasi", "termasuk tabel kompetensi, bukti belajar, dan perpustakaan"],
           ["159 kebijakan RLS", "setiap tabel diperiksa per peran dan per desa"],
           ["24 aksi app-api", "satu pintu tulis: periksa bentuk, periksa peran, panggil RPC"],
           ["8 RPC transaksi & sertifikat", "uang dan sertifikat hanya lewat server"],
           ["5 RPC pembelajaran", "quiz_paper, quiz_start, quiz_answer, quiz_submit, lesson_complete"],
           ["2 Edge Function", "sync-ingest (offline), verify-credential (publik)"]].map(([a, b]) => `
          <div style="display:flex;gap:10px"><span class="pil hijau" style="flex:0 0 auto">✓</span><div><b>${a}</b><div style="color:var(--ink-3);font-size:11.5px">${b}</div></div></div>`).join("")}
      </div>
      <div class="catatan" style="margin-top:14px">Peramban tidak pernah menulis langsung ke tabel: semua penulisan lewat RPC di server, sehingga aturan peran, desa, dan invarian tetap tidak bisa dilewati dari sisi klien.</div>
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

function panelNilai(id, idx) {
  const p = buktiData()[idx] || { peserta: "—", kompetensi: "—", isi: "—", jenis: "teks" };
  const k = D.kompetensi.find((x) => x.kode === p.kompetensi) || D.kompetensi[0];
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>Nilai bukti — ${esc(p.kompetensi)}</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        <div class="catatan"><b>${esc(p.peserta)}</b> · jenis ${esc(p.jenis)} · ${p.tanggal ? tgl(p.tanggal) : "—"}</div>
        <div style="border:1px solid var(--line);border-radius:10px;padding:10px;font-size:12.5px">${esc(p.isi)}</div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Level rubrik — ${esc(k.kode)}</label>
          <div style="display:flex;flex-direction:column;gap:8px;margin-top:8px">
            ${(k.rubrik || []).map((d, i) => `
              <label style="display:flex;gap:8px;align-items:flex-start;font-size:12px;line-height:1.5">
                <input type="radio" name="levelRubrik" value="${i + 1}" ${i + 1 === 3 ? "checked" : ""}>
                <span><b>level ${i + 1}</b>${i + 1 >= 3 ? " (tercapai)" : ""} — ${esc(d)}</span>
              </label>`).join("")}
          </div>
        </div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Catatan untuk peserta</label>
          <textarea class="sunting" id="catatanNilai" style="width:100%;min-height:80px;margin-top:6px" placeholder="Apa yang sudah baik, apa yang perlu diperbaiki…"></textarea>
        </div>
        <div class="catatan">Level 3 ke atas dinilai tercapai. Server menolak bila rubrik kompetensi belum ada atau bukti sudah pernah dinilai.</div>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="tutup-panel">Batal</button>
        <button class="tombol utama" data-aksi="nilai-kirim" data-id="${esc(id)}">Simpan penilaian</button>
      </div>
    </div>
  </div>`;
}

function panelTransaksiBaru() {
  const tahun = NYATA.tahunAnggaran;
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>Transaksi baru</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        ${tahun.length === 0 ? `<div class="kosong"><b style="display:block;color:var(--ink-2);margin-bottom:4px">Belum ada tahun anggaran</b>
          Transaksi wajib menempel pada tahun anggaran desa. Minta admin desa membuat tahun anggaran lebih dulu — tidak ada jalan pintas dari layar ini.</div>` : ""}
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Nomor dokumen</label>
          <input class="sunting" id="txNomor" style="width:100%;margin-top:6px" placeholder="TU-2026-0143" ${tahun.length ? "" : "disabled"}>
        </div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Uraian</label>
          <input class="sunting" id="txUraian" style="width:100%;margin-top:6px" placeholder="Honor tutor Paket B — Desember" ${tahun.length ? "" : "disabled"}>
        </div>
        <div class="baris-aksi">
          <div style="flex:1">
            <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Nilai (Rp)</label>
            <input class="sunting" id="txNilai" type="number" min="1" style="width:100%;margin-top:6px" value="1000000" ${tahun.length ? "" : "disabled"}>
          </div>
          <div style="flex:1">
            <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Tanggal</label>
            <input class="sunting" id="txTanggal" type="date" style="width:100%;margin-top:6px" value="${new Date().toISOString().slice(0, 10)}" ${tahun.length ? "" : "disabled"}>
          </div>
        </div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Tahun anggaran</label>
          <select class="sunting" id="txTahun" style="width:100%;margin-top:6px" ${tahun.length ? "" : "disabled"}>
            ${tahun.map((y) => `<option value="${esc(y.id)}">${y.tahun} — ${esc(y.status || "")}</option>`).join("")}
          </select>
        </div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Mata anggaran</label>
          <select class="sunting" id="txMata" style="width:100%;margin-top:6px" ${tahun.length ? "" : "disabled"}>
            ${NYATA.mataAnggaran.map((m) => `<option value="${esc(m.id)}" data-tahun="${esc(m.tahunId)}">${esc(m.kode)} ${esc(m.uraian)} — pagu ${rp(m.pagu)}</option>`).join("")}
          </select>
        </div>
        <div class="catatan">Rincian anggaran dibuat otomatis sebesar nilai transaksi. Setelah tersimpan, transaksi berstatus <b>draf</b> dan baru bisa diajukan dari daftar.</div>
        <label style="display:flex;gap:8px;align-items:center;font-size:12.5px">
          <input type="checkbox" id="txLangsung" checked> Langsung ajukan setelah draf &amp; rincian tersimpan
        </label>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="tutup-panel">Batal</button>
        <button class="tombol utama" data-aksi="transaksi-kirim" ${tahun.length ? "" : "disabled"}>Simpan transaksi</button>
      </div>
    </div>
  </div>`;
}

function panelBatalTransaksi(id, nomor) {
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>Batalkan transaksi</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        <div class="catatan"><b>${esc(nomor || "")}</b></div>
        <div class="catatan">Transaksi tidak dihapus — statusnya menjadi <b>dibatalkan</b> dan alasannya tersimpan sebagai jejak audit.</div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Alasan pembatalan (minimal 10 karakter)</label>
          <textarea class="sunting" id="txAlasan" style="width:100%;min-height:70px;margin-top:6px" placeholder="Contoh: dokumen pendukung tidak lengkap, pengajuan diulang bulan depan."></textarea>
        </div>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="tutup-panel">Kembali</button>
        <button class="tombol utama" data-aksi="transaksi-batal-kirim" data-id="${esc(id)}">Batalkan</button>
      </div>
    </div>
  </div>`;
}

function panelSertifikatTerbit() {
  const daftar = NYATA.pendaftaran;
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>Terbitkan sertifikat</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        ${daftar.length === 0 ? `<div class="kosong"><b style="display:block;color:var(--ink-2);margin-bottom:4px">Belum ada pendaftaran aktif</b>
          Sertifikat diterbitkan untuk satu pendaftaran (peserta × kelas). Daftarkan peserta lebih dulu di layar Peserta &amp; kemajuan.</div>` : ""}
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Peserta</label>
          <select class="sunting" id="sertPendaftaran" style="width:100%;margin-top:6px" ${daftar.length ? "" : "disabled"}>
            ${daftar.map((e) => `<option value="${esc(e.id)}">${esc(e.nama)}</option>`).join("")}
          </select>
        </div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Judul sertifikat (boleh dikosongkan)</label>
          <input class="sunting" id="sertJudul" style="width:100%;margin-top:6px" placeholder="Sertifikat Paket B — Literasi" ${daftar.length ? "" : "disabled"}>
        </div>
        <div class="catatan">Nomor sertifikat dibuat di server memakai kunci per desa, sehingga dua penerbitan bersamaan tetap mendapat nomor berurutan dan tidak kembar.</div>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="tutup-panel">Batal</button>
        <button class="tombol utama" data-aksi="sertifikat-terbit-kirim" ${daftar.length ? "" : "disabled"}>Terbitkan</button>
      </div>
    </div>
  </div>`;
}

function panelCabutSertifikat(id, nomor) {
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>Cabut sertifikat</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        <div class="catatan"><b>${esc(nomor || "")}</b></div>
        <div class="catatan">Sertifikat tidak dihapus. Statusnya menjadi <b>dicabut</b> dan alasan ini terlihat saat orang memverifikasi nomor tersebut.</div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Alasan pencabutan (minimal 10 karakter)</label>
          <textarea class="sunting" id="sertAlasan" style="width:100%;min-height:70px;margin-top:6px" placeholder="Contoh: data nilai keliru, sertifikat diterbitkan sebelum asesmen akhir."></textarea>
        </div>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="tutup-panel">Kembali</button>
        <button class="tombol utama" data-aksi="sertifikat-cabut-kirim" data-id="${esc(id)}">Cabut sertifikat</button>
      </div>
    </div>
  </div>`;
}

function panelKuis() {
  const p = state.panel || {};
  const tutup = `<button class="tutup" data-aksi="tutup-panel">×</button>`;

  if (p.memuat) {
    return `
  <div class="tirai buka"><div class="panel">
    <div class="kepala"><h2>Menyiapkan kuis…</h2>${tutup}</div>
    <div class="badan"><div class="catatan">Meminta naskah ke <span class="kode">quiz_paper</span> dan membuka percobaan lewat <span class="kode">quiz_start</span>. Kunci jawaban tidak ikut dikirim ke perangkat.</div></div>
  </div></div>`;
  }

  if (p.hasil) {
    const h = p.hasil;
    const lulus = Number(h.skor || 0) >= Number(p.nilaiLulus || 70);
    return `
  <div class="tirai buka"><div class="panel">
    <div class="kepala"><h2>Hasil kuis</h2>${tutup}</div>
    <div class="badan">
      <div class="kpi-baris">
        ${kpi("Skor", String(h.skor ?? "—"), "", "dinilai server")}
        ${kpi("Benar", (h.jumlah_benar ?? 0) + "/" + (h.jumlah_soal ?? 0), "", "soal")}
        ${kpi("Status", h.status || "—", "", lulus ? "mencapai nilai lulus" : "di bawah nilai lulus")}
      </div>
      <div class="catatan">Nilai dihitung di database saat <span class="kode">quiz_submit</span>; perangkat hanya mengirim jawaban. ${lulus ? "Peserta mencapai nilai lulus." : "Peserta belum mencapai nilai lulus — jawaban benar tetap tercatat untuk pembinaan."}</div>
    </div>
    <div class="kaki"><button class="tombol utama" data-aksi="tutup-panel">Tutup</button></div>
  </div></div>`;
  }

  const naskah = p.naskah || {};
  const daftar = naskah.soal || [];
  const jawab = p.jawaban || {};
  const terjawab = daftar.filter((s) => jawab[s.id]).length;
  const kuis = naskah.kuis || {};

  return `
  <div class="tirai buka"><div class="panel" style="max-width:760px">
    <div class="kepala"><h2>${esc(kuis.judul || "Kuis")}</h2>${tutup}</div>
    <div class="badan">
      <div class="baris-aksi" style="justify-content:space-between">
        <div class="catatan">${daftar.length} soal · ${terjawab} terjawab · nilai lulus ${kuis.nilai_lulus || 70}${kuis.waktu_menit ? " · " + kuis.waktu_menit + " menit" : ""}</div>
        <span class="pil ${terjawab === daftar.length ? "hijau" : "emas"}">${terjawab}/${daftar.length}</span>
      </div>
      ${daftar.map((s, i) => `
        <div class="soal">
          <div class="kepala"><span class="nomor">${i + 1}</span>${pil(s.jenis)}<span style="margin-left:auto;font-size:11px;color:var(--ink-3)">${s.skor} poin</span></div>
          <div style="font-size:12.8px;margin-bottom:8px">${esc(s.pertanyaan)}</div>
          ${(s.opsi || []).length
            ? (s.opsi || []).map((o, j) => `
              <div class="opsi ${jawab[s.id] === o.id ? "benar" : ""}" style="cursor:pointer" data-aksi="pilih-opsi" data-soal="${esc(s.id)}" data-opsi="${esc(o.id)}">
                <span class="huruf">${String.fromCharCode(65 + j)}</span>${esc(o.teks)}
              </div>`).join("")
            : `<div class="baris-aksi">
                 <input class="sunting" id="teks_${esc(s.id)}" style="flex:1" placeholder="Jawaban singkat" value="${esc(jawab[s.id] || "")}">
                 <button class="tombol kecil" data-aksi="pilih-teks" data-soal="${esc(s.id)}">Simpan</button>
               </div>`}
        </div>`).join("")}
    </div>
    <div class="kaki">
      <button class="tombol" data-aksi="tutup-panel">Tutup</button>
      <button class="tombol utama" data-aksi="kumpul-kuis" ${terjawab ? "" : "disabled"}>Kumpulkan jawaban</button>
    </div>
  </div></div>`;
}

function panelBalikKredit(idx) {
  const k = D.kredit[idx] || { peserta: "—", kompetensi: "—", skk: 0, catatan: "" };
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>Balikkan entri SKK</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        <div class="catatan"><b>${esc(k.peserta)}</b> · kompetensi ${esc(k.kompetensi)} · ${tgl(k.tanggal)}</div>
        <div style="border:1px solid var(--line);border-radius:10px;padding:10px;font-size:12.5px">
          ${k.skk.toFixed(2)} SKK — ${esc(k.catatan || "tanpa catatan")}
        </div>
        <div class="catatan">
          Pembalik akan mencatat entri baru sebesar <b>${(-k.skk).toFixed(2)} SKK</b> yang menunjuk entri di atas.
          Entri asli <b>tidak diubah dan tidak dihapus</b>; rapor langsung ikut menurun. Sesudah itu SKK yang benar boleh diterbitkan ulang.
        </div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Alasan pembalikan (minimal 10 karakter)</label>
          <textarea class="sunting" id="alasanBalik" style="width:100%;min-height:80px;margin-top:6px" placeholder="Contoh: SKK terbit sebelum asesmen akhir dituntaskan; bukti dinilai ulang level 2."></textarea>
        </div>
        <div class="catatan">Hanya tutor/pengelola PKBM yang boleh membalik; entri pembalik tidak bisa dibalik lagi, dan pembalik tidak boleh menunjuk pendaftaran orang lain.</div>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="tutup-panel">Batal</button>
        <button class="tombol utama" data-aksi="balik-kirim" data-id="${esc(k.id || "")}">Balikkan entri</button>
      </div>
    </div>
  </div>`;
}

function panelPutuskanRpl(idx) {
  const r = D.rpl[idx] || { pemohon: "—", kompetensi: "—", sumber: "—" };
  return `
  <div class="tirai buka">
    <div class="panel">
      <div class="kepala"><h2>Putuskan klaim RPL</h2><button class="tutup" data-aksi="tutup-panel">×</button></div>
      <div class="badan">
        <div class="catatan"><b>${esc(r.pemohon)}</b> · kompetensi ${esc(r.kompetensi)}</div>
        <div style="border:1px solid var(--line);border-radius:10px;padding:10px;font-size:12.5px">${esc(r.sumber)}</div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Keputusan</label>
          <select class="sunting" id="putusanRpl" style="width:100%;margin-top:6px">
            <option value="terima">Terima — pengalaman diakui sebagai capaian</option>
            <option value="tolak">Tolak — bukti belum memadai</option>
          </select>
        </div>
        <div>
          <label style="font-size:12px;font-weight:700;color:var(--ink-2)">Catatan penilai</label>
          <textarea class="sunting" id="catatanRpl" style="width:100%;min-height:80px;margin-top:6px" placeholder="Alasan keputusan; wajib minimal 10 karakter bila menolak."></textarea>
        </div>
        <div class="catatan">Klaim yang diterima menjadi dasar SKK dengan dasar <span class="kode">rpl</span>. Klaim yang sudah diputuskan tidak bisa diputuskan lagi.</div>
      </div>
      <div class="kaki">
        <button class="tombol" data-aksi="tutup-panel">Batal</button>
        <button class="tombol utama" data-aksi="putuskan-kirim" data-id="">Simpan keputusan</button>
      </div>
    </div>
  </div>`;
}

// ---------------------------------------- v0.7 · baca nyata (RLS tetap berlaku)
// Dibaca terpisah dari muatNyata() supaya kegagalan satu view v0.7 tidak
// menjatuhkan seluruh layar data nyata.
async function muatKompetensiNyata() {
  if (!SESI.aktif) return false;
  try {
    const [rr, rp, rb, re, rk] = await Promise.all([
      fetch(SESI.url + "/rest/v1/v_competency_report?select=*&limit=500", { headers: kepalaNyata() }),
      fetch(SESI.url + "/rest/v1/v_competency_progress?select=*&limit=200", { headers: kepalaNyata() }),
      fetch(SESI.url + "/rest/v1/library_items?select=id,judul,penulis,jenis,bahasa,stok_fisik,aksesibilitas,halaman&order=judul.asc&limit=200", { headers: kepalaNyata() }),
      fetch(SESI.url + "/rest/v1/evidence?select=id,enrollment_id,competency_id,jenis,catatan,sha256,uploaded_at&order=uploaded_at.desc&limit=200", { headers: kepalaNyata() }),
      fetch(SESI.url + "/rest/v1/rpl_claims?select=id,resident_id,competency_id,sumber,status,catatan,diajukan_pada&order=diajukan_pada.desc&limit=200", { headers: kepalaNyata() })
    ]);
    NYATA.rapor = rr.ok ? await rr.json() : [];
    NYATA.progres = rp.ok ? await rp.json() : [];
    NYATA.pustaka = rb.ok ? await rb.json() : [];
    NYATA.evidence = re.ok ? await re.json() : [];
    NYATA.klaim = rk.ok ? await rk.json() : [];
    const gagal = [rr, rp, rb, re, rk].filter((r) => !r.ok).length;
    NYATA.kompetensiGalat = gagal ? `${gagal} dari 5 bacaan v0.7 ditolak server` : "";
    return true;
  } catch (e) {
    NYATA.kompetensiGalat = e.message;
    return false;
  }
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
    : state.panel?.jenis === "transaksi-baru" ? panelTransaksiBaru()
    : state.panel?.jenis === "transaksi-batal" ? panelBatalTransaksi(state.panel.id, state.panel.nomor)
    : state.panel?.jenis === "sertifikat-terbit" ? panelSertifikatTerbit()
    : state.panel?.jenis === "sertifikat-cabut" ? panelCabutSertifikat(state.panel.id, state.panel.nomor)
    : state.panel?.jenis === "kuis" ? panelKuis()
    : state.panel?.jenis === "balik" ? panelBalikKredit(state.panel.idx)
    : state.panel?.jenis === "nilai" ? panelNilai(state.panel.id, state.panel.idx)
    : state.panel?.jenis === "putuskan" ? panelPutuskanRpl(state.panel.idx)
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
  else if (aksi === "nilai-bukti") {
    state.panel = { jenis: "nilai", id: el.dataset.id || "", idx: Number(el.dataset.idx || 0) };
    render();
  }
  else if (aksi === "nilai-kirim") {
    const level = Number(document.querySelector('input[name="levelRubrik"]:checked')?.value || 0);
    const catatan = document.getElementById("catatanNilai")?.value.trim() || "";
    if (!level) { toast("Pilih level rubrik lebih dulu."); return; }
    const id = el.dataset.id || "";
    if (SESI.aktif && id) { aksiNyata("verdict.record", { p_evidence_id: id, p_rubric_level: level, p_catatan: catatan }); return; }
    state.panel = null; render();
    toast(`Mode demo: bukti dinilai level ${level}. Di server, verdict_record memeriksa rubrik dan peran penilai.`);
  }
  else if (aksi === "transaksi-baru") {
    state.panel = { jenis: "transaksi-baru" };
    render();
  }
  else if (aksi === "transaksi-kirim") {
    kirimTransaksiBaru();
  }
  else if (aksi === "transaksi-ajukan") {
    aksiNyata("transaction.submit", { p_transaction_id: el.dataset.id });
  }
  else if (aksi === "transaksi-putus") {
    aksiNyata("transaction.decide", { p_transaction_id: el.dataset.id, p_keputusan: el.dataset.keputusan });
  }
  else if (aksi === "transaksi-tolak") {
    state.panel = { jenis: "transaksi-batal", id: el.dataset.id, nomor: "Tolak transaksi — alasan wajib" };
    render();
  }
  else if (aksi === "transaksi-batal") {
    state.panel = { jenis: "transaksi-batal", id: el.dataset.id, nomor: el.dataset.nomor };
    render();
  }
  else if (aksi === "transaksi-batal-kirim") {
    const alasan = document.getElementById("txAlasan")?.value.trim() || "";
    if (alasan.length < 10) { toast("Alasan wajib diisi minimal 10 karakter."); return; }
    const id = el.dataset.id;
    if (state.panel?.nomor && state.panel.nomor.startsWith("Tolak")) {
      aksiNyata("transaction.decide", { p_transaction_id: id, p_keputusan: "tolak", p_catatan: alasan });
    } else {
      aksiNyata("transaction.cancel", { p_transaction_id: id, p_alasan: alasan });
    }
  }
  else if (aksi === "transaksi-posting") {
    aksiNyata("ledger.post", { p_transaction_id: el.dataset.id });
  }
  else if (aksi === "sertifikat-terbit") {
    state.panel = { jenis: "sertifikat-terbit" };
    render();
  }
  else if (aksi === "sertifikat-terbit-kirim") {
    const id = document.getElementById("sertPendaftaran")?.value || "";
    const judul = document.getElementById("sertJudul")?.value.trim() || "";
    if (!id) { toast("Pilih peserta lebih dulu."); return; }
    const params = { p_enrollment_id: id };
    if (judul) params.p_judul = judul;
    aksiNyata("credential.issue", params);
  }
  else if (aksi === "sertifikat-cabut") {
    state.panel = { jenis: "sertifikat-cabut", id: el.dataset.id, nomor: el.dataset.nomor };
    render();
  }
  else if (aksi === "sertifikat-cabut-kirim") {
    const alasan = document.getElementById("sertAlasan")?.value.trim() || "";
    if (alasan.length < 10) { toast("Alasan pencabutan wajib minimal 10 karakter."); return; }
    aksiNyata("credential.revoke", { p_credential_id: el.dataset.id, p_alasan: alasan });
  }
  else if (aksi === "kerjakan-kuis") {
    const id = el.dataset.id || "";
    if (!SESI.aktif) { toast("Masuk lebih dulu untuk mengerjakan kuis sungguhan."); return; }
    if (!id) { toast("Kuis ini tidak punya penanda yang bisa dipakai."); return; }
    bukaKuis(id);
  }
  else if (aksi === "pilih-opsi") {
    if (!state.panel || state.panel.jenis !== "kuis") return;
    state.panel.jawaban = { ...(state.panel.jawaban || {}), [el.dataset.soal]: el.dataset.opsi };
    render();
  }
  else if (aksi === "pilih-teks") {
    if (!state.panel || state.panel.jenis !== "kuis") return;
    const nilai = (document.getElementById("teks_" + el.dataset.soal)?.value || "").trim();
    if (!nilai) { toast("Tulis jawaban lebih dulu."); return; }
    state.panel.jawaban = { ...(state.panel.jawaban || {}), [el.dataset.soal]: nilai };
    render();
  }
  else if (aksi === "kumpul-kuis") {
    kumpulKuis();
  }
  else if (aksi === "balik-kredit") {
    state.panel = { jenis: "balik", idx: Number(el.dataset.idx || 0) };
    render();
  }
  else if (aksi === "balik-kirim") {
    const alasan = document.getElementById("alasanBalik")?.value.trim() || "";
    if (alasan.length < 10) { toast("Alasan pembalikan wajib diisi minimal 10 karakter."); return; }
    const id = el.dataset.id || "";
    if (SESI.aktif && id) { aksiNyata("credit.reverse", { p_ledger_id: id, p_alasan: alasan }); return; }
    state.panel = null; render();
    toast("Mode demo: entri dibalik dengan nilai kebalikan; entri asli tetap di buku kredit dan SKK boleh terbit ulang.");
  }
  else if (aksi === "putuskan-rpl") {
    state.panel = { jenis: "putuskan", idx: Number(el.dataset.idx || 0) };
    render();
  }
  else if (aksi === "putuskan-kirim") {
    const putusan = document.getElementById("putusanRpl")?.value || "terima";
    const catatan = document.getElementById("catatanRpl")?.value.trim() || "";
    if (putusan === "tolak" && catatan.length < 10) { toast("Penolakan wajib disertai alasan minimal 10 karakter."); return; }
    const id = el.dataset.id || "";
    if (SESI.aktif && id) { aksiNyata("rpl.decide", { p_claim_id: id, p_keputusan: putusan, p_catatan: catatan }); return; }
    state.panel = null; render();
    toast(`Mode demo: klaim RPL diputuskan "${putusan}". Penolakan tanpa alasan akan ditolak server.`);
  }
  else if (aksi === "pinjam-buku") {
    const id = el.dataset.id || "";
    if (SESI.aktif && id) { aksiNyata("library.borrow", { p_item_id: id }); return; }
    toast("Mode demo: stok berkurang satu; library_borrow menolak bila stok habis atau salinan sudah dipegang.");
  }
  else if (aksi === "kembalikan-buku") {
    const id = el.dataset.id || "";
    if (SESI.aktif && id) { aksiNyata("library.return", { p_loan_id: id }); return; }
    toast("Mode demo: pengembalian memulihkan stok dan menandai tanggal kembali.");
  }
  else if (aksi === "cetak") { toast("Menyiapkan cetak rapor…"); window.print(); }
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

async function kirimTransaksiBaru() {
  const nomor = document.getElementById("txNomor")?.value.trim() || "";
  const uraian = document.getElementById("txUraian")?.value.trim() || "";
  const nilai = Number(document.getElementById("txNilai")?.value || 0);
  const tanggal = document.getElementById("txTanggal")?.value || "";
  const tahun = document.getElementById("txTahun")?.value || "";
  const mata = document.getElementById("txMata")?.value || "";
  const langsung = document.getElementById("txLangsung")?.checked;
  if (!nomor || !uraian) { toast("Nomor dokumen dan uraian wajib diisi."); return; }
  if (!(nilai > 0)) { toast("Nilai transaksi harus lebih dari nol."); return; }
  if (!tahun || !mata) { toast("Pilih tahun anggaran dan mata anggaran."); return; }

  state.panel = { jenis: "transaksi-baru", memuat: true };
  render();
  const buat = await panggilAksi("transaction.create", {
    p_budget_year_id: tahun, p_nomor_dokumen: nomor, p_uraian: uraian,
    p_nilai: nilai, p_tanggal: tanggal || undefined,
  });
  if (!buat.ok) {
    state.panel = { jenis: "transaksi-baru" }; render();
    toast("Draf ditolak server: " + (buat.error || "tidak diketahui"));
    return;
  }
  // transaction_create_draft mengembalikan uuid telanjang; terima juga bentuk array/objek.
  const mentah = buat.data;
  const id = typeof mentah === "string" ? mentah
    : Array.isArray(mentah) ? (typeof mentah[0] === "string" ? mentah[0] : mentah[0]?.id)
    : mentah?.id;
  if (!id) { state.panel = null; render(); toast("Draf tersimpan tetapi penanda transaksi tidak terbaca."); return; }

  const rincian = await panggilAksi("transaction.lines", {
    p_transaction_id: id, p_lines: [{ budget_line_id: mata, jumlah: nilai }],
  });
  if (!rincian.ok) {
    state.panel = null; render(); await muatNyata();
    toast("Draf tersimpan, tetapi rincian ditolak: " + (rincian.error || "tidak diketahui"));
    return;
  }

  if (langsung) {
    const ajukan = await panggilAksi("transaction.submit", { p_transaction_id: id });
    state.panel = null; render(); await muatNyata();
    toast(ajukan.ok ? "Transaksi diajukan — menunggu verifikator." : "Draf & rincian tersimpan; pengajuan ditolak: " + (ajukan.error || "?"));
    return;
  }
  state.panel = null; render(); await muatNyata();
  toast("Draf dan rincian tersimpan. Ajukan dari daftar bila sudah siap.");
}

async function bukaKuis(id) {
  state.panel = { jenis: "kuis", id, memuat: true };
  render();

  const naskah = await panggilAksi("quiz.paper", { p_quiz_id: id });
  if (!naskah.ok) {
    state.panel = null; render();
    toast("Naskah ditolak server: " + (naskah.error || "tidak diketahui"));
    return;
  }
  const mulai = await panggilAksi("quiz.start", { p_quiz_id: id });
  if (!mulai.ok) {
    state.panel = null; render();
    toast("Kuis tidak bisa dimulai: " + (mulai.error || "tidak diketahui"));
    return;
  }
  state.panel = {
    jenis: "kuis", id, memuat: false,
    naskah: naskah.data, attempt: mulai.data,
    nilaiLulus: (naskah.data?.kuis?.nilai_lulus) ?? 70,
    jawaban: {}, hasil: null,
  };
  render();
}

async function kumpulKuis() {
  const p = state.panel;
  if (!p || p.jenis !== "kuis" || !p.attempt) return;
  const daftar = p.naskah?.soal || [];
  const jawab = p.jawaban || {};
  if (!daftar.some((s) => jawab[s.id])) { toast("Belum ada jawaban yang dipilih."); return; }

  state.panel = { ...p, memuat: true };
  render();

  let pertama = "";
  for (const s of daftar) {
    const nilai = jawab[s.id];
    if (!nilai) continue;
    const params = { p_attempt_id: p.attempt, p_question_id: s.id };
    if ((s.opsi || []).length) params.p_option_id = nilai;
    else params.p_jawaban_text = nilai;
    const r = await panggilAksi("quiz.answer", params);
    if (!r.ok && !pertama) pertama = r.error || "jawaban ditolak";
  }

  const kumpul = await panggilAksi("quiz.submit", { p_attempt_id: p.attempt });
  if (!kumpul.ok) {
    state.panel = { ...p, memuat: false };
    render();
    toast("Pengumpulan ditolak: " + (kumpul.error || pertama || "tidak diketahui"));
    return;
  }
  state.panel = { ...p, memuat: false, hasil: kumpul.data };
  render();
  toast(pertama ? "Terkumpul, tetapi ada jawaban ditolak: " + pertama : "Jawaban terkumpul; nilai dihitung server.");
  muatNyata();
}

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
