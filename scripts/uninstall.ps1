param(
    [string]$GamePath = ''
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common_l4d2.ps1')

$found = Resolve-L4D2Info -GamePath $GamePath -NoPrompt:([bool]$GamePath)
if (-not $found) {
    Write-Host 'Khong tim thay thu muc Left 4 Dead 2 tren may nay.' -ForegroundColor Yellow
    exit 0
}

$TargetDir = $found.TargetDir
$ManifestPath = Join-Path $TargetDir '_usb_8players_manifest.txt'
$BackupListPath = Join-Path $TargetDir '_usb_8players_backed_up.txt'
$BackupDir = Join-Path $TargetDir '_usb_8players_backup'

$removed = 0
$restored = 0
$dirsToCheck = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

function Add-ParentDirs([string]$FullPath) {
    $parent = Split-Path -Parent $FullPath
    while ($parent -and $parent.Length -gt $TargetDir.Length) {
        $leaf = Split-Path -Leaf $parent
        # Never remove top-level left4dead2\addons or left4dead2\cfg
        if ((Split-Path -Parent $parent) -ieq $TargetDir -and ($leaf -ieq 'addons' -or $leaf -ieq 'cfg')) {
            break
        }
        [void]$dirsToCheck.Add($parent)
        $parent = Split-Path -Parent $parent
    }
}

$backedUpSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
if (Test-Path $BackupListPath) {
    foreach ($line in (Get-Content -Path $BackupListPath -Encoding UTF8)) {
        $rel = $line.Trim()
        if (-not $rel) { continue }
        [void]$backedUpSet.Add($rel)
        $bkFile = Join-Path $BackupDir $rel
        $origDest = Join-Path $TargetDir $rel
        if (Test-Path $bkFile) {
            $origParent = Split-Path -Parent $origDest
            if (-not (Test-Path $origParent)) { New-Item -ItemType Directory -Force -Path $origParent | Out-Null }
            Copy-Item -Force -Path $bkFile -Destination $origDest
            $restored++
        }
    }
}

if (Test-Path $ManifestPath) {
    $files = Get-Content -Path $ManifestPath -Encoding UTF8 | Where-Object { $_.Trim() -ne '' }
    foreach ($rel in $files) {
        $relTrim = $rel.Trim()
        $full = Join-Path $TargetDir $relTrim
        if (-not $backedUpSet.Contains($relTrim) -and (Test-Path $full)) {
            Remove-Item -Force $full -ErrorAction SilentlyContinue
            $removed++
        }
        Add-ParentDirs $full
    }
}

# Clean up standalone HUD and all runtime-generated leftovers (even if manifest is absent)
$extraFiles = @(
    'addons\usb_8player_hud.vpk',
    'addons\sourcemod\data\sqlite\clientprefs-sqlite.sq3',
    'addons\sourcemod\data\sqlite\clientprefs-sqlite.sq3-journal',
    'addons\sourcemod\data\sqlite\clientprefs-sqlite.sq3-wal',
    'addons\sourcemod\data\sqlite\clientprefs-sqlite.sq3-shm',
    'addons\sourcemod\gamedata\left4dhooks.temp.txt',
    'cfg\sourcemod\basevotes.cfg',
    'cfg\sourcemod\funcommands.cfg',
    'cfg\sourcemod\funvotes.cfg',
    'cfg\sourcemod\l4dinfectedbots.cfg',
    'cfg\sourcemod\left4dhooks.cfg',
    'cfg\sourcemod\usb_team_hud.cfg',
    'cfg\sourcemod\usb_dynamic_horde.cfg',
    'cfg\sourcemod\AI_HardSI.cfg',
    'cfg\sourcemod\l4dmultislots.cfg',
    'cfg\sourcemod\plugin.survivor_chat_select.cfg'
)
foreach ($rel in $extraFiles) {
    $full = Join-Path $TargetDir $rel
    if (-not $backedUpSet.Contains($rel) -and (Test-Path $full)) {
        Remove-Item -Force $full -ErrorAction SilentlyContinue
        $removed++
    }
    Add-ParentDirs $full
}

# Clean SourceMod runtime logs
$smLogs = Join-Path $TargetDir 'addons\sourcemod\logs'
if (Test-Path $smLogs) {
    Get-ChildItem -Path $smLogs -File -ErrorAction SilentlyContinue | ForEach-Object {
        Remove-Item -Force $_.FullName -ErrorAction SilentlyContinue
        $removed++
    }
    [void]$dirsToCheck.Add($smLogs)
}

# Ensure standard mod dirs are checked for empty cleanup
foreach ($relDir in @('addons\sourcemod', 'addons\metamod', 'cfg\sourcemod', 'cfg\AI_HardSI')) {
    $dFull = Join-Path $TargetDir $relDir
    if (Test-Path $dFull) {
        Get-ChildItem -Path $dFull -Recurse -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            [void]$dirsToCheck.Add($_.FullName)
        }
        [void]$dirsToCheck.Add($dFull)
    }
}

# Remove manifest and backup artifacts
Remove-Item -Force $ManifestPath -ErrorAction SilentlyContinue
Remove-Item -Force $BackupListPath -ErrorAction SilentlyContinue
if (Test-Path $BackupDir) {
    Remove-Item -Recurse -Force $BackupDir -ErrorAction SilentlyContinue
}

# Prune empty folders deepest-first
foreach ($d in ($dirsToCheck | Sort-Object Length -Descending)) {
    if ((Test-Path $d) -and ((Get-ChildItem $d -Force -ErrorAction SilentlyContinue | Measure-Object).Count -eq 0)) {
        Remove-Item -Force $d -ErrorAction SilentlyContinue
    }
}

if ($removed -eq 0 -and $restored -eq 0) {
    Write-Host "Khong tim thay file mod hay HUD nao de go tai: $TargetDir" -ForegroundColor Yellow
} else {
    Write-Host "[OK] Da go sach $removed file mod/log va khoi phuc $restored file goc tai: $TargetDir" -ForegroundColor Green
    Write-Host 'Left 4 Dead 2 da quay ve ban goc sach (co the choi server cong cong Valve binh thuong).' -ForegroundColor Cyan
}
