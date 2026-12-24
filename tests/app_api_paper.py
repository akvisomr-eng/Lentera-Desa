import sys, json
t = sys.stdin.read()
body, _, kode = t.rpartition("HTTP=")
d = json.loads(body)
data = d.get("data") or {}
print(f"HTTP={kode.strip()} soal={len(data.get('soal', []))} "
      f"ada_kunci={'kunci' in body} ada_benar={'\"benar\"' in body}")
