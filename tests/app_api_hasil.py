import sys, json
t = sys.stdin.read()
body, _, kode = t.rpartition("HTTP=")
kode = kode.strip()
try:
    d = json.loads(body)
except Exception:
    print(f"HTTP={kode} | {body[:100]}"); raise SystemExit
if d.get("ok"):
    data = d.get("data")
    if isinstance(data, dict) and "skor" in data:
        print(f"HTTP={kode} ok | skor {data['skor']}, benar {data['jumlah_benar']}/{data['jumlah_soal']}, {data['status']}")
    elif isinstance(data, dict):
        kunci = [k for k in ("nomor", "status", "tanggapan", "nama", "id") if data.get(k)]
        print(f"HTTP={kode} ok | " + ", ".join(f"{k}={str(data[k])[:40]}" for k in kunci) if kunci else f"HTTP={kode} ok | {json.dumps(data, ensure_ascii=False)[:80]}")
    else:
        print(f"HTTP={kode} ok | {json.dumps(data, ensure_ascii=False)[:80]}")
else:
    print(f"HTTP={kode} TOLAK | {d.get('error')}")
