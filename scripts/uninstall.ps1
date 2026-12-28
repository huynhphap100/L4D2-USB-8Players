param(
    [string]$GamePath = ''
)

$ErrorActionPreference = 'Stop'

function Find-InstalledTarget {
    $regSteam = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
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
        $cand = Join-Path $lib 'steamapps\common\Left 4 Dead 2\left4dead2'
        if (Test-Path (Join-Path $cand '_usb_8players_manifest.txt')) { return $cand }
    }
    foreach ($drv in (Get-PSDrive -PSProvider FileSystem | Where-Object { $_.Root -match '^[A-Z]:\\$' })) {
        foreach ($sub in @(
            'Steam\steamapps\common\Left 4 Dead 2\left4dead2',
            'SteamLibrary\steamapps\common\Left 4 Dead 2\left4dead2',
            'Programs\Steam\steamapps\common\Left 4 Dead 2\left4dead2',
            'Games\Left 4 Dead 2\left4dead2',
            'Left 4 Dead 2\left4dead2'
        )) {
            $cand = Join-Path $drv.Root $sub
            if (Test-Path (Join-Path $cand '_usb_8players_manifest.txt')) { return $cand }
        }
    }
    return $null
}

$TargetDir = $null
if ($GamePath) {
    $cand = if (Test-Path (Join-Path $GamePath 'left4dead2\_usb_8players_manifest.txt')) { Join-Path $GamePath 'left4dead2' } else { $GamePath }
    if (Test-Path (Join-Path $cand '_usb_8players_manifest.txt')) { $TargetDir = $cand }
} else {
    $TargetDir = Find-InstalledTarget
}

if (-not $TargetDir) {
    Write-Host 'Khong tim thay bo mod USB da cai tren may nay (khong co _usb_8players_manifest.txt).' -ForegroundColor Yellow
    exit 0
}

$ManifestPath = Join-Path $TargetDir '_usb_8players_manifest.txt'
$files = Get-Content -Path $ManifestPath -Encoding UTF8 | Where-Object { $_.Trim() -ne '' }
$removed = 0
$dirsToCheck = New-Object System.Collections.Generic.HashSet[string]

foreach ($rel in $files) {
    $full = Join-Path $TargetDir $rel
    if (Test-Path $full) {
        Remove-Item -Force $full -ErrorAction SilentlyContinue
        $removed++
    }
    $parent = Split-Path -Parent $full
    while ($parent -and $parent.Length -gt $TargetDir.Length) {
        [void]$dirsToCheck.Add($parent)
        $parent = Split-Path -Parent $parent
    }
}

# Remove empty folders deepest-first
foreach ($d in ($dirsToCheck | Sort-Object Length -Descending)) {
    if ((Test-Path $d) -and ((Get-ChildItem $d -Force -ErrorAction SilentlyContinue | Measure-Object).Count -eq 0)) {
        Remove-Item -Force $d -ErrorAction SilentlyContinue
    }
}

Remove-Item -Force $ManifestPath -ErrorAction SilentlyContinue
Write-Host "[OK] Da go sach $removed file mod khoi: $TargetDir" -ForegroundColor Green
Write-Host 'Left 4 Dead 2 da quay ve ban goc sach (co the choi server cong cong Valve binh thuong).' -ForegroundColor Cyan
