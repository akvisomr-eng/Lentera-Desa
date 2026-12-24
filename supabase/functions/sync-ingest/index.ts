// Edge Function: sync-ingest
// Menerima kiriman event dari perangkat lapangan yang bekerja offline.
//
// POST /sync-ingest
// { "device_id": "hp-kader-01",
//   "events": [ { "local_seq": 12, "entitas": "attendance_records",
//                 "payload": { "village_id": "...", "enrollment_id": "...",
//                              "session_date": "2026-12-24", "status": "hadir" } } ] }
//
// Jaminan:
//   * idempoten — (device_id, local_seq) unik, kiriman ulang tidak menggandakan data;
//   * recorded_by/created_by selalu diisi dari token, bukan dari payload klien;
//   * village_id ada di level kiriman karena sebagian tabel tujuan tidak punya kolom itu;
//   * RLS tetap berlaku karena penulisan memakai token pengguna, bukan service role.

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "content-type, apikey, authorization",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
// entitas yang boleh dikirim dari perangkat offline, plus kolom identitas pencatat
// yang selalu diisi server (tidak boleh datang dari payload klien)
const ENTITAS_DIIZINKAN: Record<string, { identitas: string | null }> = {
  attendance_records: { identitas: "recorded_by" },
  assessments: { identitas: "created_by" },
  assessment_scores: { identitas: null },
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...CORS, "content-type": "application/json; charset=utf-8" },
  });
}

function subDariJwt(token: string): string | null {
  try {
    const bagian = token.split(".")[1].replace(/-/g, "+").replace(/_/g, "/");
    const payload = JSON.parse(atob(bagian));
    return typeof payload.sub === "string" ? payload.sub : null;
  } catch {
    return null;
  }
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ error: "gunakan POST" }, 405);

  const auth = req.headers.get("authorization") ?? "";
  const token = auth.toLowerCase().startsWith("bearer ") ? auth.slice(7) : "";
  const userId = token ? subDariJwt(token) : null;
  if (!userId) return json({ error: "token pengguna tidak sah" }, 401);

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return json({ error: "body bukan JSON yang sah" }, 400);
  }

  const deviceId = String(body?.device_id ?? "").trim();
  const events = Array.isArray(body?.events) ? body.events : null;
  // desa pemilik perangkat; boleh juga diturunkan dari payload event pertama (kompatibilitas)
  const villageId = String(
    body?.village_id ?? (Array.isArray(events) ? events.find((e: any) => e?.payload?.village_id)?.payload?.village_id ?? "" : ""),
  ).trim();
  if (!deviceId) return json({ error: "device_id wajib" }, 400);
  if (!events) return json({ error: "events wajib berupa array" }, 400);
  if (!villageId) return json({ error: "village_id wajib di level kiriman" }, 400);
  if (events.length === 0) return json({ diterima: 0, duplikat: 0, gagal: [] });
  if (events.length > 200) return json({ error: "maksimum 200 event per kiriman" }, 413);

  const headers = {
    "content-type": "application/json",
    apikey: ANON_KEY,
    authorization: `Bearer ${token}`,
  };

  const hasil = { diterima: 0, duplikat: 0, gagal: [] as Array<{ local_seq: number; error: string }> };

  for (const ev of events as Array<Record<string, unknown>>) {
    const localSeq = Number(ev?.local_seq);
    const entitas = String(ev?.entitas ?? "");
    const payload = (ev?.payload ?? null) as Record<string, unknown> | null;

    if (!Number.isFinite(localSeq) || !payload) {
      hasil.gagal.push({ local_seq: localSeq, error: "local_seq atau payload tidak sah" });
      continue;
    }
    const aturan = ENTITAS_DIIZINKAN[entitas];
    if (!aturan) {
      hasil.gagal.push({ local_seq: localSeq, error: `entitas '${entitas}' belum didukung` });
      continue;
    }
    // 1. catat event lebih dulu lewat RPC (idempoten, tanpa RETURNING sehingga
    //    tidak terganjal kebijakan SELECT yang sempit pada sync_events)
    const rCatat = await fetch(`${SUPABASE_URL}/rest/v1/rpc/sync_record_event`, {
      method: "POST",
      headers,
      body: JSON.stringify({
        p_village: villageId,
        p_device: deviceId,
        p_local_seq: localSeq,
        p_entitas: entitas,
        p_payload: payload,
      }),
    });

    if (!rCatat.ok) {
      hasil.gagal.push({ local_seq: localSeq, error: `sync_record_event: ${(await rCatat.text()).slice(0, 300)}` });
      continue;
    }
    const baru = await rCatat.json();
    if (baru !== true) {
      hasil.duplikat++;
      continue;
    }

    // 2. terapkan ke tabel tujuan dengan identitas dari token
    const data: Record<string, unknown> = { ...payload };
    if (aturan.identitas) data[aturan.identitas] = userId;
    const rApply = await fetch(`${SUPABASE_URL}/rest/v1/${entitas}`, {
      method: "POST",
      headers: { ...headers, prefer: "return=minimal" },
      body: JSON.stringify([data]),
    });

    if (rApply.ok || rApply.status === 409) {
      // 409 = baris sudah ada (mis. kehadiran pada tanggal yang sama) — dianggap berhasil
      hasil.diterima++;
    } else {
      hasil.gagal.push({ local_seq: localSeq, error: `terapkan: ${(await rApply.text()).slice(0, 300)}` });
    }
  }

  return json(hasil);
});
