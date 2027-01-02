# RBI Window Debloat Kit - tweak engine.
# Before a tweak first changes anything, the original values (registry values, service start types, scheduled task
# states, power settings) go into backups\state.json, and the registry keys are exported as .reg files into
# backups\<timestamp>\. Undo puts those originals back and forgets the entry. Re-applying a tweak keeps the first
# backup, so undo always returns to how the PC was before the kit touched it.

# Services the kit will never stop or disable, whatever a tweak or an imported config asks for.
function Get-RbiProtectedServices {
    return @(
        'wuauserv', 'BITS', 'UsoSvc', 'WaaSMedicSvc', 'CryptSvc', 'TrustedInstaller', 'msiserver',
        'Audiosrv', 'AudioEndpointBuilder', 'MMCSS',
        'Dhcp', 'Dnscache', 'NlaSvc', 'nsi', 'netprofm', 'WlanSvc', 'LanmanWorkstation', 'mpssvc', 'BFE',
        'WinDefend', 'SecurityHealthService', 'wscsvc', 'EventLog', 'RpcSs', 'DcomLaunch', 'PlugPlay', 'Power',
        'bthserv', 'BthAvctpSvc', 'hidserv', 'XboxGipSvc', 'SteamVR', 'OVRService', 'Schedule', 'ProfSvc', 'Themes'
    )
}

function Get-RbiTweaks { return @((Get-RbiData 'tweaks').tweaks) }

function Get-RbiTweak {
    param([string]$Id)
    return (Get-RbiTweaks | Where-Object { $_.id -eq $Id } | Select-Object -First 1)
}

function Get-RbiPresetTweakIds {
    param([ValidateSet('standard', 'minimal', 'gaming', 'vr')][string]$Preset)
    $win = Get-RbiWindowsInfo
    return @(Get-RbiTweaks | Where-Object {
            (@($_.presets) -contains $Preset) -and -not ((Get-RbiProp $_ 'os') -eq '11' -and -not $win.IsWindows11)
        } | ForEach-Object { $_.id })
}

# ------------------------------------------------------------------ state

function Get-RbiState {
    $f = $global:RbiCtx.StateFile
    if (Test-Path $f) {
        try {
            $h = ConvertTo-RbiHashtable (Get-Content $f -Raw | ConvertFrom-Json)
            if (-not $h.ContainsKey('tweaks') -or $null -eq $h.tweaks) { $h.tweaks = @{} }
            return $h
        } catch { Write-RbiLog "backups\state.json couldn't be read ($($_.Exception.Message)); starting a new one." Warn }
    }
    return @{ version = 1; tweaks = @{} }
}

function Save-RbiState {
    param([hashtable]$State)
    if (Test-RbiDryRun) { return }
    $json = $State | ConvertTo-Json -Depth 12
    $tmp = $global:RbiCtx.StateFile + '.tmp'
    Set-Content -Path $tmp -Value $json -Encoding UTF8
    Move-Item -Path $tmp -Destination $global:RbiCtx.StateFile -Force
}

function Get-RbiAppliedTweakIds {
    $s = Get-RbiState
    return @($s.tweaks.Keys)
}

# ------------------------------------------------------------------ services and scheduled tasks

function Get-RbiServiceStart {
    param([string]$Name)
    $key = "HKLM:\SYSTEM\CurrentControlSet\Services\$Name"
    $start = Get-RbiRegistryValue $key 'Start'
    if (-not $start.Exists) { return $null }
    $delayed = Get-RbiRegistryValue $key 'DelayedAutostart'
    $mode = switch ([int]$start.Value) { 0 { 'Boot' } 1 { 'System' } 2 { 'Automatic' } 3 { 'Manual' } 4 { 'Disabled' } default { 'Manual' } }
    if ($mode -eq 'Automatic' -and $delayed.Exists -and [int]$delayed.Value -eq 1) { $mode = 'AutomaticDelayed' }
    return $mode
}

