#!/usr/bin/env python3
"""Membuat Lentera-Setup.ps1 — satu berkas PowerShell yang membawa seluruh riwayat repo.

Berkas hasilnya berdiri sendiri: pengguna tidak perlu punya repo, bundel, atau git bundle
terpisah. Skrip menulis bundel yang tertanam ke disk, meng-clone-nya, lalu (opsional)
mendorongnya ke GitHub.

    python3 scripts/make_setup_ps1.py            # tulis Lentera-Setup.ps1 di akar repo
    python3 scripts/make_setup_ps1.py --keluar D:/Folder
"""
import base64
import hashlib
import pathlib
import subprocess
import sys

akar = pathlib.Path(__file__).resolve().parent.parent
keluar = pathlib.Path(sys.argv[2]) if "--keluar" in sys.argv else akar.parent
tujuan = (keluar / "Lentera-Setup.ps1").resolve()

head = subprocess.run(["git", "-C", str(akar), "rev-parse", "--short", "HEAD"],
                      capture_output=True, text=True).stdout.strip()
bundel = pathlib.Path("/tmp/lentera-setup.bundle")
subprocess.run(["git", "-C", str(akar), "bundle", "create", str(bundel), "--all"],
               check=True, capture_output=True)
isi = bundel.read_bytes()
sidik = hashlib.sha256(isi).hexdigest()
b64 = base64.b64encode(isi).decode("ascii")
b64_berbaris = "\n".join(b64[i:i + 180] for i in range(0, len(b64), 180))

