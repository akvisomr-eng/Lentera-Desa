// Edge Function: app-api
// Satu pintu tulis untuk aplikasi Lentera Desa.
//
// Aplikasi web TIDAK pernah menulis ke tabel. Ia memanggil nama aksi di sini, dan
// fungsi ini memanggil RPC Postgres memakai token pengguna yang bersangkutan —
// jadi RLS, security definer, dan invarian database tetap menjadi penjaga terakhir.
//
//   POST /app-api
//   { "action": "letter.issue", "params": { "p_letter_id": "…" } }
//   → { "ok": true, "action": "letter.issue", "data": … }
//   → { "ok": false, "action": "…", "error": "Surat berstatus terbit tidak bisa diterbitkan lagi", "kode": "P0001" }
//
//   GET /app-api → daftar aksi yang tersedia (verify_jwt aktif, jadi tetap butuh token)
//
// Jaminan:
//   * hanya aksi di daftar putih yang bisa dipanggil — tidak ada SQL dari klien;
//   * parameter wajib diperiksa jenis dan panjangnya sebelum menyentuh database;
//   * tidak memakai service role: hak pengguna tetap dihormati;
//   * pesan galat Postgres diteruskan apa adanya agar UI menampilkan alasan yang sama
//     dengan yang diuji di tests/.

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "content-type, apikey, authorization",
  "Access-Control-Allow-Methods": "POST, GET, OPTIONS",
};

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY") ?? "";

type Jenis = "uuid" | "teks" | "angka" | "json";
type Aturan = {
  rpc: string;
  wajib: Record<string, Jenis>;
  boleh?: Record<string, Jenis>;
  batasTeks?: number;
};

const AKSI: Record<string, Aturan> = {
  // ---- pembelajaran PKBM (v0.5)
  "quiz.paper": { rpc: "quiz_paper", wajib: { p_quiz_id: "uuid" } },
  "quiz.start": { rpc: "quiz_start", wajib: { p_quiz_id: "uuid" } },
  "quiz.answer": {
    rpc: "quiz_answer",
    wajib: { p_attempt_id: "uuid", p_question_id: "uuid" },
    boleh: { p_option_id: "uuid", p_jawaban_text: "teks" },
    batasTeks: 2000,
  },
  "quiz.submit": { rpc: "quiz_submit", wajib: { p_attempt_id: "uuid" } },
  "lesson.complete": { rpc: "lesson_complete", wajib: { p_lesson_id: "uuid" } },

  // ---- modul desa (v0.6)
  "letter.issue": { rpc: "letter_issue", wajib: { p_letter_id: "uuid" } },
  "complaint.respond": {
    rpc: "complaint_respond",
    wajib: { p_complaint_id: "uuid", p_tanggapan: "teks" },
    boleh: { p_status: "teks" },
    batasTeks: 4000,
  },
  "asset.dispose": {
    rpc: "asset_dispose",
    wajib: { p_asset_id: "uuid", p_alasan: "teks" },
    batasTeks: 1000,
  },

  // ---- kompetensi, bukti, SKK, RPL (v0.7)
  "evidence.submit": {
    rpc: "evidence_submit",
    wajib: { p_enrollment_id: "uuid", p_competency_id: "uuid", p_jenis: "teks" },
    boleh: { p_uri: "teks", p_sha256: "teks", p_catatan: "teks" },
    batasTeks: 4000,
  },
  "verdict.record": {
    rpc: "verdict_record",
    wajib: { p_evidence_id: "uuid", p_rubric_level: "angka" },
    boleh: { p_catatan: "teks" },
    batasTeks: 2000,
  },
  "credit.award": {
    rpc: "credit_award",
    wajib: { p_enrollment_id: "uuid", p_competency_id: "uuid" },
    boleh: { p_dasar: "teks", p_catatan: "teks" },
    batasTeks: 2000,
  },
  "credit.reverse": {
    rpc: "credit_reverse",
    wajib: { p_ledger_id: "uuid", p_alasan: "teks" },
    batasTeks: 500,
  },
  "rpl.claim": {
    rpc: "rpl_claim_submit",
    wajib: { p_competency_id: "uuid", p_sumber: "teks", p_village: "uuid" },
    batasTeks: 1000,
  },
  "rpl.decide": {
    rpc: "rpl_decide",
    wajib: { p_claim_id: "uuid", p_keputusan: "teks" },
    boleh: { p_catatan: "teks" },
    batasTeks: 2000,
  },
  "library.borrow": { rpc: "library_borrow", wajib: { p_item_id: "uuid" } },
  "library.return": { rpc: "library_return", wajib: { p_loan_id: "uuid" } },

  // ---- keuangan (v0.3/v0.4)
  "transaction.create": {
    rpc: "transaction_create_draft",
    wajib: {
      p_budget_year_id: "uuid",
      p_nomor_dokumen: "teks",
      p_uraian: "teks",
      p_nilai: "angka",
    },
    boleh: {
      p_tanggal: "teks",
      p_vendor_id: "uuid",
      p_alasan_lebih_pagu: "teks",
    },
    batasTeks: 500,
  },
  "transaction.lines": {
    rpc: "transaction_set_lines",
    wajib: { p_transaction_id: "uuid", p_lines: "json" },
  },
  "transaction.submit": { rpc: "transaction_submit", wajib: { p_transaction_id: "uuid" } },
  "transaction.decide": {
    rpc: "transaction_decide",
    wajib: { p_transaction_id: "uuid", p_keputusan: "teks" },
    boleh: { p_catatan: "teks" },
    batasTeks: 2000,
  },
  "transaction.cancel": {
    rpc: "transaction_cancel",
    wajib: { p_transaction_id: "uuid", p_alasan: "teks" },
    batasTeks: 1000,
  },
  "ledger.post": {
    rpc: "post_ledger_entry",
    wajib: { p_transaction_id: "uuid" },
    boleh: { p_kode_kas: "teks" },
    batasTeks: 20,
  },

  // ---- sertifikat (v0.3/v0.4)
  "credential.issue": {
    rpc: "issue_credential",
    wajib: { p_enrollment_id: "uuid" },
    boleh: { p_judul: "teks" },
    batasTeks: 200,
  },
  "credential.revoke": {
    rpc: "revoke_credential",
    wajib: { p_credential_id: "uuid", p_alasan: "teks" },
    batasTeks: 1000,
  },
};

