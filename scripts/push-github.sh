#!/usr/bin/env bash
# Push riwayat Lentera Desa ke GitHub tanpa menyimpan token di mana pun.
#
#   GITHUB_TOKEN=ghp_xxx ./scripts/push-github.sh        # token lewat variabel lingkungan
#   ./scripts/push-github.sh                             # atau pakai kredensial git yang sudah tersimpan
#   ./scripts/push-github.sh --ssh                       # bila Anda memakai kunci SSH
#
# Token TIDAK pernah ditulis ke disk, tidak masuk riwayat shell, dan tidak masuk repo.
set -euo pipefail

remote="${REMOTE:-origin}"
url_https="https://github.com/akvisomr-eng/Lentera-Desa.git"
url_ssh="git@github.com:akvisomr-eng/Lentera-Desa.git"

cd "$(dirname "$0")/.."

if [ "${1:-}" = "--ssh" ]; then
  git remote set-url "$remote" "$url_ssh"
  echo "remote $remote → $url_ssh"
  git push -u "$remote" HEAD
  exit $?
fi

git remote set-url "$remote" "$url_https"

if [ -z "${GITHUB_TOKEN:-}" ]; then
  echo "Tidak ada GITHUB_TOKEN. Mencoba kredensial git yang tersimpan…"
  git push -u "$remote" HEAD
  exit $?
fi

# askpass sementara: memberi token ke git hanya untuk satu perintah push ini.
sementara="$(mktemp -d)"
trap 'rm -rf "$sementara"' EXIT
cat >"$sementara/askpass.sh" <<'SH'
#!/bin/sh
case "$1" in
  *Username*) echo "x-access-token" ;;
  *Password*) echo "$GITHUB_TOKEN" ;;
  *) echo "" ;;
esac
SH
chmod +x "$sementara/askpass.sh"

echo "Push $(git rev-parse --short HEAD) → $url_https"
GIT_ASKPASS="$sementara/askpass.sh" GIT_TERMINAL_PROMPT=0 \
  git -c credential.helper= push -u "$remote" HEAD

echo "Selesai. Periksa: $url_https"
