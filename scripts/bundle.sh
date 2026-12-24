#!/usr/bin/env bash
# Membuat bundel riwayat git — bisa dipindahkan ke mesin lain tanpa kredensial:
#   git clone artifacts/lentera-desa-<sha>.bundle lentera-desa
set -euo pipefail
cd "$(dirname "$0")/.."
sha="$(git rev-parse --short HEAD)"
mkdir -p artifacts
rm -f artifacts/lentera-desa-*.bundle
git bundle create "artifacts/lentera-desa-$sha.bundle" --all
echo "bundel: artifacts/lentera-desa-$sha.bundle"
git bundle verify "artifacts/lentera-desa-$sha.bundle" | tail -2