// pembatas laju sederhana per isolate (bukan pengganti kuota platform)
const hitungan = new Map<string, { mulai: number; jumlah: number }>();
const BATAS_PER_MENIT = 90;

function kenaBatas(userId: string): boolean {
  const sekarang = Date.now();
  const catat = hitungan.get(userId);
  if (!catat || sekarang - catat.mulai > 60_000) {
    hitungan.set(userId, { mulai: sekarang, jumlah: 1 });
    return false;
  }
  catat.jumlah++;
  return catat.jumlah > BATAS_PER_MENIT;
}

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "content-type": "application/json; charset=utf-8" },
  });
}

// Kode SQLSTATE → status HTTP. Penolakan aturan bisnis bukan kesalahan server:
// UI harus bisa membedakan "memang tidak boleh" dari "server rusak".
const STATUS_DARI_KODE: Record<string, number> = {
  "42501": 403, // insufficient_privilege — RLS / peran menolak
  "28000": 401, // invalid_authorization_specification — belum login
  P0001: 400, // raise_exception — aturan bisnis (pesan sudah berbahasa manusia)
  P0002: 404, // no_data_found
  "22023": 400, // invalid_parameter_value
  "23514": 400, // check_violation
  "23505": 409, // unique_violation
  "55000": 409, // object_not_in_prerequisite_state — mis. surat sudah terbit
};

