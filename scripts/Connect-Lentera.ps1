#requires -Version 5.1
<#
.SYNOPSIS
  Menyambungkan repo Lentera Desa ke GitHub dan/atau Supabase dari komputer Anda.

.DESCRIPTION
  Skrip ini hanya berjalan di komputer Anda. Token dibaca secara tersembunyi
  (Read-Host -AsSecureString), dipakai sebentar sebagai variabel lingkungan proses,
  lalu dihapus — tidak ditulis ke disk, tidak masuk riwayat PowerShell, tidak
  masuk repo.

  Aksi yang tersedia:
    Verify   periksa alat, remote, commit terakhir, status login gh, secret CI
    Push     kirim seluruh riwayat ke GitHub (pakai gh bila ada, jika tidak pakai PAT)
    Bundle   buat bundel .bundle untuk dibawa ke mesin lain
    Secrets  pasang secret GitHub Actions (SUPABASE_ACCESS_TOKEN, _PROJECT_REF, _DB_PASSWORD)
    Deploy   terapkan migrasi + fungsi Edge dari komputer Anda lewat Supabase CLI
    All      Push + Secrets

.EXAMPLE
  .\scripts\Connect-Lentera.ps1 -Action Verify

.EXAMPLE
  .\scripts\Connect-Lentera.ps1 -Action Push -Branch main

.EXAMPLE
  # sekali saja: setelah ini CI yang men-deploy fungsi Edge setiap ada push
  .\scripts\Connect-Lentera.ps1 -Action All
#>
[CmdletBinding()]
param(
    [ValidateSet('Verify', 'Push', 'Bundle', 'Secrets', 'Deploy', 'All')]
    [string]$Action = 'Verify',

    [string]$RepoUrl = 'https://github.com/akvisomr-eng/Lentera-Desa.git',
    [string]$SshUrl = 'git@github.com:akvisomr-eng/Lentera-Desa.git',
    [string]$ProjectRef = 'lhhqqffnxnqlgzjgsaua',
    [string]$Branch = 'main',

    # pakai SSH alih-alih HTTPS (butuh kunci SSH yang sudah terpasang di GitHub)
    [switch]$UseSsh,

    # jangan pasang secret CI (kalau repo ini bukan milik Anda)
    [switch]$SkipCiSecrets
)

$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
Set-Location $Root

function Tulis-Judul($t) { Write-Host "`n== $t" -ForegroundColor Cyan }
function Tulis-Ok($t) { Write-Host "   OK   $t" -ForegroundColor Green }
function Tulis-Info($t) { Write-Host "   ..   $t" -ForegroundColor DarkGray }
function Tulis-Awas($t) { Write-Host "   !    $t" -ForegroundColor Yellow }
function Tulis-Gagal($t) { Write-Host "   X    $t" -ForegroundColor Red }

function Ada-Alat($nama) {
    return $null -ne (Get-Command $nama -ErrorAction SilentlyContinue)
}

