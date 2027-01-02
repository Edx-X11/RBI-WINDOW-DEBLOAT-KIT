# RBI Window Debloat Kit - entry point: elevation, command-line flags, config profiles, GUI or headless run.

function Get-RbiHelp {
    return @"
RBI Window Debloat Kit $script:RbiVersion
Windows 10/11 debloat, privacy and gaming/VR tweaks with full undo, plus installers for the
EDX & RBI tools (github.com/Edx-X11), winget apps and Scoop tools. Themed in E_DX Rose.

  irm https://raw.githubusercontent.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/main/dist/rbi-debloat.ps1 | iex

With flags:
  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/main/dist/rbi-debloat.ps1))) --cli --preset gaming

  --cli                       run without the window (implied by any action flag below)
  --preset NAME               apply a tweak preset: standard, minimal, gaming, vr
  --tweaks ID,ID              apply these tweaks (see --list)
  --undo ID,ID                undo these tweaks
  --undo-all                  undo every tweak this kit applied
  --install-edx-all           install the full EDX/RBI suite
  --install-edx-cli           install the EDX/RBI command-line tools
  --install-edx-desktop       install the EDX/RBI desktop apps
  --install-edx KEY,KEY       install these EDX items, e.g. rbi:cli,edx-quill:app
  --update-edx                update the EDX tools this kit installed to their latest releases
  --install-foss              install the FOSS essentials apps with winget
  --install-apps-preset NAME  gaming-vr, foss-essentials or creator-dev
  --install ID,ID             install these winget IDs
  --scoop NAME,NAME           install these Scoop tools (installs Scoop first)
  --import-config PATH        apply a JSON profile (tweaks, apps, EDX tools, Scoop tools)
  --export-config PATH        save a JSON profile of the tweaks applied on this PC plus anything selected by flags
  --update-policy MODE        Windows Update: default or security
  --no-driver-updates         stop Windows Update installing drivers
  --feature ID[,ID]           turn on Windows features: wsl, hyperv, sandbox, netfx3, directplay
  --repair ID[,ID]            run repairs: sfc, dism, network, dns, wureset, store, temp, restorepoint, explorer
  --no-restore-point          skip the System Restore point
  --no-explorer-restart       don't restart Explorer after Explorer tweaks
  --dry-run                   log what would change, change nothing
  --theme rose|dawn           window theme
  --list                      list every tweak, app and EDX item
  --reapply                   apply again any tweaks Windows has reset since the kit applied them
  --status                    show which tweaks are applied by the kit, already in effect, or off
  --selftest                  build the window without showing it, then exit
  --screenshot DIR            save PNG screenshots of the window in both themes to DIR
  --version, --help

Logs: %LOCALAPPDATA%\RBI-Debloat-Kit\logs   Backups: %LOCALAPPDATA%\RBI-Debloat-Kit\backups
"@
}

function ConvertFrom-RbiArguments {
    param([string[]]$Arguments)
    $o = @{ Flags = @{}; Values = @{} }
    $valued = @('preset', 'tweaks', 'undo', 'install-edx', 'install-apps-preset', 'install', 'scoop', 'import-config', 'export-config',
        'update-policy', 'feature', 'repair', 'theme', 'screenshot')
    $i = 0
    $list = @($Arguments | Where-Object { $null -ne $_ })
    while ($i -lt $list.Count) {
        $a = [string]$list[$i]
        if ($a -notmatch '^(--?|/)([A-Za-z][\w-]*)(=(.*))?$') { throw "Unexpected argument '$a'. Run with --help." }
        $name = $Matches[2].ToLowerInvariant()
        $inline = $Matches[4]
        if ($valued -contains $name) {
            if ($null -ne $inline -and $inline -ne '') { $o.Values[$name] = $inline }
            elseif ($i + 1 -lt $list.Count) { $i++; $o.Values[$name] = [string]$list[$i] }
            else { throw "--$name needs a value." }
        } else { $o.Flags[$name] = $true }
        $i++
    }
    return $o
}

function Split-RbiList { param([string]$Text) return @(($Text -split '[,; ]+') | Where-Object { $_ }) }

# ------------------------------------------------------------------ config profiles