const POLA_UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function periksa(atr: Aturan, params: Record<string, unknown>): string | null {
  const batas = atr.batasTeks ?? 1000;
  const dikenal = { ...atr.wajib, ...(atr.boleh ?? {}) };
  for (const kunci of Object.keys(params)) {
    if (!(kunci in dikenal)) return `parameter '${kunci}' tidak dikenal untuk aksi ini`;
  }
  for (const [kunci, jenis] of Object.entries(atr.wajib)) {
    if (!(kunci in params) || params[kunci] === null || params[kunci] === "") {
      return `parameter '${kunci}' wajib diisi`;
    }
  }
  for (const [kunci, jenis] of Object.entries(dikenal)) {
    const nilai = params[kunci];
    if (nilai === null || nilai === undefined) continue;
    if (jenis === "uuid") {
      if (typeof nilai !== "string" || !POLA_UUID.test(nilai)) return `parameter '${kunci}' harus uuid`;
    } else if (jenis === "teks") {
      if (typeof nilai !== "string") return `parameter '${kunci}' harus teks`;
      if (nilai.length > batas) return `parameter '${kunci}' melebihi ${batas} karakter`;
    } else if (jenis === "angka") {
      if (typeof nilai !== "number" || !Number.isFinite(nilai)) return `parameter '${kunci}' harus angka`;
    } else if (jenis === "json") {
      if (typeof nilai !== "object") return `parameter '${kunci}' harus objek/array JSON`;
    }
  }
  return null;
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });

  if (req.method === "GET") {
    return json({
      fungsi: "app-api",
      keterangan: "Semua penulisan lewat RPC; tidak ada SQL dari klien.",
      aksi: Object.entries(AKSI).map(([nama, atr]) => ({
        aksi: nama,
        rpc: atr.rpc,
        wajib: Object.keys(atr.wajib),
        opsional: Object.keys(atr.boleh ?? {}),
      })),
    });
  }
  if (req.method !== "POST") return json({ ok: false, error: "gunakan POST" }, 405);

  const auth = req.headers.get("authorization") ?? "";
  const token = auth.toLowerCase().startsWith("bearer ") ? auth.slice(7) : "";
  if (!token) return json({ ok: false, error: "token pengguna tidak ada" }, 401);

  // verifikasi token ke GoTrue, bukan sekadar membaca isinya
  const rUser = await fetch(`${SUPABASE_URL}/auth/v1/user`, {
    headers: { apikey: ANON_KEY, authorization: `Bearer ${token}` },
  });
  if (!rUser.ok) return json({ ok: false, error: "token pengguna tidak sah" }, 401);
  const pengguna = await rUser.json();
  const userId = String(pengguna?.id ?? "");
  if (!userId) return json({ ok: false, error: "token pengguna tidak sah" }, 401);
  if (kenaBatas(userId)) return json({ ok: false, error: "terlalu banyak permintaan" }, 429);

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return json({ ok: false, error: "body bukan JSON yang sah" }, 400);
  }

  const nama = String(body?.action ?? "").trim();
  const atr = AKSI[nama];
  if (!atr) {
    return json({ ok: false, error: `aksi '${nama}' tidak dikenal`, tersedia: Object.keys(AKSI) }, 404);
  }

  const params = (body?.params ?? {}) as Record<string, unknown>;
  if (typeof params !== "object" || Array.isArray(params)) {
    return json({ ok: false, action: nama, error: "params harus objek" }, 400);
  }
  const salah = periksa(atr, params);
  if (salah) return json({ ok: false, action: nama, error: salah }, 400);

  // hanya parameter yang dikenal yang diteruskan; nilai undefined dibuang
  const kirim: Record<string, unknown> = {};
  for (const kunci of Object.keys({ ...atr.wajib, ...(atr.boleh ?? {}) })) {
    if (params[kunci] !== undefined) kirim[kunci] = params[kunci];
  }

  const r = await fetch(`${SUPABASE_URL}/rest/v1/rpc/${atr.rpc}`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      apikey: ANON_KEY,
      authorization: `Bearer ${token}`,
    },
    body: JSON.stringify(kirim),
  });

  const teks = await r.text();
  let data: unknown = null;
  try {
    data = teks ? JSON.parse(teks) : null;
  } catch {
    data = teks;
  }

  if (!r.ok) {
    const kode = String((data as Record<string, unknown>)?.code ?? "");
    const pesan = String((data as Record<string, unknown>)?.message ?? teks ?? "");
    // pesan Postgres diteruskan apa adanya; status dipetakan agar penolakan aturan
    // bisnis tidak tampil sebagai kegagalan server (500)
    const status = r.status === 401 || r.status === 403
      ? 403
      : STATUS_DARI_KODE[kode] ?? r.status;
    return json({ ok: false, action: nama, rpc: atr.rpc, error: pesan.slice(0, 500), kode }, status);
  }

  return json({ ok: true, action: nama, rpc: atr.rpc, data });
});
