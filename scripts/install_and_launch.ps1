param(
    [switch]$InstallOnly,
    [string]$GamePath = ''
)

$ErrorActionPreference = 'Stop'
$UsbRoot = Split-Path -Parent $PSScriptRoot
$PackDir = Join-Path $UsbRoot 'pack'

function Find-L4D2Dir {
    # 1. Registry + libraryfolders.vdf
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
        if (Test-Path (Join-Path $cand 'left4dead2.exe')) {
            return @{ GameDir = $cand; SteamExe = $(if ($regSteam) { Join-Path $regSteam 'steam.exe' } else { '' }) }
        }
    }
    # 2. Fallback scan common cyber-cafe locations across drives
    $subPaths = @(
        'Steam\steamapps\common\Left 4 Dead 2',
        'SteamLibrary\steamapps\common\Left 4 Dead 2',
        'Program Files (x86)\Steam\steamapps\common\Left 4 Dead 2',
        'Program Files\Steam\steamapps\common\Left 4 Dead 2',
        'Programs\Steam\steamapps\common\Left 4 Dead 2',
        'Games\Steam\steamapps\common\Left 4 Dead 2',
        'Games\Left 4 Dead 2',
        'Online Games\Steam\steamapps\common\Left 4 Dead 2',
        'Online Games\Left 4 Dead 2',
        'Game Online\Left 4 Dead 2',
        'Left 4 Dead 2'
    )
    foreach ($drv in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -match '^[A-Z]:\\$' })) {
        foreach ($sub in $subPaths) {
            $cand = Join-Path $drv.Root $sub
            if (Test-Path (Join-Path $cand 'left4dead2.exe')) {
                $steamExe = ''
                if ($regSteam -and (Test-Path (Join-Path $regSteam 'steam.exe'))) { $steamExe = Join-Path $regSteam 'steam.exe' }
                return @{ GameDir = $cand; SteamExe = $steamExe }
            }
        }
    }
    return $null
}

Write-Host '================================================' -ForegroundColor Cyan
Write-Host '  L4D2 USB 8-12+ PLAYERS & HARDER ZOMBIES PACK' -ForegroundColor Cyan
Write-Host '================================================' -ForegroundColor Cyan

if (-not (Test-Path $PackDir)) {
    Write-Host "[LOI] Khong tim thay thu muc pack: $PackDir" -ForegroundColor Red
    exit 1
}

$found = $null
if ($GamePath -and (Test-Path (Join-Path $GamePath 'left4dead2.exe'))) {
    $regSteam = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    $steamExe = if ($regSteam) { Join-Path ($regSteam -replace '/', '\') 'steam.exe' } else { '' }
    $found = @{ GameDir = $GamePath; SteamExe = $steamExe }
} else {
    $found = Find-L4D2Dir
}

while (-not $found) {
    Write-Host ''
    Write-Host 'Khong tu dong tim thay Left 4 Dead 2 tren may nay.' -ForegroundColor Yellow
    $manual = Read-Host 'Nhap duong dan thu muc Left 4 Dead 2 (vi du D:\SteamLibrary\steamapps\common\Left 4 Dead 2) hoac Enter de thoat'
    if (-not $manual) { exit 1 }
    $manual = $manual.Trim('"').Trim()
    if (Test-Path (Join-Path $manual 'left4dead2.exe')) {
        $regSteam = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
        $steamExe = if ($regSteam) { Join-Path ($regSteam -replace '/', '\') 'steam.exe' } else { '' }
        $found = @{ GameDir = $manual; SteamExe = $steamExe }
    } else {
        Write-Host 'Khong thay left4dead2.exe trong thu muc vua nhap. Thu lai!' -ForegroundColor Red
    }
}

$GameDir = $found.GameDir
$SteamExe = $found.SteamExe
$TargetDir = Join-Path $GameDir 'left4dead2'
$ManifestPath = Join-Path $TargetDir '_usb_8players_manifest.txt'

Write-Host "[OK] Tim thay game: $GameDir" -ForegroundColor Green
Write-Host 'Dang chep bo plugin vao game (khoang 2-5 giay)...'

$installedFiles = New-Object System.Collections.Generic.List[string]
$files = Get-ChildItem -Path $PackDir -Recurse -File
foreach ($f in $files) {
    $rel = $f.FullName.Substring($PackDir.Length).TrimStart('\')
    $dest = Join-Path $TargetDir $rel
    $destParent = Split-Path -Parent $dest
    if (-not (Test-Path $destParent)) {
        New-Item -ItemType Directory -Force -Path $destParent | Out-Null
    }
    Copy-Item -Force -Path $f.FullName -Destination $dest
    $installedFiles.Add($rel)
}

Set-Content -Path $ManifestPath -Value $installedFiles -Encoding UTF8
Write-Host "[OK] Da cai xong $($installedFiles.Count) file vao: $TargetDir" -ForegroundColor Green

# Detect active LAN IPv4
$ips = @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
    Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' -and $_.InterfaceAlias -notlike '*Loopback*' -and $_.InterfaceAlias -notlike '*vEthernet*' } |
    Select-Object -ExpandProperty IPAddress -Unique)

Write-Host ''
Write-Host '------------------------------------------------' -ForegroundColor Yellow
Write-Host '  THONG TIN DE BAN BE KET NOI:' -ForegroundColor Yellow
if ($ips.Count -gt 0) {
    foreach ($ip in $ips) {
        Write-Host "  Mo console (~) va go:  connect $ip" -ForegroundColor White
    }
} else {
    Write-Host '  (Khong doc duoc IP LAN - dung nut Invite Friends tren Steam)' -ForegroundColor White
}
Write-Host '  Lenh chat huu ich trong game:  !join  |  !away  |  !muladdbot 4' -ForegroundColor Gray
Write-Host '------------------------------------------------' -ForegroundColor Yellow

if ($InstallOnly) {
    Write-Host '[DONE] Che do -InstallOnly hoan tat.' -ForegroundColor Green
    exit 0
}

Write-Host ''
Write-Host 'Dang mo Left 4 Dead 2 voi co -insecure +sv_setmax 31 -console ...' -ForegroundColor Cyan
Write-Host '(Luu y: co -insecure chi tat VAC khi ban mo phong rieng voi ban be.' -ForegroundColor Gray
Write-Host ' Khi nao muon vao server cong cong cua Valve, mo lai game binh thuong qua Steam.)' -ForegroundColor Gray

if ($SteamExe -and (Test-Path $SteamExe)) {
    Start-Process 'steam://run/550//-insecure%20%2Bsv_setmax%2031%20-console'
} else {
    Start-Process -FilePath (Join-Path $GameDir 'left4dead2.exe') -ArgumentList @('-insecure', '+sv_setmax', '31', '-console')
}
Write-Host '[OK] Da gui lenh mo game. Chuc ca nhom choi vui!' -ForegroundColor Green
