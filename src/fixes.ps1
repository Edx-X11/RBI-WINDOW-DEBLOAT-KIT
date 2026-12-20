# RBI Window Debloat Kit - Windows features, Windows Update policy and repair tools.

function Get-RbiFeatures {
    return @(
        [pscustomobject]@{ Id = 'wsl'; Name = 'WSL 2 (Windows Subsystem for Linux)'; Features = @('Microsoft-Windows-Subsystem-Linux', 'VirtualMachinePlatform'); ProOnly = $false
            Description = 'Run Arch, Ubuntu and other Linux distros inside Windows. After the restart, run: wsl --install archlinux (or another distro).' }
        [pscustomobject]@{ Id = 'hyperv'; Name = 'Hyper-V'; Features = @('Microsoft-Hyper-V-All'); ProOnly = $true
            Description = "Microsoft's virtual machine platform. Pro, Education and Enterprise only." }
        [pscustomobject]@{ Id = 'sandbox'; Name = 'Windows Sandbox'; Features = @('Containers-DisposableClientVM'); ProOnly = $true
            Description = 'A throwaway desktop for testing downloads; wiped when you close it. Pro, Education and Enterprise only.' }
        [pscustomobject]@{ Id = 'netfx3'; Name = '.NET Framework 3.5'; Features = @('NetFx3'); ProOnly = $false
            Description = 'Needed by older games, launchers and tools. Downloads from Windows Update.' }
        [pscustomobject]@{ Id = 'directplay'; Name = 'Legacy DirectPlay'; Features = @('LegacyComponents', 'DirectPlay'); ProOnly = $false
            Description = 'Networking for older games (many 2000s titles on Steam and GOG).' }
    )
}

function Get-RbiFeatureState {
    param([string]$Id)
    $f = Get-RbiFeatures | Where-Object { $_.Id -eq $Id }
    $states = foreach ($n in $f.Features) { (Get-WindowsOptionalFeature -Online -FeatureName $n -ErrorAction SilentlyContinue).State }
    if (@($states | Where-Object { $_ -eq 'Enabled' }).Count -eq @($f.Features).Count) { return 'Enabled' }
    if (@($states | Where-Object { $_ }).Count -eq 0) { return 'Unavailable' }
    return 'Disabled'
}

function Set-RbiFeature {
    param([string]$Id, [switch]$Disable)
    $f = Get-RbiFeatures | Where-Object { $_.Id -eq $Id }
    if (-not $f) { Write-RbiLog "Unknown feature '$Id'." Warn; return }
    if ($f.ProOnly -and (Get-RbiWindowsInfo).IsHome -and -not $Disable) { Write-RbiLog "$($f.Name) needs Windows Pro, Education or Enterprise." Warn; return }
    $restart = $false
    foreach ($n in $f.Features) {
        Write-RbiLog "$(if ($Disable) { 'Turning off' } else { 'Turning on' }) $n" Step
        if (Test-RbiDryRun) { Write-RbiLog "[dry run] $n" Dim; continue }
        try {
            $r = if ($Disable) { Disable-WindowsOptionalFeature -Online -FeatureName $n -NoRestart -ErrorAction Stop }
                 else { Enable-WindowsOptionalFeature -Online -FeatureName $n -All -NoRestart -ErrorAction Stop }
            if ($r.RestartNeeded) { $restart = $true }
        } catch { Write-RbiLog "$n : $($_.Exception.Message)" Error }
    }
    if ($Id -eq 'wsl' -and -not $Disable -and -not (Test-RbiDryRun)) {
        $wsl = Join-Path $env:SystemRoot 'System32\wsl.exe'
        if (Test-Path $wsl) { [void](Invoke-RbiNative $wsl @('--update')); [void](Invoke-RbiNative $wsl @('--set-default-version', '2')) }
    }
    Write-RbiLog "$($f.Name) $(if ($Disable) { 'turned off' } else { 'turned on' })." Ok
    if ($restart) { Write-RbiLog 'Restart Windows to finish.' Warn }
}