function Set-RbiServiceStart {
    param([string]$Name, [string]$Startup, [switch]$Restore)
    if (-not $Restore -and (Get-RbiProtectedServices) -contains $Name -and $Startup -in @('Disabled', 'Manual')) {
        Write-RbiLog "$Name is on the protected list (Windows Update, audio, network, Bluetooth or VR); left alone." Warn
        return
    }
    $sc = switch ($Startup) { 'Automatic' { 'auto' } 'AutomaticDelayed' { 'delayed-auto' } 'Manual' { 'demand' } 'Disabled' { 'disabled' } 'Boot' { 'boot' } 'System' { 'system' } }
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] service $Name -> $Startup" Dim; return }
    $out = & sc.exe config $Name start= $sc 2>&1
    if ($LASTEXITCODE -ne 0) { Write-RbiLog "Couldn't change $Name : $out" Warn; return }
    if ($Startup -eq 'Disabled') { Stop-Service -Name $Name -Force -ErrorAction SilentlyContinue }
    Write-RbiLog "Service $Name -> $Startup" Dim
}

function Split-RbiTaskPath {
    param([string]$Task)
    $i = $Task.LastIndexOf('\')
    return @{ Path = $Task.Substring(0, $i + 1); Name = $Task.Substring($i + 1) }
}

function Get-RbiTaskState {
    param([string]$Task)
    $t = Split-RbiTaskPath $Task
    $st = Get-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction SilentlyContinue
    if (-not $st) { return $null }
    return [string]$st.State
}

function Set-RbiTaskEnabled {
    param([string]$Task, [bool]$Enabled)
    $t = Split-RbiTaskPath $Task
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] task $Task -> $(if ($Enabled) { 'enabled' } else { 'disabled' })" Dim; return }
    try {
        if ($Enabled) { Enable-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction Stop | Out-Null }
        else { Disable-ScheduledTask -TaskPath $t.Path -TaskName $t.Name -ErrorAction Stop | Out-Null }
    } catch { Write-RbiLog "Task $Task : $($_.Exception.Message)" Warn }
}

# ------------------------------------------------------------------ Appx

function Remove-RbiAppx {
    param([string]$Name)
    $found = $false
    $pk = @(Get-AppxPackage -AllUsers -Name $Name -ErrorAction SilentlyContinue)
    # Listing provisioned packages takes seconds, so read the list once per run.
    if ($null -eq $global:RbiCtx.ProvisionedCache) {
        $global:RbiCtx.ProvisionedCache = @(Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue)
    }
    $prov = @($global:RbiCtx.ProvisionedCache | Where-Object { $_.DisplayName -eq $Name })
    if ($pk.Count -eq 0 -and $prov.Count -eq 0) { Write-RbiLog "$Name isn't installed." Dim; return $false }
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] remove $Name ($($pk.Count) installed, $($prov.Count) provisioned)" Dim; return $true }
    foreach ($p in $pk) {
        try { Remove-AppxPackage -Package $p.PackageFullName -AllUsers -ErrorAction Stop; $found = $true }
        catch {
            try { Remove-AppxPackage -Package $p.PackageFullName -ErrorAction Stop; $found = $true }
            catch { Write-RbiLog "Couldn't remove $($p.PackageFullName): $($_.Exception.Message)" Warn }
        }
    }
    foreach ($p in $prov) {
        try { Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName -AllUsers -ErrorAction Stop | Out-Null; $found = $true }
        catch {
            try { Remove-AppxProvisionedPackage -Online -PackageName $p.PackageName -ErrorAction Stop | Out-Null; $found = $true }
            catch { Write-RbiLog "Couldn't deprovision $Name : $($_.Exception.Message)" Warn }
        }
    }
    if ($found) { Write-RbiLog "Removed $Name" Dim }
    return $found
}

