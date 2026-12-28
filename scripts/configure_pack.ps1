param(
    [string]$Difficulty = '',
    [string]$MaxPlayers = '',
    [string]$MinSurvivors = '',
    [string]$GamePath = '',
    [switch]$NonInteractive
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'common_l4d2.ps1')

$UsbRoot = Split-Path -Parent $PSScriptRoot
$PackDir = Join-Path $UsbRoot 'pack'
$PresetsDir = Join-Path $UsbRoot 'presets'

if ($NonInteractive) {
    $diffChoice = $Difficulty.Trim()
    $maxChoice = $MaxPlayers.Trim()
    $botChoice = $MinSurvivors.Trim()
} else {
    Write-Host '================================================' -ForegroundColor Cyan
    Write-Host '  CHINH DO KHO, SO NGUOI & SO BOT MAC DINH' -ForegroundColor Cyan
    Write-Host '================================================' -ForegroundColor Cyan
    Write-Host ''
    Write-Host '1. Chon muc do kho quai:' -ForegroundColor Yellow
    Write-Host '   [1] Vua tay (tat AI_HardSI, zombie tu giam theo so nguoi, 1 Tank)'
    Write-Host '   [2] Kho cang (MAC DINH: bat AI_HardSI, 8 quai dac biet, 2 Tank)'
    Write-Host '   [3] Dia nguc (Sieu dong: bat AI_HardSI, 10-12 quai dac biet, 2-3 Tank)'
    $diffChoice = if ($Difficulty) { $Difficulty.Trim() } else { (Read-Host 'Nhap 1, 2 hoac 3 (Enter = giu nguyen)').Trim() }

    Write-Host ''
    Write-Host '2. Chon so nguoi choi toi da:' -ForegroundColor Yellow
    Write-Host '   [8] 8 nguoi'
    Write-Host '   [10] 10 nguoi'
    Write-Host '   [12] 12 nguoi (MAC DINH - khop toi da 12 the HUD)'
    $maxChoice = if ($MaxPlayers) { $MaxPlayers.Trim() } else { (Read-Host 'Nhap 8, 10 hoac 12 (Enter = giu nguyen)').Trim() }

    Write-Host ''
    Write-Host '3. So nhan vat toi thieu (co tha bot khong):' -ForegroundColor Yellow
    Write-Host '   [1] Khong tha bot du co 1-3 nguoi (MAC DINH, chi co nguoi that)'
    Write-Host '   [4] Giu du 4 nhan vat nhu game goc (thieu nguoi se co bot bu du 4)'
    Write-Host '   [8] Luon co san du 8 nhan vat ngay tu dau (thieu nguoi se la bot)'
    $botChoice = if ($MinSurvivors) { $MinSurvivors.Trim() } else { (Read-Host 'Nhap 1, 4 hoac 8 (Enter = giu nguyen)').Trim() }
}

if ($maxChoice -and ($maxChoice -notin @('8', '10', '12'))) {
    Write-Host "[BO QUA] So nguoi khong hop le ('$maxChoice'). Chi ho tro 8, 10 hoac 12 nguoi de khop HUD." -ForegroundColor Yellow
    $maxChoice = ''
}

$presetMap = @{
    '1' = '1_vua_tay'
    '2' = '2_kho_cang'
    '3' = '3_dia_nguc'
}

$targets = @($PackDir)
$info = Find-L4D2Info -GamePath $GamePath
if ($info -and (Test-Path (Join-Path $info.TargetDir '_usb_8players_manifest.txt'))) {
    $targets += $info.TargetDir
} elseif (-not $NonInteractive) {
    Write-Host '[LUU Y] Chua thay ban mod da cai tren may nay -> chi cap nhat thu muc pack/.' -ForegroundColor Yellow
}

foreach ($t in $targets) {
    if ($diffChoice -and $presetMap.ContainsKey($diffChoice)) {
        $src = Join-Path $PresetsDir $presetMap[$diffChoice]
        $coopDest = Join-Path $t 'addons\sourcemod\data\l4dinfectedbots\coop.cfg'
        $diffDest = Join-Path $t 'cfg\usb_difficulty.cfg'
        $aiDest = Join-Path $t 'cfg\sourcemod\AI_HardSI.cfg'
        $hordeCfg = Join-Path $t 'cfg\sourcemod\usb_dynamic_horde.cfg'

        foreach ($d in @((Split-Path -Parent $coopDest), (Split-Path -Parent $diffDest), (Split-Path -Parent $aiDest))) {
            if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
        }

        Copy-Item -Force (Join-Path $src 'coop.cfg') $coopDest
        Copy-Item -Force (Join-Path $src 'usb_difficulty.cfg') $diffDest
        Copy-Item -Force (Join-Path $src 'AI_HardSI.cfg') $aiDest

        if (Test-Path $hordeCfg) {
            $htxt = Get-Content $hordeCfg -Raw
            $htxt = [regex]::Replace($htxt, 'usb_horde_tier\s+"?\d+"?', "usb_horde_tier `"$diffChoice`"")
            Set-Content -Path $hordeCfg -Value $htxt -Encoding UTF8 -NoNewline
        } else {
            $hordeContent = "// L4D2 USB Dynamic Horde Scaler config`r`nusb_horde_scale_enable `"1`"`r`nusb_horde_tier `"$diffChoice`"`r`n"
            Set-Content -Path $hordeCfg -Value $hordeContent -Encoding UTF8 -NoNewline
        }
    }

    if ($maxChoice -in @('8', '10', '12')) {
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

if (-not $NonInteractive) {
    Write-Host ''
    Write-Host 'Xong! Neu game dang mo, hay doi map hoac mo lai phong de ap dung.' -ForegroundColor Cyan
}
