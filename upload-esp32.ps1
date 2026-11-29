param(
    [string]$Port,
    [switch]$CompileOnly,
    [switch]$Monitor
)

$ErrorActionPreference = 'Stop'
$repoRoot = $PSScriptRoot
$sketchDir = Join-Path $repoRoot 'esp32\librasense_node'
$secretsFile = Join-Path $sketchDir 'secrets.h'

# Cari binary arduino-cli
$cliPaths = @(
    'D:\Arduino\Arduino IDE\resources\app\lib\backend\resources\arduino-cli.exe',
    'arduino-cli'
)

$cli = $null
foreach ($p in $cliPaths) {
    if (Test-Path $p) {
        $cli = $p
        break
    }
    if (Get-Command $p -ErrorAction SilentlyContinue) {
        $cli = $p
        break
    }
}

if (-not $cli) {
    Write-Error "arduino-cli.exe tidak ditemukan. Pastikan Arduino IDE terpasang di D:\Arduino atau tambahkan ke PATH."
    exit 1
}

Write-Host "=============================================" -ForegroundColor Cyan
Write-Host " LibraSense ESP32 Firmware Build & Upload" -ForegroundColor Cyan
Write-Host "=============================================" -ForegroundColor Cyan

# Cek secrets.h
if (-not (Test-Path $secretsFile)) {
    Write-Error "File secrets.h tidak ditemukan di $sketchDir!"
    exit 1
}

$apiBase = (Get-Content $secretsFile | Select-String -Pattern '#define\s+LIBRASENSE_API_BASE\s+"([^"]+)"').Matches.Groups[1].Value
Write-Host "[Konfigurasi] API Base: $apiBase" -ForegroundColor Green

# 1. Kompilasi firmware
Write-Host "`n[1/2] Mengompilasi sketch..." -ForegroundColor Yellow
& $cli compile --fqbn esp32:esp32:esp32 $sketchDir
if ($LASTEXITCODE -ne 0) {
    Write-Error "Kompilasi gagal!"
    exit $LASTEXITCODE
}
Write-Host "[ok] Kompilasi berhasil!" -ForegroundColor Green

if ($CompileOnly) {
    Write-Host "`nSelesai (mode CompileOnly). Firmware siap diunggah." -ForegroundColor Cyan
    exit 0
}

# 2. Deteksi Port COM
if (-not $Port) {
    $rawBoards = & $cli board list
    Write-Host "`nDaftar Port Serial saat ini:" -ForegroundColor Gray
    $rawBoards | Out-String | Write-Host -ForegroundColor Gray

    # Cari port baru selain COM1, COM3, COM4 yang biasanya sistem internal
    $detected = @()
    foreach ($line in ($rawBoards -split "`n")) {
        if ($line -match '^(COM\d+)\s+serial') {
            $p = $matches[1]
            if ($p -notin @('COM1', 'COM3', 'COM4')) {
                $detected += $p
            }
        }
    }

    if ($detected.Count -eq 1) {
        $Port = $detected[0]
        Write-Host "Port ESP32 terdeteksi otomatis: $Port" -ForegroundColor Cyan
    } elseif ($detected.Count -gt 1) {
        $Port = $detected[0]
        Write-Host "Beberapa port terdeteksi ($($detected -join ', ')). Menggunakan port pertama: $Port" -ForegroundColor Yellow
    } else {
        $Port = 'COM6'
        Write-Host "ESP32 belum terdeteksi otomatis, menggunakan port default: $Port" -ForegroundColor Yellow
        Write-Host "Tips: Tancapkan kabel USB ESP32 atau gunakan parameter: .\upload-esp32.ps1 -Port COMx" -ForegroundColor DarkGray
    }
}

# 3. Unggah Firmware
Write-Host "`n[2/2] Mengunggah ke $Port..." -ForegroundColor Yellow
& $cli upload -p $Port --fqbn esp32:esp32:esp32 $sketchDir
if ($LASTEXITCODE -ne 0) {
    Write-Host "`n[gagal] Gagal mengunggah ke $Port." -ForegroundColor Red
    Write-Host "Pastikan:" -ForegroundColor Yellow
    Write-Host "  1. ESP32 sudah ditancapkan ke port USB." -ForegroundColor White
    Write-Host "  2. Port COM sesuai (cek Device Manager)." -ForegroundColor White
    Write-Host "  3. Tekan dan tahan tombol BOOT pada ESP32 bila proses upload stuck di 'Connecting...'." -ForegroundColor White
    Write-Host "Contoh pemakaian: .\upload-esp32.ps1 -Port COM6`n" -ForegroundColor Cyan
    exit $LASTEXITCODE
}

Write-Host "`n[ok] Firmware berhasil diunggah ke ESP32 ($Port)!" -ForegroundColor Green

# 4. Monitor serial jika diminta
if ($Monitor) {
    Write-Host "`nMembuka serial monitor di $Port (115200 baud)... (Tekan Ctrl+C untuk keluar)" -ForegroundColor Cyan
    & $cli monitor -p $Port --config baudrate=115200
}