function Export-RbiConfig {
    param([string]$Path, [string[]]$Tweaks = @(), [string[]]$Apps = @(), [string[]]$Edx = @(), [string[]]$Scoop = @(), [string]$Theme = 'rose')
    $cfg = [ordered]@{
        kit = 'RBI-WINDOW-DEBLOAT-KIT'; format = 1; version = $script:RbiVersion
        created = (Get-Date).ToString('s'); computer = $env:COMPUTERNAME
        theme = $Theme
        tweaks = @($Tweaks | Select-Object -Unique); apps = @($Apps | Select-Object -Unique)
        edx = @($Edx | Select-Object -Unique); scoop = @($Scoop | Select-Object -Unique)
    }
    ($cfg | ConvertTo-Json -Depth 4) | Set-Content -Path $Path -Encoding UTF8
    Write-RbiLog "Profile saved: $Path ($($cfg.tweaks.Count) tweaks, $($cfg.apps.Count) apps, $($cfg.edx.Count) EDX items, $($cfg.scoop.Count) Scoop tools)." Ok
}

function Read-RbiConfig {
    param([string]$Path)
    $raw = Get-Content -Path $Path -Raw -ErrorAction Stop | ConvertFrom-Json
    if ($raw.kit -ne 'RBI-WINDOW-DEBLOAT-KIT') { throw 'not an RBI Window Debloat Kit profile (missing "kit")' }
    $known = @{}
    foreach ($t in Get-RbiTweaks) { $known[$t.id] = $true }
    $tweaks = @($raw.tweaks | Where-Object { $_ })
    foreach ($u in @($tweaks | Where-Object { -not $known[$_] })) { Write-RbiLog "Profile tweak '$u' isn't in this version; ignored." Warn }
    return @{
        theme = [string]$raw.theme
        tweaks = @($tweaks | Where-Object { $known[$_] })
        apps = @($raw.apps | Where-Object { $_ })
        edx = @($raw.edx | Where-Object { $_ })
        scoop = @($raw.scoop | Where-Object { $_ })
    }
}

# ------------------------------------------------------------------ elevation

function Get-RbiSelfText {
    if ($script:RbiSelfPath -and (Test-Path $script:RbiSelfPath)) { return (Get-Content $script:RbiSelfPath -Raw) }
    if ($script:RbiSelfText -and $script:RbiSelfText.Contains('RBI-DEBLOAT-KIT-BUNDLE')) { return $script:RbiSelfText }
    Write-Host 'Downloading the kit again for the elevated window...' -ForegroundColor Magenta
    $ProgressPreference = 'SilentlyContinue'
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    return (Invoke-RestMethod -Uri $script:RbiSourceUrl -UseBasicParsing)
}

