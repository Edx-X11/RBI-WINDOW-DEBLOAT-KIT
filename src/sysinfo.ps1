# RBI Window Debloat Kit - Gromfetch-style system readout.

function Get-RbiSystemInfo {
    $info = [ordered]@{}
    $w = Get-RbiWindowsInfo
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
    $cs = Get-CimInstance Win32_ComputerSystem -ErrorAction SilentlyContinue
    $info['User']    = "$env:USERNAME@$env:COMPUTERNAME"
    $info['OS']      = "$($w.Name) $($w.DisplayVersion)"
    $info['Build']   = "$($w.Build).$($w.Ubr) ($($w.Edition))"
    if ($os) {
        $up = (Get-Date) - $os.LastBootUpTime
        $info['Uptime'] = '{0}d {1}h {2}m' -f $up.Days, $up.Hours, $up.Minutes
    }
    if ($cs) { $info['Model'] = ("$($cs.Manufacturer) $($cs.Model)").Trim() }
    $cpu = Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cpu) { $info['CPU'] = ('{0} ({1}C/{2}T)' -f ($cpu.Name -replace '\s+', ' ').Trim(), $cpu.NumberOfCores, $cpu.NumberOfLogicalProcessors) }
    $gpus = @(Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { $_.Name -notmatch 'Basic Display|Remote|Virtual' } | ForEach-Object { $_.Name })
    $info['GPU'] = if ($gpus.Count) { $gpus -join ', ' } else { 'unknown' }
    if ($os) {
        $total = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
        $used = [math]::Round(($os.TotalVisibleMemorySize - $os.FreePhysicalMemory) / 1MB, 1)
        $info['Memory'] = "$used GB / $total GB"
    }
    $disks = @(Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' -ErrorAction SilentlyContinue | ForEach-Object {
            '{0} {1} GB free of {2} GB' -f $_.DeviceID, [math]::Round($_.FreeSpace / 1GB, 1), [math]::Round($_.Size / 1GB, 0) })
    $info['Disks'] = $disks -join '; '
    $plan = (& powercfg.exe /getactivescheme 2>$null) -join ' '
    if ($plan -match '\((.+)\)') { $info['Power plan'] = $Matches[1] }
    $hags = Get-RbiRegistryValue 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode'
    $info['GPU scheduling'] = if ($hags.Exists -and [int]$hags.Value -eq 2) { 'on (HAGS)' } else { 'off' }
    $gm = Get-RbiRegistryValue 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled'
    $info['Game Mode'] = if (-not $gm.Exists -or [int]$gm.Value -eq 1) { 'on' } else { 'off' }
    $wv = Get-RbiWingetVersion
    $info['winget'] = if ($wv) { $wv } else { 'not installed' }
    $info['Scoop'] = if (Get-RbiScoopShim) { 'installed' } else { 'not installed' }
    $java = Find-RbiJava
    $info['Java 21+'] = if ($java) { $java } else { 'not found' }
    $py = Find-RbiPython
    $info['Python 3'] = if ($py) { $py } else { 'not found' }
    $info['Kit tweaks'] = "$((Get-RbiAppliedTweakIds).Count) applied"

    $tools = @()
    $rec = Get-RbiInstalledRecords
    foreach ($k in ($rec.Keys | Sort-Object)) {
        $r = $rec[$k]
        $tools += ('{0} {1}' -f $r.name, $(if ($r.version) { $r.version } else { "($($r.method))" })).Trim()
    }
    foreach ($cmd in @('rbi', 'rbis', 'rbicrate', 'gromfetch', 'days', 'daily-baa', 'edx-arcade', 'edx-health')) {
        $c = Get-Command $cmd -ErrorAction SilentlyContinue
        if ($c -and -not ($tools -match [regex]::Escape($cmd))) { $tools += "$cmd (on PATH)" }
    }
    $info['EDX / RBI tools'] = if ($tools.Count) { $tools -join ', ' } else { 'none yet' }
    return $info
}

function Format-RbiSystemInfo {
    param($Info)
    $w = ($Info.Keys | Measure-Object -Property Length -Maximum).Maximum
    $lines = @('RBI Window Debloat Kit - system info', '')
    foreach ($k in $Info.Keys) { $lines += ('{0}  {1}' -f $k.PadRight($w), $Info[$k]) }
    return ($lines -join [Environment]::NewLine)
}
