param(
    [switch]$InstallOnly,
    [string]$GamePath = ''
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common_l4d2.ps1')

$UsbRoot = Split-Path -Parent $PSScriptRoot
$PackDir = Join-Path $UsbRoot 'pack'

Write-Host '================================================' -ForegroundColor Cyan
Write-Host '  L4D2 USB 7-12 PLAYERS & HARDER ZOMBIES PACK' -ForegroundColor Cyan
Write-Host '================================================' -ForegroundColor Cyan

if (-not (Test-Path $PackDir)) {
    Write-Host "[LOI] Khong tim thay thu muc pack: $PackDir" -ForegroundColor Red
    exit 1
}

$found = Resolve-L4D2Info -GamePath $GamePath -NoPrompt:$InstallOnly
if (-not $found) {
    exit 1
}

$GameDir = $found.GameDir
$SteamExe = $found.SteamExe
$TargetDir = $found.TargetDir
$ManifestPath = Join-Path $TargetDir '_usb_8players_manifest.txt'
$BackupListPath = Join-Path $TargetDir '_usb_8players_backed_up.txt'
$BackupDir = Join-Path $TargetDir '_usb_8players_backup'

Write-Host "[OK] Tim thay game: $GameDir" -ForegroundColor Green
Write-Host 'Dang sao luu file goc va chep bo plugin vao game (khoang 2-5 giay)...'

$prevManifest = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
if (Test-Path $ManifestPath) {
    foreach ($line in (Get-Content -Path $ManifestPath -Encoding UTF8)) {
        $trim = $line.Trim()
        if ($trim) { [void]$prevManifest.Add($trim) }
    }
}

$backedUpSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
if (Test-Path $BackupListPath) {
    foreach ($line in (Get-Content -Path $BackupListPath -Encoding UTF8)) {
        $trim = $line.Trim()
        if ($trim) { [void]$backedUpSet.Add($trim) }
    }
}

$installedFiles = New-Object System.Collections.Generic.List[string]
$files = Get-ChildItem -Path $PackDir -Recurse -File
foreach ($f in $files) {
    $rel = $f.FullName.Substring($PackDir.Length).TrimStart('\')
    $dest = Join-Path $TargetDir $rel
    $destParent = Split-Path -Parent $dest

    # Back up pre-existing vanilla files before first overwrite
    if ((Test-Path $dest) -and (-not $prevManifest.Contains($rel)) -and (-not $backedUpSet.Contains($rel))) {
        $bkDest = Join-Path $BackupDir $rel
        $bkParent = Split-Path -Parent $bkDest
        if (-not (Test-Path $bkParent)) {
            New-Item -ItemType Directory -Force -Path $bkParent | Out-Null
        }
        Copy-Item -Force -Path $dest -Destination $bkDest
        [void]$backedUpSet.Add($rel)
    }

    if (-not (Test-Path $destParent)) {
        New-Item -ItemType Directory -Force -Path $destParent | Out-Null
    }
    Copy-Item -Force -Path $f.FullName -Destination $dest
    $installedFiles.Add($rel)
}

Set-Content -Path $ManifestPath -Value $installedFiles -Encoding UTF8
if ($backedUpSet.Count -gt 0) {
    $sortedBk = $backedUpSet | Sort-Object
    Set-Content -Path $BackupListPath -Value $sortedBk -Encoding UTF8
    Write-Host "[OK] Da sao luu $($backedUpSet.Count) file goc vao: $BackupDir" -ForegroundColor Gray
}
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
Write-Host '  Lenh chat huu ich trong game:  !join  |  !away  |  !csm  |  !muladdbot 4' -ForegroundColor Gray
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
