// Edge Function: verify-credential
// Verifikasi sertifikat publik tanpa login.
// GET  /verify-credential?nomor=LD/2026/0001
// POST /verify-credential  { "nomor": "LD/2026/0001" }
//
// Pembatasan laju 30 percobaan/jam per IP dijalankan di database (fungsi verify_credential).
// IP di-hash dengan garam rahasia CRED_IP_SALT sehingga IP mentah tidak pernah disimpan.

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "content-type, apikey, authorization",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
};

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
const SALT = Deno.env.get("CRED_IP_SALT") ?? "";

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "content-type": "application/json; charset=utf-8" },
  });
}

async function hashIp(ip: string): Promise<string> {
  const data = new TextEncoder().encode(`${ip}|${SALT}`);
  const digest = await crypto.subtle.digest("SHA-256", data);
  return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, "0")).join("");
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });

  let nomor: string | null = null;
  if (req.method === "GET") {
    nomor = new URL(req.url).searchParams.get("nomor");
  } else if (req.method === "POST") {
    try {
      const body = await req.json();
      nomor = typeof body?.nomor === "string" ? body.nomor : null;
    } catch {
      return json({ error: "body bukan JSON yang sah" }, 400);
    }
  } else {
    return json({ error: "gunakan GET atau POST" }, 405);
  }

  if (!nomor || nomor.trim().length < 4) {
    return json({ error: "parameter nomor wajib diisi (min. 4 karakter)" }, 400);
  }

  const ip = (req.headers.get("x-forwarded-for") ?? "").split(",")[0].trim();
  const ipHash = ip ? await hashIp(ip) : null;

  const res = await fetch(`${SUPABASE_URL}/rest/v1/rpc/verify_credential`, {
    method: "POST",
    headers: {
      "content-type": "application/json",
      apikey: ANON_KEY,
      Authorization: `Bearer ${ANON_KEY}`,
    },
    body: JSON.stringify({
      p_nomor: nomor.trim(),
      p_ip_hash: ipHash,
      p_user_agent: (req.headers.get("user-agent") ?? "").slice(0, 300) || null,
    }),
  });

  const teks = await res.text();

  if (!res.ok) {
    const terlaluBanyak = teks.includes("Terlalu banyak");
    return json(
      { error: terlaluBanyak ? "Terlalu banyak percobaan. Coba lagi nanti." : "Verifikasi gagal", detail: teks },
      terlaluBanyak ? 429 : 400,
    );
  }

  const baris = JSON.parse(teks);
  const hasil = Array.isArray(baris) ? baris[0] : baris;
  if (!hasil) return json({ error: "tidak ada hasil" }, 404);

  return json({
    nomor: hasil.nomor,
    judul: hasil.judul,
    status: hasil.status,
    nama_desa: hasil.nama_desa,
    diterbitkan: hasil.issued_at,
    dicabut: hasil.revoked_at,
    pesan: hasil.pesan,
  });
});