function Start-RbiElevated {
    param([string[]]$Arguments, [switch]$Admin, [switch]$KeepOpen)
    $file = $script:RbiSelfPath
    if (-not $file -or -not (Test-Path $file) -or $file -notlike '*.ps1') {
        $file = Join-Path ([IO.Path]::GetTempPath()) 'rbi-debloat.ps1'
        [IO.File]::WriteAllText($file, (Get-RbiSelfText), (New-Object System.Text.UTF8Encoding($true)))
    }
    $quoted = @($Arguments | ForEach-Object { if ($_ -match '[\s"]') { '"' + ($_ -replace '"', '\"') + '"' } else { $_ } })
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-STA')
    if ($KeepOpen) { $argList += '-NoExit' }
    $argList += @('-File', "`"$file`"") + $quoted + @('--relaunched')
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    try {
        if ($Admin) { Start-Process -FilePath $ps -ArgumentList $argList -Verb RunAs | Out-Null }
        else { Start-Process -FilePath $ps -ArgumentList $argList | Out-Null }
    } catch {
        Write-Host "The kit needs administrator rights to change Windows settings. ($($_.Exception.Message))" -ForegroundColor Red
    }
}

# ------------------------------------------------------------------ headless runner

function Show-RbiList {
    Write-Host "`nTweaks (id  [presets]  name):" -ForegroundColor Magenta
    foreach ($t in Get-RbiTweaks) { Write-Host ('  {0,-26} {1,-30} {2}' -f $t.id, ('[' + (@($t.presets) -join ',') + ']'), $t.name) }
    Write-Host "`nApps (winget id  name):" -ForegroundColor Magenta
    foreach ($a in Get-RbiApps) { Write-Host ('  {0,-44} {1}{2}' -f $a.id, $a.name, $(if ($a.foss) { '  (FOSS)' } else { '' })) }
    Write-Host "`nScoop tools:" -ForegroundColor Magenta
    Write-Host ('  ' + (@((Get-RbiData 'apps').scoop | ForEach-Object { $_.name }) -join ', '))
    Write-Host "`nEDX / RBI items (key  name):" -ForegroundColor Magenta
    foreach ($i in Get-RbiEdxItems) { Write-Host ('  {0,-26} {1}' -f $i.Key, $i.Label) }
    Write-Host ''
}

function Invoke-RbiCli {
    param($Opt)
    $v = $Opt.Values; $f = $Opt.Flags
    $failed = 0
    $noRp = [bool]$f['no-restore-point']
    $tweaks = @(); $undo = @(); $apps = @(); $edx = @(); $scoop = @()

    if ($v['import-config']) {
        $c = Read-RbiConfig $v['import-config']
        Write-RbiLog "Profile $($v['import-config']): $($c.tweaks.Count) tweaks, $($c.apps.Count) apps, $($c.edx.Count) EDX items, $($c.scoop.Count) Scoop tools." Step
        $tweaks += $c.tweaks; $apps += $c.apps; $edx += $c.edx; $scoop += $c.scoop
    }
    if ($v['preset']) {
        $p = $v['preset'].ToLowerInvariant()
        if ($p -eq 'undo') { $f['undo-all'] = $true }
        elseif (@('standard', 'minimal', 'gaming', 'vr') -contains $p) { $tweaks += Get-RbiPresetTweakIds $p }
        else { throw "Unknown preset '$p' (standard, minimal, gaming, vr)." }
    }
    if ($v['tweaks']) { $tweaks += Split-RbiList $v['tweaks'] }
    if ($v['undo']) { $undo += Split-RbiList $v['undo'] }
    if ($f['install-edx-all']) { $edx += Get-RbiEdxPresetKeys 'full' }
    if ($f['install-edx-cli']) { $edx += Get-RbiEdxPresetKeys 'cli' }
    if ($f['install-edx-desktop']) { $edx += Get-RbiEdxPresetKeys 'desktop' }
    if ($v['install-edx']) { $edx += Split-RbiList $v['install-edx'] }
    if ($f['install-foss']) { $apps += Get-RbiAppPresetIds 'foss-essentials' }
    if ($v['install-apps-preset']) { $apps += Get-RbiAppPresetIds $v['install-apps-preset'] }
    if ($v['install']) { $apps += Split-RbiList $v['install'] }
    if ($v['scoop']) { $scoop += Split-RbiList $v['scoop'] }

    if ($f['undo-all']) { $r = Undo-RbiAllTweaks -NoRestorePoint:$noRp; $failed += $r.failed }
    if ($undo.Count) { $r = Invoke-RbiTweaks -Ids $undo -Undo -NoRestorePoint; $failed += $r.failed }
    if ($f['reapply']) {
        $drift = Get-RbiDriftedTweakIds
        if ($drift.Count) { Write-RbiLog "Windows reset $($drift.Count) tweak(s): $($drift -join ', ')" Warn; $tweaks += $drift }
        else { Write-RbiLog 'No applied tweaks have been reset.' Ok }
    }
    if ($tweaks.Count) { $r = Invoke-RbiTweaks -Ids $tweaks -NoRestorePoint:$noRp; $failed += $r.failed }
    if ($v['update-policy'] -or $f['no-driver-updates']) {
        $mode = if ($v['update-policy']) { $v['update-policy'].ToLowerInvariant() } else { 'default' }
        if ($mode -notin @('default', 'security')) { throw "--update-policy is default or security." }
        Set-RbiUpdatePolicy -Mode $mode -NoDrivers ([bool]$f['no-driver-updates'])
    }
    foreach ($x in Split-RbiList $v['feature']) { Set-RbiFeature $x }
    foreach ($x in Split-RbiList $v['repair']) { Invoke-RbiRepair $x }
    if ($apps.Count) { $r = Install-RbiWingetApps -Ids $apps; $failed += $r.failed.Count }
    if ($scoop.Count) { Install-RbiScoopApps -Names $scoop }
    if ($edx.Count) { $r = Install-RbiEdxSelection -Keys $edx; $failed += $r.failed.Count }
    if ($f['update-edx']) { [void](Update-RbiEdxTools) }
    if ($v['export-config']) {
        Export-RbiConfig -Path $v['export-config'] -Tweaks (@(Get-RbiAppliedTweakIds) + $tweaks) -Apps $apps -Edx $edx -Scoop $scoop -Theme $(if ($v['theme']) { $v['theme'] } else { 'rose' })
    }
    Write-RbiLog "Finished. Log: $($global:RbiCtx.LogFile)" $(if ($failed) { 'Warn' } else { 'Ok' })
    return $(if ($failed) { 1 } else { 0 })
}

function Start-RbiDebloatKit {
    param([string[]]$Arguments = @())
    try { $opt = ConvertFrom-RbiArguments $Arguments } catch { Write-Host $_.Exception.Message -ForegroundColor Red; return 2 }
    $f = $opt.Flags; $v = $opt.Values
    if ($f['help'] -or $f['h'] -or $f['?']) { Write-Host (Get-RbiHelp); return 0 }
    if ($f['version']) { Write-Host "RBI Window Debloat Kit $script:RbiVersion"; return 0 }

    $actions = @('preset', 'tweaks', 'undo', 'install-edx', 'install-apps-preset', 'install', 'scoop', 'import-config', 'export-config', 'update-policy', 'feature', 'repair', 'screenshot')
    $actionFlags = @('undo-all', 'install-edx-all', 'install-edx-cli', 'install-edx-desktop', 'install-foss', 'update-edx', 'reapply', 'no-driver-updates', 'list', 'status', 'selftest')
    $cli = [bool]$f['cli'] -or @($actions | Where-Object { $v.ContainsKey($_) }).Count -gt 0 -or @($actionFlags | Where-Object { $f[$_] }).Count -gt 0
    $gui = -not $cli -or $f['selftest'] -or $v.ContainsKey('screenshot')

    if ($f['list']) {
        [void](Initialize-RbiContext -Cli -SourceUrl $script:RbiSourceUrl)
        Show-RbiList; return 0
    }
    if ($f['status']) {
        [void](Initialize-RbiContext -Cli -SourceUrl $script:RbiSourceUrl)
        Show-RbiStatus; return 0
    }

    # Windows PowerShell 5.1 (Desktop), as administrator, in an STA thread for WPF.
    $needAdmin = -not (Test-RbiAdmin)
    $needDesktop = $PSVersionTable.PSEdition -eq 'Core'
    $needSta = $gui -and ([Threading.Thread]::CurrentThread.ApartmentState -ne 'STA')
    if (($needAdmin -or $needDesktop -or $needSta) -and -not $f['relaunched'] -and -not $f['dry-run']) {
        $why = @(); if ($needAdmin) { $why += 'administrator rights' }; if ($needDesktop) { $why += 'Windows PowerShell 5.1' }; if ($needSta) { $why += 'an STA thread' }
        Write-Host "RBI Window Debloat Kit needs $($why -join ', '); opening a new window..." -ForegroundColor Magenta
        $pass = @($Arguments | Where-Object { $_ -ne '--relaunched' })
        Start-RbiElevated -Arguments $pass -Admin:$needAdmin -KeepOpen:$cli
        return 0
    }
    if ($needAdmin -and -not $f['dry-run']) { Write-Host 'Not running as administrator: most changes will fail. Right-click PowerShell > Run as administrator.' -ForegroundColor Yellow }

    $ctx = Initialize-RbiContext -DryRun:([bool]$f['dry-run']) -Cli:$cli -SourceUrl $script:RbiSourceUrl
    if ($f['no-explorer-restart']) { $ctx.AutoRestartExplorer = $false }
    if ($v['theme']) { Set-RbiSetting 'theme' $v['theme'].ToLowerInvariant() }
    Write-RbiLog "RBI Window Debloat Kit $script:RbiVersion on $((Get-RbiWindowsInfo).Name) build $((Get-RbiWindowsInfo).Build)$(if ($ctx.DryRun) { ' (dry run)' })" Step

    if ($v['screenshot']) {
        try { Save-RbiScreenshots -Directory $v['screenshot']; return 0 } catch { Write-RbiLog "Screenshot failed: $($_.Exception.Message)" Error; return 1 }
    }
    if ($f['selftest']) {
        try { Test-RbiUi; return 0 } catch { Write-RbiLog "UI self-test failed: $($_.Exception.Message)" Error; return 1 }
    }
    if ($cli) {
        try { return (Invoke-RbiCli $opt) } catch { Write-RbiLog $_.Exception.Message Error; return 1 }
    }
    try { Show-RbiMainWindow } catch {
        Write-RbiLog "The window couldn't open: $($_.Exception.Message)" Error
        Write-Host 'Try the command-line mode: --cli --help' -ForegroundColor Yellow
        return 1
    }
    return 0
}