function Set-RbiUpdatePolicy {
    # Default = remove the kit's policies; Security = defer feature updates a year. Driver updates are separate.
    param([ValidateSet('default', 'security')][string]$Mode, [bool]$NoDrivers)
    $applied = Get-RbiAppliedTweakIds
    $doApply = @(); $doUndo = @()
    if ($Mode -eq 'security') { if ($applied -notcontains 'updates-security') { $doApply += 'updates-security' } }
    elseif ($applied -contains 'updates-security') { $doUndo += 'updates-security' }
    if ($NoDrivers) { if ($applied -notcontains 'updates-nodrivers') { $doApply += 'updates-nodrivers' } }
    elseif ($applied -contains 'updates-nodrivers') { $doUndo += 'updates-nodrivers' }
    if ($doUndo.Count) { [void](Invoke-RbiTweaks -Ids $doUndo -Undo -NoRestorePoint) }
    if ($doApply.Count) { [void](Invoke-RbiTweaks -Ids $doApply) }
    if (-not $doUndo.Count -and -not $doApply.Count) { Write-RbiLog 'Windows Update policy already set that way.' Ok }
    if ($Mode -eq 'security' -and (Get-RbiWindowsInfo).IsHome) { Write-RbiLog 'Note: Windows Home ignores update deferral policies.' Warn }
}

function Get-RbiRepairs {
    return @(
        [pscustomobject]@{ Id = 'sfc'; Name = 'Check system files (SFC)'; Description = 'sfc /scannow: finds and repairs damaged Windows files. Takes 5-15 minutes.' }
        [pscustomobject]@{ Id = 'dism'; Name = 'Repair the Windows image (DISM)'; Description = 'DISM /Online /Cleanup-Image /RestoreHealth: repairs the component store SFC repairs from. Run it before SFC if SFC fails.' }
        [pscustomobject]@{ Id = 'network'; Name = 'Reset network (DNS, Winsock, IP)'; Description = 'Flushes DNS and resets Winsock and the TCP/IP stack. Fixes most "connected but no internet" problems. Restart afterwards.' }
        [pscustomobject]@{ Id = 'dns'; Name = 'Flush DNS cache'; Description = 'ipconfig /flushdns: forgets cached website addresses.' }
        [pscustomobject]@{ Id = 'wureset'; Name = 'Reset Windows Update'; Description = 'Stops update services, renames SoftwareDistribution and catroot2 to .bak folders, and starts them again. Fixes stuck or failing updates.' }
        [pscustomobject]@{ Id = 'store'; Name = 'Repair the Microsoft Store'; Description = 'Re-registers the Store app for every user and clears its cache (wsreset).' }
        [pscustomobject]@{ Id = 'temp'; Name = 'Clear temporary files'; Description = 'Deletes files older than a day from your Temp folder and Windows\Temp. Files in use are skipped.' }
        [pscustomobject]@{ Id = 'restorepoint'; Name = 'Create a restore point now'; Description = 'Makes a System Restore point you can roll back to from Settings > System > Recovery.' }
        [pscustomobject]@{ Id = 'explorer'; Name = 'Restart Explorer'; Description = 'Restarts the taskbar and File Explorer so Explorer tweaks show.' }
    )
}

