param(
    [string]$GamePath = ''
)

$ErrorActionPreference = 'Stop'
$UsbRoot = Split-Path -Parent $PSScriptRoot
$VpkSrc = Join-Path $UsbRoot 'pack\addons\usb_8player_hud.vpk'

function Find-L4D2Dir {
    $regSteam = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    if (-not $regSteam) {
        $regSteam = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' -ErrorAction SilentlyContinue).InstallPath
    }
    $libs = New-Object System.Collections.Generic.List[string]
    if ($regSteam) {
        $regSteam = $regSteam -replace '/', '\'
        $libs.Add($regSteam)
        $vdf = Join-Path $regSteam 'steamapps\libraryfolders.vdf'
        if (Test-Path $vdf) {
            $txt = Get-Content $vdf -Raw -ErrorAction SilentlyContinue
            foreach ($m in [regex]::Matches($txt, '"path"\s+"([^"]+)"')) {
                $p = $m.Groups[1].Value -replace '\\\\', '\'
                if (-not $libs.Contains($p)) { $libs.Add($p) }
            }
        }
    }
    foreach ($lib in $libs) {
        $cand = Join-Path $lib 'steamapps\common\Left 4 Dead 2'
        if (Test-Path (Join-Path $cand 'left4dead2.exe')) { return $cand }
    }
    foreach ($drv in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -match '^[A-Z]:\\$' })) {
        foreach ($sub in @(
            'Steam\steamapps\common\Left 4 Dead 2',
            'SteamLibrary\steamapps\common\Left 4 Dead 2',
            'Programs\Steam\steamapps\common\Left 4 Dead 2',
            'Games\Steam\steamapps\common\Left 4 Dead 2',
            'Games\Left 4 Dead 2',
            'Online Games\Left 4 Dead 2',
            'Left 4 Dead 2'
        )) {
            $cand = Join-Path $drv.Root $sub
            if (Test-Path (Join-Path $cand 'left4dead2.exe')) { return $cand }
        }
    }
    return $null
}

Write-Host '================================================' -ForegroundColor Cyan
Write-Host '  CAI HUD 8 NGUOI (CHAN DUNG + THANH MAU MAU)' -ForegroundColor Cyan
Write-Host '  (Khong cai SourceMod, khong can -insecure, VAC-safe)' -ForegroundColor Gray
Write-Host '================================================' -ForegroundColor Cyan

if (-not (Test-Path $VpkSrc)) {
    Write-Host "[LOI] Khong tim thay file: $VpkSrc" -ForegroundColor Red
    exit 1
}

$GameDir = if ($GamePath -and (Test-Path (Join-Path $GamePath 'left4dead2.exe'))) { $GamePath } else { Find-L4D2Dir }
while (-not $GameDir) {
    $manual = Read-Host 'Nhap duong dan thu muc Left 4 Dead 2 (Enter de thoat)'
    if (-not $manual) { exit 1 }
    $manual = $manual.Trim('"').Trim()
    if (Test-Path (Join-Path $manual 'left4dead2.exe')) { $GameDir = $manual }
    else { Write-Host 'Khong thay left4dead2.exe o duong dan nay!' -ForegroundColor Red }
}

$AddonsDir = Join-Path $GameDir 'left4dead2\addons'
if (-not (Test-Path $AddonsDir)) { New-Item -ItemType Directory -Force -Path $AddonsDir | Out-Null }
Copy-Item -Force $VpkSrc (Join-Path $AddonsDir 'usb_8player_hud.vpk')
Write-Host "[OK] Da cai usb_8player_hud.vpk vao: $AddonsDir" -ForegroundColor Green
Write-Host 'Mo Left 4 Dead 2 binh thuong qua Steam la thay ngay HUD 8 nguoi!' -ForegroundColor Cyan
