// Uji render 22 layar dasbor tanpa peramban.
//   node tests/app_render_test.js
//
// app.js dijalankan di Node dengan tiruan DOM minimal, lalu SETIAP tampilan V.*
// dipanggil. Gagal bila ada layar yang melempar galat, keluarannya terlalu pendek,
// atau tidak terdaftar di NAV/JUDUL (layar yatim = tidak bisa dibuka pengguna).
const fs = require('fs');
const vm = require('vm');

const simpan = new Map();
const el = () => ({
  innerHTML: "", textContent: "", value: "", style: {},
  classList: { add() {}, remove() {}, contains() { return false; } },
  addEventListener() {}, dataset: {}, closest() { return null; },
});
const document = {
  getElementById: () => el(),
  querySelector: () => null,
  querySelectorAll: () => [],
  addEventListener() {},
  createElement: () => el(),
};
const ctx = {
  console, document, setTimeout, clearTimeout, Date, Math, JSON, Number, String, Boolean, parseInt, parseFloat, isNaN,
  localStorage: { getItem: (k) => simpan.get(k) ?? null, setItem: (k, v) => simpan.set(k, v), removeItem: (k) => simpan.delete(k) },
  sessionStorage: { getItem: (k) => simpan.get(k) ?? null, setItem: (k, v) => simpan.set(k, v), removeItem: (k) => simpan.delete(k) },
  window: { scrollTo() {}, print() {} },
  fetch: async () => ({ ok: true, json: async () => ({}), text: async () => "" }),
};
ctx.globalThis = ctx;

const kode = fs.readFileSync('app/app.js', 'utf8')
  + "\n;globalThis.__V = V; globalThis.__D = D; globalThis.__NAV = NAV; globalThis.__JUDUL = JUDUL;"
       + "globalThis.__panelNilai = panelNilai; globalThis.__panelRpl = panelPutuskanRpl; globalThis.__panelBalik = panelBalikKredit;"
       + "globalThis.__panelKuis = panelKuis; globalThis.__setPanel = (p) => { state.panel = p; };"
       + "globalThis.__bukti = buktiData; globalThis.__pustaka = pustakaData; globalThis.__rapor = raporData;";

vm.createContext(ctx);
vm.runInContext(kode, ctx);

const V = ctx.__V, NAV = ctx.__NAV, JUDUL = ctx.__JUDUL;
let gagal = 0;
const ruteNav = NAV.flatMap((g) => g.item.map((i) => i.rute));
for (const rute of Object.keys(V)) {
  try {
    const html = V[rute]();
    if (typeof html !== "string" || html.length < 50) throw new Error("keluaran terlalu pendek");
    const adaNav = ruteNav.includes(rute);
    const adaJudul = Boolean(JUDUL[rute]);
    console.log(`OK  ${rute.padEnd(12)} ${String(html.length).padStart(6)} char  menu=${adaNav ? "ya" : "TIDAK"} judul=${adaJudul ? "ya" : "TIDAK"}`);
    if (!adaNav || !adaJudul) gagal++;
  } catch (e) {
    gagal++;
    console.log(`GAGAL ${rute}: ${e.message}`);
  }
}
for (const rute of ruteNav) {
  if (!V[rute]) { gagal++; console.log(`GAGAL rute menu "${rute}" tidak punya tampilan`); }
}
try {
  const p1 = ctx.__panelNilai("", 0);
  const p2 = ctx.__panelRpl(0);
  const p3 = ctx.__panelBalik(1);
  if (!/kebalikan|pembalik/i.test(p3)) throw new Error("panel pembalik tidak menerangkan koreksi");
  console.log(`OK  panel nilai ${p1.length} char · panel RPL ${p2.length} char · panel pembalik ${p3.length} char`);
} catch (e) { gagal++; console.log("GAGAL panel: " + e.message); }
try {
  console.log(`OK  adapter: bukti=${ctx.__bukti().length} pustaka=${ctx.__pustaka().length} rapor=${ctx.__rapor().length}`);
} catch (e) { gagal++; console.log("GAGAL adapter: " + e.message); }

// panel kuis: tiga keadaan (memuat, naskah, hasil) — layar peserta v0.7+
try {
  ctx.__setPanel({ jenis: "kuis", memuat: true });
  const memuat = ctx.__panelKuis();
  if (!/Men(?:y|i)iapkan kuis/.test(memuat)) throw new Error("keadaan memuat tidak dikenali");

  ctx.__setPanel({
    jenis: "kuis", memuat: false, attempt: "a-1", nilaiLulus: 70, jawaban: {},
    naskah: {
      kuis: { judul: "Uji Numerasi", nilai_lulus: 70 },
      soal: [
        { id: "s1", jenis: "pilihan_ganda", pertanyaan: "2 + 2 = ?", skor: 10,
          opsi: [{ id: "o1", teks: "3" }, { id: "o2", teks: "4" }] },
        { id: "s2", jenis: "jawaban_singkat", pertanyaan: "Ibu kota Jawa Timur?", skor: 10, opsi: [] },
      ],
    },
  });
  const naskah = ctx.__panelKuis();
  if (!naskah.includes("2 + 2 = ?")) throw new Error("pertanyaan tidak dirender");
  if (!naskah.includes("Surabaya") && !naskah.includes("Ibu kota Jawa Timur?")) throw new Error("soal teks tidak dirender");
  if (!/Kumpulkan jawaban/.test(naskah)) throw new Error("tombol kumpul tidak ada");
  if (/data-aksi="kumpul-kuis" (?![^>]*disabled)/.test(naskah)) throw new Error("tombol kumpul seharusnya nonaktif saat belum ada jawaban");

  ctx.__setPanel({
    jenis: "kuis", memuat: false, attempt: "a-1", nilaiLulus: 70, jawaban: { s1: "o2" },
    naskah: { kuis: { judul: "Uji Numerasi", nilai_lulus: 70 },
      soal: [{ id: "s1", jenis: "pilihan_ganda", pertanyaan: "2 + 2 = ?", skor: 10,
               opsi: [{ id: "o1", teks: "3" }, { id: "o2", teks: "4" }] }] },
  });
  const terjawab = ctx.__panelKuis();
  if (!/1\/1/.test(terjawab)) throw new Error("penghitung jawaban tidak jalan");
  if (/data-aksi="kumpul-kuis" [^>]*disabled/.test(terjawab)) throw new Error("tombol kumpul masih nonaktif padahal sudah dijawab");

  ctx.__setPanel({ jenis: "kuis", memuat: false, nilaiLulus: 70,
    hasil: { skor: 80, jumlah_benar: 8, jumlah_soal: 10, status: "selesai" } });
  const hasil = ctx.__panelKuis();
  if (!hasil.includes("80")) throw new Error("skor tidak tampil");

  console.log(`OK  panel kuis: memuat ${memuat.length} char · naskah ${naskah.length} char · hasil ${hasil.length} char`);
} catch (e) { gagal++; console.log("GAGAL panel kuis: " + e.message); }

console.log(gagal === 0 ? "\nSEMUA LAYAR RENDER TANPA GALAT" : `\n${gagal} MASALAH`);
process.exit(gagal === 0 ? 0 : 1);
