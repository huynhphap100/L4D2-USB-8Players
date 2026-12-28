param(
    [string]$GamePath = '',
    [switch]$Install,
    [switch]$Uninstall
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common_l4d2.ps1')

$UsbRoot = Split-Path -Parent $PSScriptRoot
$VpkSrc = Join-Path $UsbRoot 'pack\addons\usb_8player_hud.vpk'

Write-Host '================================================' -ForegroundColor Cyan
Write-Host '  CAI / GO HUD 8-12 NGUOI (CHAN DUNG + THANH MAU)' -ForegroundColor Cyan
Write-Host '  (Khong cai SourceMod, khong can -insecure, VAC-safe)' -ForegroundColor Gray
Write-Host '================================================' -ForegroundColor Cyan

$found = Resolve-L4D2Info -GamePath $GamePath -NoPrompt:($Install -or $Uninstall)
if (-not $found) {
    Write-Host 'Khong tim thay thu muc Left 4 Dead 2.' -ForegroundColor Yellow
    exit 1
}

$AddonsDir = Join-Path $found.TargetDir 'addons'
$VpkDest = Join-Path $AddonsDir 'usb_8player_hud.vpk'
$isInstalled = Test-Path $VpkDest
$statusText = if ($isInstalled) { 'Dang cai' } else { 'Chua cai' }

Write-Host "[INFO] Game: $($found.GameDir)" -ForegroundColor Gray
Write-Host "[INFO] Trang thai HUD hien tai: $statusText" -ForegroundColor $(if ($isInstalled) { 'Green' } else { 'Yellow' })

$mode = ''
if ($Install) {
    $mode = '1'
} elseif ($Uninstall) {
    $mode = '2'
} else {
    Write-Host ''
    Write-Host '   [1] Cai HUD 8-12 nguoi (choi phong nhom dong)'
    Write-Host '   [2] Go HUD 8-12 nguoi (tra lai thanh mau 4 nguoi goc khi choi phong thuong)'
    $mode = (Read-Host 'Nhap 1 hoac 2 (Enter de thoat)').Trim()
}

if ($mode -eq '1') {
    if (-not (Test-Path $VpkSrc)) {
        Write-Host "[LOI] Khong tim thay file: $VpkSrc" -ForegroundColor Red
        exit 1
    }
    if (-not (Test-Path $AddonsDir)) { New-Item -ItemType Directory -Force -Path $AddonsDir | Out-Null }
    Copy-Item -Force $VpkSrc $VpkDest
    Write-Host "[OK] Da cai usb_8player_hud.vpk vao: $AddonsDir" -ForegroundColor Green
    Write-Host 'Mo Left 4 Dead 2 binh thuong qua Steam la thay ngay HUD 8-12 nguoi!' -ForegroundColor Cyan
} elseif ($mode -eq '2') {
    if (Test-Path $VpkDest) {
        Remove-Item -Force $VpkDest
        Write-Host "[OK] Da go usb_8player_hud.vpk khoi: $AddonsDir" -ForegroundColor Green
        Write-Host 'Da tra lai thanh mau 4 nguoi goc khi vao choi phong thuong.' -ForegroundColor Cyan
    } else {
        Write-Host '[INFO] HUD 8-12 nguoi chua duoc cai nen khong can go.' -ForegroundColor Yellow
    }
} else {
    Write-Host 'Da huy, khong thay doi gi.' -ForegroundColor Gray
}