function Baca-Rahasia($label) {
    $aman = Read-Host -Prompt "   $label (tidak akan ditampilkan)" -AsSecureString
    $bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($aman)
    try { return [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
    finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }
}

# ------------------------------------------------------------------ Verify
function Jalankan-Verify {
    Tulis-Judul 'Alat yang tersedia'
    foreach ($alat in @('git', 'gh', 'supabase')) {
        if (Ada-Alat $alat) { Tulis-Ok "$alat terpasang" } else { Tulis-Awas "$alat tidak ada (opsional, tergantung aksi)" }
    }

    Tulis-Judul 'Repo lokal'
    if (-not (Test-Path (Join-Path $Root '.git'))) { Tulis-Gagal "bukan repo git: $Root"; return }
    git remote get-url origin 2>$null | ForEach-Object { Tulis-Info "remote origin: $_" }
    Tulis-Ok ("commit terakhir: " + (git log --oneline -1))
    $kotor = (git status --porcelain)
    if ($kotor) { Tulis-Awas 'ada perubahan belum di-commit' } else { Tulis-Ok 'working tree bersih' }

    Tulis-Judul 'GitHub'
    if (Ada-Alat 'gh') {
        gh auth status 2>&1 | ForEach-Object { Tulis-Info $_ }
        try {
            $jarak = git rev-list --count 'origin/main..HEAD' 2>$null
            if ($jarak) { Tulis-Info "commit yang belum terkirim: $jarak" }
        } catch { }
        $secret = gh secret list 2>$null
        if ($secret) { Tulis-Ok 'secret CI terpasang'; $secret | ForEach-Object { Tulis-Info $_ } }
        else { Tulis-Awas 'belum ada secret CI (jalankan -Action Secrets)' }
    } else {
        Tulis-Awas 'gh tidak terpasang — Push akan memakai PAT; Secret tidak bisa dipasang otomatis'
    }

    Tulis-Judul 'Supabase'
    Tulis-Info "proyek: $ProjectRef"
    try {
        $r = Invoke-WebRequest -Uri "https://$ProjectRef.supabase.co/auth/v1/health" -UseBasicParsing -TimeoutSec 15
        Tulis-Ok "Auth service menjawab HTTP $($r.StatusCode)"
    } catch { Tulis-Awas "tidak bisa menghubungi proyek: $($_.Exception.Message)" }
    if (Ada-Alat 'supabase') { supabase projects list 2>&1 | Select-Object -First 5 | ForEach-Object { Tulis-Info $_ } }
}

# ------------------------------------------------------------------ Push
function Jalankan-Push {
    Tulis-Judul 'Menyiapkan branch'
    $sekarang = (git rev-parse --abbrev-ref HEAD).Trim()
    if ($sekarang -ne $Branch) {
        Tulis-Info "mengganti nama branch '$sekarang' -> '$Branch'"
        git branch -M $Branch
    }
    Tulis-Ok "branch: $Branch"

    if ($UseSsh) {
        git remote set-url origin $SshUrl
        Tulis-Info "remote memakai SSH: $SshUrl"
        git push -u origin $Branch
        if ($LASTEXITCODE -ne 0) { Tulis-Gagal 'push gagal — periksa kunci SSH Anda'; return }
        Tulis-Ok 'selesai'; return
    }

    git remote set-url origin $RepoUrl
    Tulis-Info "remote memakai HTTPS: $RepoUrl"

    # jalur 1: gh CLI (token disimpan di credential store OS, bukan di repo)
    if (Ada-Alat 'gh') {
        $status = gh auth status 2>&1
        if ($LASTEXITCODE -eq 0) {
            Tulis-Info 'memakai sesi gh yang sudah login'
            gh auth setup-git 2>$null | Out-Null
            git push -u origin $Branch
            if ($LASTEXITCODE -eq 0) { Tulis-Ok 'push selesai lewat gh'; return }
            Tulis-Awas 'push lewat gh gagal, mencoba dengan PAT'
        }
    }

    # jalur 2: PAT dari input tersembunyi, dipakai sebagai env var proses saja
    $token = Baca-Rahasia 'Personal Access Token GitHub (scope: repo)'
    if ([string]::IsNullOrWhiteSpace($token)) { Tulis-Gagal 'token kosong'; return }

    $askpass = Join-Path ([IO.Path]::GetTempPath()) ("lentera-askpass-" + [guid]::NewGuid().ToString('N') + '.cmd')
    try {
        # git memanggil skrip ini; ia menjawab username lalu password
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

    if ($kode -eq 0) { Tulis-Ok "push selesai: $RepoUrl" }
    else { Tulis-Gagal 'push gagal — pastikan token punya scope repo dan repo sudah dibuat' }
}

# ------------------------------------------------------------------ Bundle
function Jalankan-Bundle {
    Tulis-Judul 'Membuat bundel riwayat'
    $sha = (git rev-parse --short HEAD).Trim()
    $folder = Join-Path $Root 'artifacts'
    New-Item -ItemType Directory -Force -Path $folder | Out-Null
    $file = Join-Path $folder "lentera-desa-$sha.bundle"
    git bundle create $file --all
    if ($LASTEXITCODE -eq 0) {
        Tulis-Ok "bundel: $file"
        Tulis-Info "di mesin lain: git clone `"$file`" lentera-desa"
    } else { Tulis-Gagal 'gagal membuat bundel' }
}

# ------------------------------------------------------------------ Secrets
function Jalankan-Secrets {
    Tulis-Judul 'Secret GitHub Actions (untuk deploy otomatis)'
    if (-not (Ada-Alat 'gh')) { Tulis-Gagal 'gh CLI tidak terpasang: https://cli.github.com'; return }
    gh auth status 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) { Tulis-Gagal 'belum login gh — jalankan: gh auth login'; return }
    if ($SkipCiSecrets) { Tulis-Awas 'dilewati karena -SkipCiSecrets'; return }

    Tulis-Info "token akses Supabase dibuat di: https://supabase.com/dashboard/account/tokens"
    $pat = Baca-Rahasia 'Supabase access token (sbp_...)'
    if (-not [string]::IsNullOrWhiteSpace($pat)) {
        $pat | gh secret set SUPABASE_ACCESS_TOKEN
        Tulis-Ok 'SUPABASE_ACCESS_TOKEN terpasang'
    }
    $ProjectRef | gh secret set SUPABASE_PROJECT_REF
    Tulis-Ok "SUPABASE_PROJECT_REF = $ProjectRef"

    $jawab = Read-Host '   Pasang SUPABASE_DB_PASSWORD juga? (y/N)'
    if ($jawab -match '^[Yy]') {
        $db = Baca-Rahasia 'kata sandi database proyek'
        if (-not [string]::IsNullOrWhiteSpace($db)) {
            $db | gh secret set SUPABASE_DB_PASSWORD
            Tulis-Ok 'SUPABASE_DB_PASSWORD terpasang'
        }
    }
    Tulis-Info 'Mulai sekarang, setiap push yang menyentuh supabase/functions/ akan men-deploy fungsi Edge otomatis.'
}

# ------------------------------------------------------------------ Deploy
function Jalankan-Deploy {
    Tulis-Judul 'Deploy dari komputer Anda (Supabase CLI)'
    if (-not (Ada-Alat 'supabase')) {
        Tulis-Gagal 'Supabase CLI tidak ada. Pasang dulu:'
        Write-Host '     scoop install supabase    # atau: npm i -g supabase'
        return
    }
    if ([string]::IsNullOrWhiteSpace($env:SUPABASE_ACCESS_TOKEN)) {
        $pat = Baca-Rahasia 'Supabase access token (sbp_...)'
        if ([string]::IsNullOrWhiteSpace($pat)) { Tulis-Gagal 'token kosong'; return }
        $env:SUPABASE_ACCESS_TOKEN = $pat
    } else { Tulis-Info 'memakai SUPABASE_ACCESS_TOKEN dari lingkungan' }

    try {
        supabase link --project-ref $ProjectRef
        if ($LASTEXITCODE -ne 0) { Tulis-Gagal 'link gagal'; return }
        Tulis-Ok 'proyek tertaut'

        $jawab = Read-Host '   Terapkan migrasi (supabase db push)? (y/N)'
        if ($jawab -match '^[Yy]') {
            supabase db push
            if ($LASTEXITCODE -eq 0) { Tulis-Ok 'migrasi diterapkan' } else { Tulis-Awas 'migrasi dilewati/gagal — periksa keluaran di atas' }
        } else { Tulis-Info 'migrasi dilewati' }

        supabase functions deploy app-api --project-ref $ProjectRef
        if ($LASTEXITCODE -eq 0) { Tulis-Ok 'fungsi Edge app-api ter-deploy' } else { Tulis-Awas 'deploy fungsi gagal' }
    } finally {
        if (-not [string]::IsNullOrWhiteSpace($env:SUPABASE_ACCESS_TOKEN) -and $pat) {
            Remove-Item Env:\SUPABASE_ACCESS_TOKEN -ErrorAction SilentlyContinue
        }
    }
}

# ------------------------------------------------------------------ jalan
Write-Host 'Lentera Desa — penyambung repo & Supabase' -ForegroundColor White
Write-Host "folder kerja: $Root" -ForegroundColor DarkGray

switch ($Action) {
    'Verify' { Jalankan-Verify }
    'Push' { Jalankan-Push; Jalankan-Verify }
    'Bundle' { Jalankan-Bundle }
    'Secrets' { Jalankan-Secrets }
    'Deploy' { Jalankan-Deploy }
    'All' { Jalankan-Push; Jalankan-Secrets; Jalankan-Verify }
}

Write-Host "`nSelesai. Tidak ada token yang disimpan skrip ini di disk." -ForegroundColor DarkGray