function Restore-RbiAppx {
    param([string]$Name, [string]$StoreId)
    if ($StoreId) {
        Write-RbiLog "Reinstalling $Name from the Microsoft Store ($StoreId)..." Dim
        if (Test-RbiWinget) {
            $code = Invoke-RbiNative 'winget' @('install', '--id', $StoreId, '-s', 'msstore', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
            if ($code -eq 0) { return }
        }
    }
    Write-RbiLog "Reinstall $Name from the Microsoft Store if you want it back." Warn
}

# ------------------------------------------------------------------ handlers (tweaks that need more than registry values)

function Get-RbiPowerSettingValue {
    param([string]$Sub, [string]$Setting)
    $out = & powercfg.exe /query SCHEME_CURRENT $Sub $Setting 2>$null
    $ac = $null; $dc = $null
    foreach ($l in $out) {
        if ($l -match 'Current AC Power Setting Index:\s*0x([0-9a-fA-F]+)') { $ac = [Convert]::ToInt32($Matches[1], 16) }
        if ($l -match 'Current DC Power Setting Index:\s*0x([0-9a-fA-F]+)') { $dc = [Convert]::ToInt32($Matches[1], 16) }
    }
    return @{ ac = $ac; dc = $dc }
}

function Get-RbiActivePowerScheme {
    $o = (& powercfg.exe /getactivescheme) -join ' '
    if ($o -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { return $Matches[1] }
    return $null
}

function Get-RbiNagleInterfaces {
    $base = 'HKLM:\SYSTEM\CurrentControlSet\Services\Tcpip\Parameters\Interfaces'
    $k = Open-RbiRegistryKey $base
    if ($null -eq $k) { return @() }
    $list = @()
    try {
        foreach ($g in $k.GetSubKeyNames()) {
            $sub = $k.OpenSubKey($g)
            if ($null -eq $sub) { continue }
            $ip = [string]$sub.GetValue('DhcpIPAddress', '')
            $static = @($sub.GetValue('IPAddress', @()))
            $sub.Close()
            if (($ip -and $ip -ne '0.0.0.0') -or ($static.Count -gt 0 -and $static[0] -and $static[0] -ne '0.0.0.0')) { $list += "$base\$g" }
        }
    } finally { $k.Close() }
    return $list
}

function Get-RbiHandlerRegistry {
    # Registry values a handler changes, so the generic backup/restore can cover them.
    param([string]$Handler)
    switch ($Handler) {
        'Nagle' {
            $items = @()
            foreach ($p in Get-RbiNagleInterfaces) {
                $items += @{ path = $p; name = 'TcpAckFrequency'; type = 'DWord'; value = 1 }
                $items += @{ path = $p; name = 'TCPNoDelay'; type = 'DWord'; value = 1 }
                $items += @{ path = $p; name = 'TcpDelAckTicks'; type = 'DWord'; value = 0 }
            }
            return $items
        }
        'OneDrive' {
            return @(
                @{ path = 'HKCU:\Software\Classes\CLSID\{018D5C66-4533-4307-9B53-224DE2ED1FE6}'; name = 'System.IsPinnedToNameSpaceTree'; type = 'DWord'; value = 0 },
                @{ path = 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\OneDrive'; name = 'DisableFileSyncNGSC'; type = 'DWord'; value = 1 }
            )
        }
    }
    return @()
}

function Invoke-RbiHandler {
    param([string]$Handler, [ValidateSet('Backup', 'Apply', 'Undo')][string]$Action, $Data)
    switch ($Handler) {
        'UltimatePower' {
            $ultimate = 'e9a42b02-d5df-448d-aa00-03f14749eb61'
            if ($Action -eq 'Backup') { return @{ scheme = (Get-RbiActivePowerScheme) } }
            if ($Action -eq 'Apply') {
                if (Test-RbiDryRun) { Write-RbiLog '[dry run] unlock and switch to Ultimate Performance' Dim; return }
                $list = (& powercfg.exe /list) -join "`n"
                $guid = $null
                foreach ($l in ($list -split "`n")) { if ($l -match '([0-9a-fA-F-]{36}).*\((Ultimate Performance|Ultimative Leistung|Hoechstleistung)\)') { $guid = $Matches[1]; break } }
                if (-not $guid) {
                    $o = (& powercfg.exe -duplicatescheme $ultimate) -join ' '
                    if ($o -match '([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})') { $guid = $Matches[1] }
                }
                if ($guid) { & powercfg.exe /setactive $guid | Out-Null; Write-RbiLog "Power plan: Ultimate Performance ($guid)" Dim }
                else { Write-RbiLog "This edition of Windows didn't unlock Ultimate Performance; using High performance instead." Warn; & powercfg.exe /setactive SCHEME_MIN | Out-Null }
                return
            }
            if ($Action -eq 'Undo') {
                $s = Get-RbiProp $Data 'scheme'
                if (-not $s) { $s = '381b4222-f694-41f0-9685-ff5bb260df2e' }   # Balanced
                if (Test-RbiDryRun) { Write-RbiLog "[dry run] power plan back to $s" Dim; return }
                & powercfg.exe /setactive $s | Out-Null
                Write-RbiLog "Power plan restored ($s)" Dim
                return
            }
        }
        'Hibernation' {
            if ($Action -eq 'Backup') {
                $v = Get-RbiRegistryValue 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' 'HibernateEnabled'
                return @{ enabled = [bool]($v.Exists -and [int]$v.Value -eq 1) }
            }
            if ($Action -eq 'Apply') { [void](Invoke-RbiNative 'powercfg.exe' @('-h', 'off')); return }
            if ($Action -eq 'Undo') { if (Get-RbiProp $Data 'enabled' $true) { [void](Invoke-RbiNative 'powercfg.exe' @('-h', 'on')) }; return }
        }
        'UsbSuspend' {
            $sub = '2a737441-1930-4402-8d77-b2bebba308a3'; $set = '48e6b7a6-50f5-4782-a5d4-53bb8f07e226'
            if ($Action -eq 'Backup') { $v = Get-RbiPowerSettingValue $sub $set; return @{ ac = $v.ac; dc = $v.dc; scheme = (Get-RbiActivePowerScheme) } }
            $ac = 0; $dc = 0
            if ($Action -eq 'Undo') { $ac = Get-RbiProp $Data 'ac' 1; $dc = Get-RbiProp $Data 'dc' 1; if ($null -eq $ac) { $ac = 1 }; if ($null -eq $dc) { $dc = 1 } }
            [void](Invoke-RbiNative 'powercfg.exe' @('/setacvalueindex', 'SCHEME_CURRENT', $sub, $set, "$ac"))
            [void](Invoke-RbiNative 'powercfg.exe' @('/setdcvalueindex', 'SCHEME_CURRENT', $sub, $set, "$dc"))
            [void](Invoke-RbiNative 'powercfg.exe' @('/setactive', 'SCHEME_CURRENT'))
            return
        }
        'OneDrive' {
            if ($Action -eq 'Backup') { return @{ installed = [bool](Get-Process OneDrive -ErrorAction SilentlyContinue) -or (Test-Path "$env:LOCALAPPDATA\Microsoft\OneDrive\OneDrive.exe") } }
            if ($Action -eq 'Apply') {
                if (Test-RbiDryRun) { Write-RbiLog '[dry run] uninstall OneDrive' Dim; return }
                Get-Process OneDrive -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
                $setup = @("$env:SystemRoot\System32\OneDriveSetup.exe", "$env:SystemRoot\SysWOW64\OneDriveSetup.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
                if ($setup) { [void](Invoke-RbiProcess $setup @('/uninstall')) }
                elseif (Test-RbiWinget) { [void](Invoke-RbiNative 'winget' @('uninstall', '--id', 'Microsoft.OneDrive', '-e', '--silent', '--accept-source-agreements', '--disable-interactivity')) }
                Write-RbiLog 'OneDrive uninstalled. Your OneDrive folder and its files were left in place.' Dim
                return
            }
            if ($Action -eq 'Undo') {
                if ((Get-RbiProp $Data 'installed' $true) -and (Test-RbiWinget)) {
                    [void](Invoke-RbiNative 'winget' @('install', '--id', 'Microsoft.OneDrive', '-e', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity'))
                }
                return
            }
        }
    }
    return $null
}

# ------------------------------------------------------------------ apply / undo

function Invoke-RbiTweak {
    param([Parameter(Mandatory)][string]$Id, [switch]$Undo, [hashtable]$State)
    $t = Get-RbiTweak $Id
    if (-not $t) { Write-RbiLog "Unknown tweak '$Id' (run --list to see them)." Warn; return 'failed' }
    $os = Get-RbiProp $t 'os'
    if ($os -eq '11' -and -not (Get-RbiWindowsInfo).IsWindows11) { Write-RbiLog "$($t.name): Windows 11 only, skipped." Dim; return 'skipped' }
    $handler = Get-RbiProp $t 'handler'
    $reg = @(Get-RbiProp $t 'registry' @()) + @(Get-RbiHandlerRegistry $handler)
    $reg = @($reg | Where-Object { $_ })
    $services = @(Get-RbiProp $t 'services' @())
    $tasks = @(Get-RbiProp $t 'tasks' @())
    $appx = @(Get-RbiProp $t 'appx' @())

    if ($Undo) {
        $b = $State.tweaks[$Id]
        if (-not $b) { Write-RbiLog "$($t.name): not applied by this kit, nothing to undo." Dim; return 'skipped' }
        Write-RbiLog "Undo: $($t.name)" Step
        foreach ($r in @($b.registry)) {
            if (-not $r) { continue }
            if ($r.createdKey) {
                # Delete the key the kit created, unless another applied tweak still keeps values under it.
                # In that case the other tweak takes over deleting it when it is undone.
                $heir = $null
                foreach ($other in @($State.tweaks.Keys)) {
                    if ($other -eq $Id -or $heir) { continue }
                    foreach ($o in @($State.tweaks[$other].registry)) {
                        if (-not $heir -and $o -and ($o.path + '\') -like ($r.createdKey + '\*')) { $heir = $o }
                    }
                }
                if (-not $heir) { Remove-RbiRegistryKey $r.createdKey; continue }
                if (-not $heir.createdKey -or $heir.createdKey.Length -gt $r.createdKey.Length) { $heir.createdKey = $r.createdKey }
            }
            if ($r.exists) { Set-RbiRegistryValue $r.path $r.name $r.value $r.type } else { Remove-RbiRegistryValue $r.path $r.name }
        }
        foreach ($s in @($b.services)) { if ($s -and $s.start) { Set-RbiServiceStart $s.name $s.start -Restore } }
        foreach ($k in @($b.tasks)) { if ($k -and $k.state -and $k.state -ne 'Disabled') { Set-RbiTaskEnabled $k.task $true } }
        foreach ($a in @($b.appx)) { if ($a -and $a.removed) { Restore-RbiAppx $a.name $a.storeId } }
        if ($handler) { [void](Invoke-RbiHandler $handler 'Undo' $b.handler) }
        if (-not (Test-RbiDryRun)) { $State.tweaks.Remove($Id) }
        return 'undone'
    }

    Write-RbiLog $t.name Step
    $isNew = -not $State.tweaks.ContainsKey($Id)
    $backup = @{ applied = (Get-Date).ToString('s'); name = $t.name; registry = @(); services = @(); tasks = @(); appx = @() }
    if (-not $isNew) { $backup = $State.tweaks[$Id] }

    foreach ($r in $reg) {
        if ($isNew) {
            $createdKey = Get-RbiFirstMissingKey $r.path
            $cur = Get-RbiRegistryValue $r.path $r.name
            if (-not $createdKey) { Export-RbiRegistryKey $r.path }
            $backup.registry += @{ path = $r.path; name = $r.name; exists = [bool]$cur.Exists; value = $cur.Value; type = $(if ($cur.Type) { $cur.Type } else { $r.type }); createdKey = $createdKey }
        }
        Set-RbiRegistryValue $r.path $r.name $r.value $r.type
    }
    foreach ($s in $services) {
        $cur = Get-RbiServiceStart $s.name
        if ($null -eq $cur) { Write-RbiLog "Service $($s.name) isn't on this PC." Dim; continue }
        if ($isNew) { $backup.services += @{ name = $s.name; start = $cur } }
        if ($cur -ne $s.startup) { Set-RbiServiceStart $s.name $s.startup }
    }
    foreach ($k in $tasks) {
        $cur = Get-RbiTaskState $k
        if ($null -eq $cur) { continue }
        if ($isNew) { $backup.tasks += @{ task = $k; state = $cur } }
        if ($cur -ne 'Disabled') { Set-RbiTaskEnabled $k $false }
    }
    foreach ($a in $appx) {
        $removed = Remove-RbiAppx $a.name
        if ($removed) { $backup.appx += @{ name = $a.name; storeId = $a.storeId; removed = $true } }
    }
    if ($handler) {
        if ($isNew) { $backup.handler = Invoke-RbiHandler $handler 'Backup' $null }
        [void](Invoke-RbiHandler $handler 'Apply' $null)
    }
    if (-not (Test-RbiDryRun)) { $State.tweaks[$Id] = $backup }
    return 'applied'
}

function Invoke-RbiTweaks {
    param([string[]]$Ids, [switch]$Undo, [switch]$NoRestorePoint)
    $Ids = @($Ids | Where-Object { $_ } | Select-Object -Unique)
    if ($Ids.Count -eq 0) { Write-RbiLog 'No tweaks selected.' Warn; return @{ applied = 0; failed = 0; skipped = 0 } }
    $verb = if ($Undo) { 'Undoing' } else { 'Applying' }
    Write-RbiLog "$verb $($Ids.Count) tweak(s)" Step
    if (-not $NoRestorePoint) { [void](New-RbiRestorePoint -Description ('RBI Window Debloat Kit: ' + $verb.ToLower() + ' tweaks')) }
    $state = Get-RbiState
    $global:RbiCtx.ProvisionedCache = $null   # fresh package list for each batch
    $res = @{ applied = 0; failed = 0; skipped = 0 }
    $explorer = $false; $reboot = $false
    $i = 0
    foreach ($id in $Ids) {
        if (Test-RbiCancel) { break }
        $i++
        Set-RbiProgress (100.0 * ($i - 1) / $Ids.Count) "$verb $i of $($Ids.Count)"
        try {
            $r = Invoke-RbiTweak -Id $id -Undo:$Undo -State $state
            if ($r -eq 'applied' -or $r -eq 'undone') {
                $res.applied++
                $t = Get-RbiTweak $id
                if (Get-RbiProp $t 'restartExplorer') { $explorer = $true }
                if (Get-RbiProp $t 'reboot') { $reboot = $true }
            } elseif ($r -eq 'skipped') { $res.skipped++ } else { $res.failed++ }
        } catch {
            $res.failed++
            Write-RbiLog "$id failed: $($_.Exception.Message)" Error
        }
        Save-RbiState $state
    }
    Set-RbiProgress 100 'Done'
    if ($explorer -and $global:RbiCtx.AutoRestartExplorer) { Restart-RbiExplorer }
    $msg = "$(if ($Undo) { 'Undone' } else { 'Applied' }): $($res.applied), skipped: $($res.skipped), failed: $($res.failed)."
    Write-RbiLog $msg $(if ($res.failed) { 'Warn' } else { 'Ok' })
    if ($reboot) { Write-RbiLog 'Restart Windows to finish (HAGS and some policies only change at boot).' Warn }
    return $res
}

function Undo-RbiAllTweaks {
    param([switch]$NoRestorePoint)
    $ids = Get-RbiAppliedTweakIds
    if ($ids.Count -eq 0) { Write-RbiLog 'Nothing to undo: no tweaks from this kit are applied.' Ok; return @{ applied = 0; failed = 0; skipped = 0 } }
    return (Invoke-RbiTweaks -Ids $ids -Undo -NoRestorePoint:$NoRestorePoint)
}

# ------------------------------------------------------------------ status

function Get-RbiTweakStatus {
    # 'applied' = this kit applied it (undo available); 'active' = the PC already has these values (set by hand,
    # by policy or by another tool); 'partial' = some of them; 'off' = none; 'unknown' = nothing simple to check
    # (handlers, Appx, OneDrive). Reads only the registry and service start types.
    param([Parameter(Mandatory)]$Tweak, [string[]]$Applied = @())
    $isApplied = $Applied -contains $Tweak.id
    $checks = 0; $hits = 0
    foreach ($r in @(Get-RbiProp $Tweak 'registry' @())) {
        if (-not $r) { continue }
        $checks++
        $cur = Get-RbiRegistryValue $r.path $r.name
        if ($cur.Exists) {
            $a = $cur.Value; $b = $r.value
            if ($r.type -eq 'DWord') { $a = [uint32]([int64]$a -band 0xFFFFFFFFL); $b = [uint32]([int64]$b -band 0xFFFFFFFFL) }
            if ([string]$a -eq [string]$b) { $hits++ }
        }
    }
    foreach ($s in @(Get-RbiProp $Tweak 'services' @())) {
        if (-not $s) { continue }
        $cur = Get-RbiServiceStart $s.name
        if ($null -eq $cur) { continue }
        $checks++
        if ($cur -eq $s.startup -or ($s.startup -eq 'Automatic' -and $cur -eq 'AutomaticDelayed')) { $hits++ }
    }
    if ($isApplied) {
        # applied by the kit, but something (usually a Windows feature update) put values back
        if ($checks -gt 0 -and $hits -lt $checks) { return 'drifted' }
        return 'applied'
    }
    if ($checks -eq 0) { return 'unknown' }
    if ($hits -eq $checks) { return 'active' }
    if ($hits -gt 0) { return 'partial' }
    return 'off'
}

function Get-RbiTweakStatusMap {
    $applied = Get-RbiAppliedTweakIds
    $map = @{}
    foreach ($t in Get-RbiTweaks) { $map[$t.id] = Get-RbiTweakStatus -Tweak $t -Applied $applied }
    return $map
}

function Show-RbiStatus {
    $map = Get-RbiTweakStatusMap
    $data = Get-RbiData 'tweaks'
    foreach ($c in $data.categories) {
        Write-Host "`n$($c.name)" -ForegroundColor Magenta
        foreach ($t in @($data.tweaks | Where-Object { $_.category -eq $c.id })) {
            $s = $map[$t.id]
            $color = switch ($s) { 'applied' { 'Green' } 'drifted' { 'Red' } 'active' { 'Cyan' } 'partial' { 'Yellow' } 'off' { 'DarkGray' } default { 'DarkGray' } }
            Write-Host ('  {0,-9} {1,-26} {2}' -f $s, $t.id, $t.name) -ForegroundColor $color
        }
    }
    $d = @($map.Keys | Where-Object { $map[$_] -eq 'drifted' })
    if ($d.Count) { Write-Host "`n$($d.Count) applied tweak(s) were reset by Windows: $($d -join ', '). Run with --reapply to set them again." -ForegroundColor Yellow }
    $n = @($map.Values | Where-Object { $_ -eq 'applied' -or $_ -eq 'drifted' }).Count
    $a = @($map.Values | Where-Object { $_ -eq 'active' }).Count
    Write-Host "`n$n applied by this kit (undo available), $a already in effect, $($map.Count - $n - $a) not set or not checkable.`n"
}

function Get-RbiDriftedTweakIds {
    $map = Get-RbiTweakStatusMap
    return @($map.Keys | Where-Object { $map[$_] -eq 'drifted' })
}
