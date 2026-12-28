$ErrorActionPreference = 'Stop'
$UsbRoot = Split-Path -Parent $PSScriptRoot
$PackDir = Join-Path $UsbRoot 'pack'
$PresetsDir = Join-Path $UsbRoot 'presets'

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
    return $null
}

Write-Host '================================================' -ForegroundColor Cyan
Write-Host '  CHINH DO KHO, SO NGUOI & SO BOT MAC DINH' -ForegroundColor Cyan
Write-Host '================================================' -ForegroundColor Cyan
Write-Host ''
Write-Host '1. Chon muc do kho quai:' -ForegroundColor Yellow
Write-Host '   [1] Vua tay (7-8 nguoi: toi da 6 quai dac biet, 1 Tank)'
Write-Host '   [2] Kho cang (MAC DINH: toi da 8 quai dac biet, 2 Tank)'
Write-Host '   [3] Dia nguc (Sieu dong: toi da 10-12 quai dac biet, 2-3 Tank)'
$diffChoice = Read-Host 'Nhap 1, 2 hoac 3 (Enter = giu nguyen)'

Write-Host ''
Write-Host '2. Chon so nguoi choi toi da:' -ForegroundColor Yellow
Write-Host '   [8] 8 nguoi'
Write-Host '   [10] 10 nguoi'
Write-Host '   [12] 12 nguoi (MAC DINH)'
Write-Host '   [16] 16 nguoi'
$maxChoice = Read-Host 'Nhap 8, 10, 12 hoac 16 (Enter = giu nguyen)'

Write-Host ''
Write-Host '3. So nhan vat toi thieu (co tha bot khong):' -ForegroundColor Yellow
Write-Host '   [1] Khong tha bot du co 1-3 nguoi (MAC DINH, chi co nguoi that)'
Write-Host '   [4] Giu du 4 nhan vat nhu game goc (thieu nguoi se co bot bu du 4)'
Write-Host '   [8] Luon co san du 8 nhan vat ngay tu dau (thieu nguoi se la bot)'
$botChoice = Read-Host 'Nhap 1, 4 hoac 8 (Enter = giu nguyen)'

$presetMap = @{
    '1' = '1_vua_tay'
    '2' = '2_kho_cang'
    '3' = '3_dia_nguc'
}

$targets = @($PackDir)
$installed = Find-InstalledTarget
if ($installed) { $targets += $installed }

foreach ($t in $targets) {
    if ($diffChoice -and $presetMap.ContainsKey($diffChoice)) {
        $src = Join-Path $PresetsDir $presetMap[$diffChoice]
        Copy-Item -Force (Join-Path $src 'coop.cfg') (Join-Path $t 'addons\sourcemod\data\l4dinfectedbots\coop.cfg')
        Copy-Item -Force (Join-Path $src 'usb_difficulty.cfg') (Join-Path $t 'cfg\usb_difficulty.cfg')
    }

    if ($maxChoice -in @('8', '10', '12', '16')) {
        $ls = Join-Path $t 'cfg\listenserver.cfg'
        if (Test-Path $ls) {
            $txt = Get-Content $ls -Raw
            $txt = [regex]::Replace($txt, '(?m)^sv_maxplayers\s+\d+', "sv_maxplayers $maxChoice")
            $txt = [regex]::Replace($txt, '(?m)^sv_visiblemaxplayers\s+\d+', "sv_visiblemaxplayers $maxChoice")
            Set-Content -Path $ls -Value $txt -Encoding UTF8 -NoNewline
        }
        foreach ($cf in @((Join-Path $t 'cfg\usb_slots.cfg'), (Join-Path $t 'cfg\sourcemod\l4dmultislots.cfg'))) {
            if (Test-Path $cf) {
                $txt = Get-Content $cf -Raw
                $txt = [regex]::Replace($txt, 'l4d_multislots_max_survivors\s+"?\d+"?', "l4d_multislots_max_survivors `"$maxChoice`"")
                Set-Content -Path $cf -Value $txt -Encoding UTF8 -NoNewline
            }
        }
    }

    if ($botChoice -in @('1', '4', '8')) {
        $spawnFlag = if ($botChoice -eq '8') { '1' } else { '0' }
        foreach ($cf in @((Join-Path $t 'cfg\usb_slots.cfg'), (Join-Path $t 'cfg\sourcemod\l4dmultislots.cfg'))) {
            if (Test-Path $cf) {
                $txt = Get-Content $cf -Raw
                $txt = [regex]::Replace($txt, 'l4d_multislots_min_survivors\s+"?\d+"?', "l4d_multislots_min_survivors `"$botChoice`"")
                $txt = [regex]::Replace($txt, 'l4d_multislots_spawn_survivors_roundstart\s+"?\d+"?', "l4d_multislots_spawn_survivors_roundstart `"$spawnFlag`"")
                Set-Content -Path $cf -Value $txt -Encoding UTF8 -NoNewline
            }
        }
    }
    Write-Host "[OK] Da cap nhat cau hinh tai: $t" -ForegroundColor Green
}

Write-Host ''
Write-Host 'Xong! Neu game dang mo, hay doi map hoac mo lai phong de ap dung.' -ForegroundColor Cyan