function Invoke-RbiRepair {
    param([string]$Id)
    $r = Get-RbiRepairs | Where-Object { $_.Id -eq $Id }
    if (-not $r) { Write-RbiLog "Unknown repair '$Id'." Warn; return }
    Write-RbiLog $r.Name Step
    switch ($Id) {
        'sfc' { $c = Invoke-RbiNative (Join-Path $env:SystemRoot 'System32\sfc.exe') @('/scannow'); Write-RbiLog "SFC finished (exit $c). Details: %WINDIR%\Logs\CBS\CBS.log" $(if ($c -eq 0) { 'Ok' } else { 'Warn' }) }
        'dism' { $c = Invoke-RbiNative (Join-Path $env:SystemRoot 'System32\dism.exe') @('/Online', '/Cleanup-Image', '/RestoreHealth'); Write-RbiLog "DISM finished (exit $c)." $(if ($c -eq 0) { 'Ok' } else { 'Warn' }) }
        'dns' { [void](Invoke-RbiNative 'ipconfig.exe' @('/flushdns')); Write-RbiLog 'DNS cache flushed.' Ok }
        'network' {
            [void](Invoke-RbiNative 'ipconfig.exe' @('/flushdns'))
            [void](Invoke-RbiNative 'netsh.exe' @('winsock', 'reset'))
            [void](Invoke-RbiNative 'netsh.exe' @('int', 'ip', 'reset'))
            Write-RbiLog 'Network stack reset. Restart Windows to finish.' Warn
        }
        'wureset' {
            $svcs = @('wuauserv', 'bits', 'cryptsvc', 'msiserver', 'usosvc')
            if (Test-RbiDryRun) { Write-RbiLog '[dry run] stop update services, rename SoftwareDistribution and catroot2, start them again' Dim; return }
            foreach ($s in $svcs) { Stop-Service -Name $s -Force -ErrorAction SilentlyContinue }
            $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
            foreach ($d in @((Join-Path $env:SystemRoot 'SoftwareDistribution'), (Join-Path $env:SystemRoot 'System32\catroot2'))) {
                if (Test-Path $d) {
                    try { Rename-Item $d ((Split-Path $d -Leaf) + ".bak-$stamp") -ErrorAction Stop; Write-RbiLog "Renamed $d" Dim }
                    catch { Write-RbiLog "Couldn't rename $d : $($_.Exception.Message)" Warn }
                }
            }
            foreach ($s in $svcs) { Start-Service -Name $s -ErrorAction SilentlyContinue }
            Write-RbiLog 'Windows Update reset. Check for updates again in Settings.' Ok
        }
        'store' {
            if (Test-RbiDryRun) { Write-RbiLog '[dry run] re-register Microsoft.WindowsStore and run wsreset' Dim; return }
            Get-AppxPackage -AllUsers -Name Microsoft.WindowsStore -ErrorAction SilentlyContinue | ForEach-Object {
                try { Add-AppxPackage -DisableDevelopmentMode -Register (Join-Path $_.InstallLocation 'AppXManifest.xml') -ErrorAction Stop }
                catch { Write-RbiLog "Re-register: $($_.Exception.Message)" Warn }
            }
            Start-Process -FilePath (Join-Path $env:SystemRoot 'System32\wsreset.exe') -ErrorAction SilentlyContinue
            Write-RbiLog 'Microsoft Store re-registered; wsreset opens the Store when it has finished.' Ok
        }
        'temp' {
            $cut = (Get-Date).AddDays(-1); $n = 0
            foreach ($d in @($env:TEMP, (Join-Path $env:SystemRoot 'Temp'))) {
                if (-not (Test-Path $d)) { continue }
                foreach ($i in @(Get-ChildItem $d -Force -ErrorAction SilentlyContinue | Where-Object { $_.LastWriteTime -lt $cut })) {
                    if (Test-RbiDryRun) { $n++; continue }
                    try { Remove-Item $i.FullName -Recurse -Force -ErrorAction Stop; $n++ } catch { }
                }
            }
            Write-RbiLog "$(if (Test-RbiDryRun) { '[dry run] would remove' } else { 'Removed' }) $n item(s)." Ok
        }
        'restorepoint' { $global:RbiCtx.RestorePointDone = $false; [void](New-RbiRestorePoint -Description 'RBI Window Debloat Kit: manual restore point') }
        'explorer' { Restart-RbiExplorer }
    }
}
