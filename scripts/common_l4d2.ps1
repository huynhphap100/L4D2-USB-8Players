function Get-SteamExePath {
    $regSteam = (Get-ItemProperty -Path 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue).SteamPath
    if (-not $regSteam) {
        $regSteam = (Get-ItemProperty -Path 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam' -ErrorAction SilentlyContinue).InstallPath
    }
    if ($regSteam) {
        $steamExe = Join-Path ($regSteam -replace '/', '\') 'steam.exe'
        if (Test-Path $steamExe) { return $steamExe }
    }
    return ''
}

function Normalize-L4D2Root([string]$Candidate) {
    if (-not $Candidate) { return $null }
    $c = $Candidate.Trim('"').Trim().TrimEnd('\')
    if (-not $c) { return $null }
    if (Test-Path (Join-Path $c 'left4dead2.exe')) {
        return $c
    }
    if ((Split-Path -Leaf $c) -ieq 'left4dead2') {
        $parent = Split-Path -Parent $c
        if ($parent -and (Test-Path (Join-Path $parent 'left4dead2.exe'))) {
            return $parent
        }
    }
    return $null
}

function Find-L4D2Info {
    param([string]$GamePath = '')

    $steamExe = Get-SteamExePath

    if ($GamePath) {
        $root = Normalize-L4D2Root $GamePath
        if ($root) {
            return @{
                GameDir   = $root
                TargetDir = Join-Path $root 'left4dead2'
                SteamExe  = $steamExe
            }
        }
        return $null
    }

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
            return @{
                GameDir   = $cand
                TargetDir = Join-Path $cand 'left4dead2'
                SteamExe  = $steamExe
            }
        }
    }

    # 2. Fallback scan common cyber-cafe locations across all drives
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
                return @{
                    GameDir   = $cand
                    TargetDir = Join-Path $cand 'left4dead2'
                    SteamExe  = $steamExe
                }
            }
        }
    }
    return $null
}

function Resolve-L4D2Info {
    param(
        [string]$GamePath = '',
        [switch]$NoPrompt
    )

    $info = Find-L4D2Info -GamePath $GamePath
    if ($info -or $NoPrompt) { return $info }

    while (-not $info) {
        Write-Host ''
        Write-Host 'Khong tu dong tim thay Left 4 Dead 2 tren may nay.' -ForegroundColor Yellow
        $manual = Read-Host 'Nhap duong dan thu muc Left 4 Dead 2 (vi du D:\SteamLibrary\steamapps\common\Left 4 Dead 2) hoac Enter de thoat'
        if (-not $manual) { return $null }
        $info = Find-L4D2Info -GamePath $manual
        if (-not $info) {
            Write-Host 'Khong thay left4dead2.exe trong thu muc vua nhap. Thu lai!' -ForegroundColor Red
        }
    }
    return $info
}
