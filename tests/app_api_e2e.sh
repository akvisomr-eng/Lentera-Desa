#!/usr/bin/env bash
# Uji end-to-end app-api memakai JWT pengguna sungguhan.
# Butuh akun uji sekretaris@uji.test dan warga@uji.test (lihat docs/api.md §9).
set -u
# Anon key di bawah adalah kunci *publishable* (memang dikirim ke peramban), bukan
# rahasia. Bisa ditimpa lewat variabel lingkungan.
URL="${SUPABASE_URL:-https://lhhqqffnxnqlgzjgsaua.supabase.co}"
ANON="${SUPABASE_ANON_KEY:-eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImxoaHFxZmZueG5xbGd6amdzYXVhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3OTgwNzU3NjYsImV4cCI6MjExMzY1MTc2Nn0.jvtZnmLG2Cum4QQ8Y9UROk54jsqvtEV2CYlF-hC4Qbc}"

login() {
  curl -s -X POST "$URL/auth/v1/token?grant_type=password" \
    -H "apikey: $ANON" -H "content-type: application/json" \
    -d "{\"email\":\"$1\",\"password\":\"RahasiaUji2026\"}" \
  | python3 -c 'import sys,json;print(json.load(sys.stdin).get("access_token",""))'
}

TS=$(login sekretaris@uji.test)
TW=$(login warga@uji.test)
[ -z "$TS" ] && { echo "login staf gagal"; exit 1; }
[ -z "$TW" ] && { echo "login warga gagal"; exit 1; }

hasil() { python3 "$(dirname "$0")/app_api_hasil.py"; }

api() {
  curl -s -w 'HTTP=%{http_code}' -X POST "$URL/functions/v1/app-api" \
    -H "apikey: $ANON" -H "authorization: Bearer $1" \
    -H "content-type: application/json" -d "$2"
}

echo "=== GET daftar aksi (dengan token)"
curl -s "$URL/functions/v1/app-api" -H "apikey: $ANON" -H "authorization: Bearer $TS" | head -c 130; echo

echo -n "=== tanpa token                     : "
curl -s -o /dev/null -w 'HTTP=%{http_code}\n' -X POST "$URL/functions/v1/app-api" \
  -H "apikey: $ANON" -H "content-type: application/json" -d '{"action":"letter.issue","params":{}}'

echo -n "=== aksi tak dikenal                : "; api "$TS" '{"action":"sql.raw","params":{"q":"select 1"}}' | hasil
echo -n "=== parameter bukan uuid           : "; api "$TS" '{"action":"letter.issue","params":{"p_letter_id":"bukan-uuid"}}' | hasil
echo -n "=== parameter asing                : "; api "$TS" '{"action":"letter.issue","params":{"p_letter_id":"80000000-0000-0000-0000-0000000000f1","p_admin":true}}' | hasil
echo -n "=== staf terbitkan surat           : "; api "$TS" '{"action":"letter.issue","params":{"p_letter_id":"80000000-0000-0000-0000-0000000000f1"}}' | hasil
echo -n "=== terbitkan ulang (409)          : "; api "$TS" '{"action":"letter.issue","params":{"p_letter_id":"80000000-0000-0000-0000-0000000000f1"}}' | hasil
echo -n "=== staf tanggapi pengaduan        : "; api "$TS" '{"action":"complaint.respond","params":{"p_complaint_id":"81000000-0000-0000-0000-0000000000f1","p_tanggapan":"Petugas dijadwalkan pekan ini.","p_status":"diproses"}}' | hasil
echo -n "=== tolak aduan tanpa alasan       : "; api "$TS" '{"action":"complaint.respond","params":{"p_complaint_id":"81000000-0000-0000-0000-0000000000f1","p_tanggapan":"tidak","p_status":"ditolak"}}' | hasil
echo -n "=== hapus buku aset                : "; api "$TS" '{"action":"asset.dispose","params":{"p_asset_id":"82000000-0000-0000-0000-0000000000f1","p_alasan":"Rusak berat, biaya perbaikan melebihi nilai"}}' | hasil
echo -n "=== hapus buku alasan 5 huruf      : "; api "$TS" '{"action":"asset.dispose","params":{"p_asset_id":"82000000-0000-0000-0000-0000000000f2","p_alasan":"rusak"}}' | hasil
echo -n "=== hapus buku alasan 4 huruf      : "; api "$TS" '{"action":"asset.dispose","params":{"p_asset_id":"82000000-0000-0000-0000-0000000000f3","p_alasan":"rusa"}}' | hasil

echo -n "=== warga naskah soal              : "
api "$TW" '{"action":"quiz.paper","params":{"p_quiz_id":"72000000-0000-0000-0000-000000000001"}}' \
  | python3 "$(dirname "$0")/app_api_paper.py"

ATT=$(curl -s -X POST "$URL/functions/v1/app-api" -H "apikey: $ANON" \
  -H "authorization: Bearer $TW" -H "content-type: application/json" \
  -d '{"action":"quiz.start","params":{"p_quiz_id":"72000000-0000-0000-0000-000000000001"}}' \
  | python3 -c 'import sys,json;print(json.load(sys.stdin)["data"])')

for pair in '73000000-0000-0000-0000-000000000001 74000000-0000-0000-0000-000000000001' \
            '73000000-0000-0000-0000-000000000002 74000000-0000-0000-0000-000000000004' \
            '73000000-0000-0000-0000-000000000003 -'; do
  set -- $pair
  if [ "$2" = "-" ]; then
    badan="{\"action\":\"quiz.answer\",\"params\":{\"p_attempt_id\":\"$ATT\",\"p_question_id\":\"$1\",\"p_jawaban_text\":\"  LIMA \"}}"
  else
    badan="{\"action\":\"quiz.answer\",\"params\":{\"p_attempt_id\":\"$ATT\",\"p_question_id\":\"$1\",\"p_option_id\":\"$2\"}}"
  fi
  curl -s -o /dev/null -X POST "$URL/functions/v1/app-api" -H "apikey: $ANON" \
    -H "authorization: Bearer $TW" -H "content-type: application/json" -d "$badan"
done

echo -n "=== kumpulkan kuis (nilai otomatis) : "; api "$TW" "{\"action\":\"quiz.submit\",\"params\":{\"p_attempt_id\":\"$ATT\"}}" | hasil
echo -n "=== tandai materi selesai          : "; api "$TW" '{"action":"lesson.complete","params":{"p_lesson_id":"71000000-0000-0000-0000-000000000001"}}' | hasil
echo -n "=== warga terbitkan surat (403)    : "; api "$TW" '{"action":"letter.issue","params":{"p_letter_id":"80000000-0000-0000-0000-0000000000f1"}}' | hasil
echo -n "=== warga tanggapi aduan (403)     : "; api "$TW" '{"action":"complaint.respond","params":{"p_complaint_id":"81000000-0000-0000-0000-0000000000f1","p_tanggapan":"saya warga desa"}}' | hasil
echo -n "=== warga hapus buku aset (403)    : "; api "$TW" '{"action":"asset.dispose","params":{"p_asset_id":"82000000-0000-0000-0000-0000000000f2","p_alasan":"coba-coba hapus aset"}}' | hasil