TEMPLATE = r"""#requires -Version 5.1
<#
.SYNOPSIS
  Lentera Setup — menyiapkan repo Lentera Desa di komputer ini lalu mengirimnya ke GitHub.

.DESCRIPTION
  Berkas ini berdiri sendiri: seluruh riwayat repo (termasuk migrasi SQL, fungsi Edge,
  aplikasi, uji, dan dokumentasi) tertanam di dalamnya sebagai bundel git.

  Skrip akan:
    1. menulis bundel tertanam ke berkas sementara,
    2. meng-clone-nya menjadi repo utuh di folder tujuan,
    3. mengarahkan remote ke GitHub,
    4. mendorongnya (opsional, default ya).

  Personal Access Token tidak pernah ditulis ke disk: diminta lewat
  Read-Host -AsSecureString, dipakai sebagai variabel lingkungan proses lewat
  GIT_ASKPASS sementara, lalu dihapus bersama berkas bantuannya.

.EXAMPLE
  .\Lentera-Setup.ps1

.EXAMPLE
  .\Lentera-Setup.ps1 -Target C:\Kerja\Lentera -SkipPush

.EXAMPLE
  .\Lentera-Setup.ps1 -UseSsh
#>
[CmdletBinding()]
param(
    [string]$Target = (Join-Path $HOME 'Lentera-Desa'),
    [string]$RepoUrl = 'https://github.com/akvisomr-eng/Lentera-Desa.git',
    [string]$SshUrl = 'git@github.com:akvisomr-eng/Lentera-Desa.git',
    [string]$Branch = 'main',
    [switch]$SkipPush,
    [switch]$UseSsh
)

$ErrorActionPreference = 'Stop'

function Judul($t) { Write-Host "`n== $t" -ForegroundColor Cyan }
function Ok($t) { Write-Host "   OK   $t" -ForegroundColor Green }
function Info($t) { Write-Host "   ..   $t" -ForegroundColor DarkGray }
function Awas($t) { Write-Host "   !    $t" -ForegroundColor Yellow }
function Gagal($t) { Write-Host "   X    $t" -ForegroundColor Red }

function Baca-Rahasia($label) {
    $aman = Read-Host -Prompt "   $label (tidak ditampilkan)" -AsSecureString
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($aman)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}

Write-Host 'Lentera Desa — pemasangan repo di komputer ini' -ForegroundColor White
Info "versi tertanam : COMMIT_SHA"
Info "sidik bundel   : SHA256_SINGKAT"
Info "folder tujuan  : $Target"

# ---------------------------------------------------------------- 1. prasyarat
Judul 'Memeriksa git'
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Gagal 'git belum terpasang. Pasang dulu: winget install --id Git.Git -e'
    Write-Host '     Sesudah terpasang, tutup dan buka lagi PowerShell, lalu jalankan berkas ini lagi.'
    return
}
Ok ("git " + ((git --version) -replace 'git version ', ''))

# ---------------------------------------------------------------- 2. siapkan folder
Judul 'Menyiapkan folder'
if ((Test-Path $Target) -and (Test-Path (Join-Path $Target '.git'))) {
    Awas "sudah ada repo di $Target"
    $lanjut = Read-Host '   Pakai folder itu (isinya tidak ditimpa) dan langsung dorong? (y/N)'
    if ($lanjut -notmatch '^[Yy]') { Info 'dibatalkan.'; return }
} else {
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Target) | Out-Null
}

# ---------------------------------------------------------------- 3. tulis bundel
__DATA_BUNDEL__
Judul 'Menulis bundel riwayat tertanam'
$bundel = Join-Path $env:TEMP ("lentera-" + [guid]::NewGuid().ToString('N') + '.bundle')
$b64 = $BASE64 -replace '\s', ''
[IO.File]::WriteAllBytes($bundel, [Convert]::FromBase64String($b64))
$ukuran = [math]::Round((Get-Item $bundel).Length / 1MB, 2)
Ok "bundel $ukuran MB ditulis ke $bundel"
Remove-Variable b64 -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- 4. clone
Judul 'Membuat repo lokal'
if (-not (Test-Path (Join-Path $Target '.git'))) {
    git clone $bundel $Target
    if ($LASTEXITCODE -ne 0) { Gagal 'clone gagal'; return }
    Ok "repo dibuat di $Target"
} else {
    Info 'memakai repo yang sudah ada'
}
Set-Location $Target
$sekarang = (git rev-parse --abbrev-ref HEAD).Trim()
if ($sekarang -ne $Branch) {
    Info "mengganti nama branch '$sekarang' -> '$Branch'"
    git branch -M $Branch
}
Ok ("branch: " + $Branch)
Info ("commit terakhir: " + (git log --oneline -1))
Info ("isi: " + ((Get-ChildItem -Force -Name | Where-Object { $_ -ne '.git' }) -join ', '))

# ---------------------------------------------------------------- 5. remote
Judul 'Mengarahkan remote'
$alamat = if ($UseSsh) { $SshUrl } else { $RepoUrl }
git remote remove origin 2>$null
git remote add origin $alamat
Ok "origin = $alamat"

# ---------------------------------------------------------------- 6. push
if ($SkipPush) {
    Judul 'Push dilewati (-SkipPush)'
    Info "nanti: cd `"$Target`"; .\scripts\Connect-Lentera.ps1 -Action Push"
    Remove-Item $bundel -ErrorAction SilentlyContinue
    return
}

Judul 'Mengirim ke GitHub'
$kode = 1
if ((Get-Command gh -ErrorAction SilentlyContinue) -and -not $UseSsh) {
    gh auth status 2>&1 | Out-Null
    if ($LASTEXITCODE -eq 0) {
        Info 'memakai sesi gh yang sudah login'
        gh auth setup-git 2>$null | Out-Null
        git push -u origin $Branch
        $kode = $LASTEXITCODE
    }
}

if ($kode -ne 0 -and -not $UseSsh) {
    $token = Baca-Rahasia 'Personal Access Token GitHub (scope: repo)'
    if ([string]::IsNullOrWhiteSpace($token)) { Gagal 'token kosong'; Remove-Item $bundel -ErrorAction SilentlyContinue; return }
    $askpass = Join-Path $env:TEMP ("lentera-askpass-" + [guid]::NewGuid().ToString('N') + '.cmd')
    try {
        @(
            '@echo off',
            'echo %1 | findstr /I "Username" >nul',
            'if %errorlevel%==0 (echo x-access-token) else (echo %LENTERA_GIT_TOKEN%)'
        ) | Set-Content -Path $askpass -Encoding ASCII
        $env:LENTERA_GIT_TOKEN = $token
        $env:GIT_ASKPASS = $askpass
        $env:GIT_TERMINAL_PROMPT = '0'
        git -c credential.helper= push -u origin $Branch
        $kode = $LASTEXITCODE
    } finally {
        Remove-Item Env:\LENTERA_GIT_TOKEN -ErrorAction SilentlyContinue
        Remove-Item Env:\GIT_ASKPASS -ErrorAction SilentlyContinue
        Remove-Item Env:\GIT_TERMINAL_PROMPT -ErrorAction SilentlyContinue
        Remove-Item $askpass -ErrorAction SilentlyContinue
        $token = $null
    }
} elseif ($UseSsh) {
    git push -u origin $Branch
    $kode = $LASTEXITCODE
}

Remove-Item $bundel -ErrorAction SilentlyContinue

# ---------------------------------------------------------------- 7. hasil
if ($kode -eq 0) {
    Judul 'Selesai'
    Ok "riwayat terkirim ke $alamat"
    Write-Host ''
    Write-Host '   Langkah berikutnya (dari folder repo):' -ForegroundColor White
    Write-Host "     cd `"$Target`""
    Write-Host '     .\scripts\Connect-Lentera.ps1 -Action Secrets    # agar fungsi Edge ter-deploy otomatis'
    Write-Host '     .\scripts\Connect-Lentera.ps1 -Action Verify'
    Write-Host ''
    Write-Host '   Aplikasi bisa langsung dibuka:' -ForegroundColor White
    Write-Host "     start `"$Target\app\lentera-desa.html`""
} else {
    Judul 'Push gagal'
    Awas 'Repo lokal sudah jadi; hanya pengirimannya yang belum berhasil.'
    Write-Host '     Periksa:'
    Write-Host '       - repo tujuan sudah dibuat di GitHub (harus kosong, tanpa README)'
    Write-Host '       - token punya scope "repo" dan belum kedaluwarsa'
    Write-Host '       - bila memakai akun berbeda: gh auth login'
    Write-Host "     Ulangi tanpa memasang ulang repo:  cd `"$Target`"; .\scripts\Connect-Lentera.ps1 -Action Push"
}

Write-Host "`nTidak ada token yang tersimpan di disk oleh skrip ini." -ForegroundColor DarkGray
"""

data_tertanam = "$BASE64 = @'\n" + b64_berbaris + "\n'@"
ps = (TEMPLATE
      .replace("COMMIT_SHA", head)
      .replace("SHA256_SINGKAT", sidik[:16])
      .replace("__DATA_BUNDEL__", data_tertanam))

tujuan.write_text(ps, encoding="utf-8-sig")
print(f"menulis {tujuan} ({tujuan.stat().st_size/1e6:.2f} MB, commit {head}, sha256 {sidik[:16]})")
