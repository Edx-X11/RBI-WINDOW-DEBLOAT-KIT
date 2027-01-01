# RBI Window Debloat Kit - core: context, logging, data, registry, PATH, downloads, restore points.
# Every function is named Verb-Rbi* so the GUI can copy them into background runspaces.
# Keep this file ASCII-only: Windows PowerShell 5.1 reads BOM-less scripts as the ANSI code page.

function Initialize-RbiContext {
    param([switch]$DryRun, [switch]$Cli, [string]$SourceUrl)
    $root = Join-Path $env:LOCALAPPDATA 'RBI-Debloat-Kit'
    $ctx = [hashtable]::Synchronized(@{})
    $ctx.Version     = $script:RbiVersion
    $ctx.Root        = $root
    $ctx.Logs        = Join-Path $root 'logs'
    $ctx.Backups     = Join-Path $root 'backups'
    $ctx.Bin         = Join-Path $root 'bin'
    $ctx.ToolsRoot   = Join-Path $env:LOCALAPPDATA 'EDX-Tools'
    $ctx.ToolsBin    = Join-Path $ctx.ToolsRoot 'bin'
    $ctx.ToolsApps   = Join-Path $ctx.ToolsRoot 'apps'
    $ctx.StateFile   = Join-Path $ctx.Backups 'state.json'
    $ctx.SettingsFile= Join-Path $root 'settings.json'
    $ctx.DryRun      = [bool]$DryRun
    $ctx.Cli         = [bool]$Cli
    $ctx.SourceUrl   = $SourceUrl
    $ctx.Queue       = New-Object 'System.Collections.Concurrent.ConcurrentQueue[object]'
    $ctx.LogLock     = New-Object object
    $ctx.Cancel      = $false
    $ctx.Busy        = $false
    $ctx.RestorePointDone = $false
    $ctx.SessionBackup = $null
    $ctx.DataCache   = @{}
    $ctx.ProvisionedCache = $null
    $ctx.AutoRestartExplorer = $true
    foreach ($d in @($root, $ctx.Logs, $ctx.Backups, $ctx.Bin)) {
        if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
    }
    $ctx.LogFile = Join-Path $ctx.Logs ('rbi-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '.log')
    $global:RbiCtx = $ctx
    return $ctx
}

function Write-RbiLog {
    param([Parameter(Position = 0)][AllowEmptyString()][string]$Message, [Parameter(Position = 1)][ValidateSet('Info', 'Ok', 'Warn', 'Error', 'Step', 'Dim')][string]$Level = 'Info')
    $ctx = $global:RbiCtx
    $stamp = Get-Date -Format 'HH:mm:ss'
    $tag = switch ($Level) { 'Ok' { ' OK ' } 'Warn' { 'WARN' } 'Error' { 'FAIL' } 'Step' { '>>> ' } 'Dim' { '    ' } default { '    ' } }
    $line = "[$stamp] $tag $Message"
    if ($ctx) {
        if ($ctx.LogFile) {
            [System.Threading.Monitor]::Enter($ctx.LogLock)
            try { [System.IO.File]::AppendAllText($ctx.LogFile, $line + [Environment]::NewLine) } catch { } finally { [System.Threading.Monitor]::Exit($ctx.LogLock) }
        }
        if ($ctx.Queue) { $ctx.Queue.Enqueue(@{ Type = 'log'; Text = $line; Level = $Level }) }
        if ($ctx.Cli) {
            $color = switch ($Level) { 'Ok' { 'Green' } 'Warn' { 'Yellow' } 'Error' { 'Red' } 'Step' { 'Magenta' } 'Dim' { 'DarkGray' } default { 'Gray' } }
            Write-Host $line -ForegroundColor $color
        }
    } else {
        Write-Host $line
    }
}

function Set-RbiProgress {
    param([double]$Percent, [string]$Text)
    if ($global:RbiCtx -and $global:RbiCtx.Queue) { $global:RbiCtx.Queue.Enqueue(@{ Type = 'progress'; Percent = $Percent; Text = $Text }) }
}

function Test-RbiCancel {
    if ($global:RbiCtx -and $global:RbiCtx.Cancel) { Write-RbiLog 'Stopped: the rest of the queue was skipped.' Warn; return $true }
    return $false
}

function Test-RbiDryRun { return [bool]($global:RbiCtx -and $global:RbiCtx.DryRun) }

function Test-RbiAdmin {
    $id = [Security.Principal.WindowsIdentity]::GetCurrent()
    return (New-Object Security.Principal.WindowsPrincipal($id)).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function ConvertTo-RbiHashtable {
    param($InputObject)
    if ($null -eq $InputObject) { return $null }
    if ($InputObject -is [System.Collections.IDictionary]) {
        $h = @{}
        foreach ($k in $InputObject.Keys) { $h[$k] = ConvertTo-RbiHashtable $InputObject[$k] }
        return $h
    }
    if ($InputObject -is [System.Management.Automation.PSCustomObject]) {
        $h = @{}
        foreach ($p in $InputObject.PSObject.Properties) { $h[$p.Name] = ConvertTo-RbiHashtable $p.Value }
        return $h
    }
    if (($InputObject -is [System.Collections.IEnumerable]) -and -not ($InputObject -is [string])) {
        $list = New-Object System.Collections.ArrayList
        foreach ($i in $InputObject) { [void]$list.Add((ConvertTo-RbiHashtable $i)) }
        return , $list.ToArray()
    }
    return $InputObject
}

function Get-RbiData {
    # Catalogs live in src/data/*.json; build.ps1 embeds them in Get-RbiEmbeddedData.
    param([ValidateSet('tweaks', 'apps', 'edx-tools')][string]$Name)
    $ctx = $global:RbiCtx
    if ($ctx -and $ctx.DataCache.ContainsKey($Name)) { return $ctx.DataCache[$Name] }
    $text = Get-RbiEmbeddedData -Name $Name
    $data = $text | ConvertFrom-Json
    if ($ctx) { $ctx.DataCache[$Name] = $data }
    return $data
}

function Get-RbiProp {
    # Safe property read for PSCustomObjects from JSON (missing property -> default).
    param($Object, [string]$Name, $Default = $null)
    if ($null -eq $Object) { return $Default }
    if ($Object -is [System.Collections.IDictionary]) { if ($Object.Contains($Name)) { return $Object[$Name] } else { return $Default } }
    $p = $Object.PSObject.Properties[$Name]
    if ($p) { return $p.Value }
    return $Default
}

function Get-RbiWindowsInfo {
    $cv = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $p = Get-ItemProperty -Path $cv -ErrorAction SilentlyContinue
    $build = 0
    [void][int]::TryParse([string]$p.CurrentBuildNumber, [ref]$build)
    $name = [string]$p.ProductName
    if ($build -ge 22000) { $name = $name -replace 'Windows 10', 'Windows 11' }
    return [pscustomobject]@{
        Build          = $build
        Ubr            = $p.UBR
        DisplayVersion = $(if ($p.DisplayVersion) { $p.DisplayVersion } else { $p.ReleaseId })
        Edition        = [string]$p.EditionID
        Name           = $name
        IsWindows11    = ($build -ge 22000)
        IsHome         = ([string]$p.EditionID -match '^Core')
    }
}

# ------------------------------------------------------------------ registry (64-bit view, exact value kinds)

function Split-RbiRegistryPath {
    param([string]$Path)
    if ($Path -notmatch '^(HKLM|HKCU|HKCR|HKU):\\?(.*)$') { throw "Unsupported registry path: $Path" }
    $hive = switch ($Matches[1]) {
        'HKLM' { [Microsoft.Win32.RegistryHive]::LocalMachine }
        'HKCU' { [Microsoft.Win32.RegistryHive]::CurrentUser }
        'HKCR' { [Microsoft.Win32.RegistryHive]::ClassesRoot }
        'HKU'  { [Microsoft.Win32.RegistryHive]::Users }
    }
    return @{ Hive = $hive; HiveName = $Matches[1]; SubKey = $Matches[2].TrimEnd('\') }
}

function Open-RbiRegistryKey {
    param([string]$Path, [switch]$Write, [switch]$Create)
    $s = Split-RbiRegistryPath $Path
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($s.Hive, [Microsoft.Win32.RegistryView]::Registry64)
    if ($Create) { return $base.CreateSubKey($s.SubKey) }
    return $base.OpenSubKey($s.SubKey, [bool]$Write)
}

function Get-RbiFirstMissingKey {
    # The highest key in the path that doesn't exist yet (what undo should delete), or $null.
    param([string]$Path)
    $s = Split-RbiRegistryPath $Path
    $parts = $s.SubKey -split '\\'
    $acc = ''
    for ($i = 0; $i -lt $parts.Count; $i++) {
        $acc = if ($acc) { $acc + '\' + $parts[$i] } else { $parts[$i] }
        $k = Open-RbiRegistryKey ($s.HiveName + ':\' + $acc)
        if ($null -eq $k) { return ($s.HiveName + ':\' + $acc) }
        $k.Close()
    }
    return $null
}

function Get-RbiRegistryValue {
    param([string]$Path, [string]$Name)
    $vn = if ($Name -eq '(Default)') { '' } else { $Name }
    $k = Open-RbiRegistryKey $Path
    if ($null -eq $k) { return @{ KeyExists = $false; Exists = $false } }
    try {
        if ($k.GetValueNames() -notcontains $vn) { return @{ KeyExists = $true; Exists = $false } }
        $kind = $k.GetValueKind($vn).ToString()
        $val = $k.GetValue($vn, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        if ($kind -eq 'Binary') { $val = [Convert]::ToBase64String([byte[]]$val) }
        return @{ KeyExists = $true; Exists = $true; Value = $val; Type = $kind }
    } finally { $k.Close() }
}

function Set-RbiRegistryValue {
    param([string]$Path, [string]$Name, $Value, [string]$Type = 'DWord')
    $vn = if ($Name -eq '(Default)') { '' } else { $Name }
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] set $Path\$Name = $Value ($Type)" Dim; return }
    $k = Open-RbiRegistryKey $Path -Create
    try {
        $kind = [Microsoft.Win32.RegistryValueKind]$Type
        $v = switch ($Type) {
            'DWord'       { [BitConverter]::ToInt32([BitConverter]::GetBytes([uint32]([int64]$Value -band 0xFFFFFFFFL)), 0) }
            'QWord'       { [int64]$Value }
            'Binary'      { [Convert]::FromBase64String([string]$Value) }
            'MultiString' { [string[]]$Value }
            default       { [string]$Value }
        }
        $k.SetValue($vn, $v, $kind)
    } finally { $k.Close() }
}

function Remove-RbiRegistryValue {
    param([string]$Path, [string]$Name)
    $vn = if ($Name -eq '(Default)') { '' } else { $Name }
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] delete $Path\$Name" Dim; return }
    $k = Open-RbiRegistryKey $Path -Write
    if ($null -eq $k) { return }
    try { $k.DeleteValue($vn, $false) } finally { $k.Close() }
}

function Remove-RbiRegistryKey {
    param([string]$Path)
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] delete key $Path" Dim; return }
    $s = Split-RbiRegistryPath $Path
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($s.Hive, [Microsoft.Win32.RegistryView]::Registry64)
    try { $base.DeleteSubKeyTree($s.SubKey, $false) } catch { Write-RbiLog "Couldn't delete $Path : $($_.Exception.Message)" Warn }
}

function Export-RbiRegistryKey {
    # Saves a .reg copy of a key before it changes, in this session's backup folder.
    param([string]$Path)
    $s = Split-RbiRegistryPath $Path
    $k = Open-RbiRegistryKey $Path
    if ($null -eq $k) { return }
    $k.Close()
    $dir = Get-RbiSessionBackupDir
    $file = Join-Path $dir (($s.HiveName + '_' + $s.SubKey) -replace '[\\/:*?"<>| {}]', '_')
    if ($file.Length -gt 200) { $file = $file.Substring(0, 200) }
    $file += '.reg'
    if (Test-Path $file) { return }
    if (Test-RbiDryRun) { return }
    & reg.exe export ($s.HiveName + '\' + $s.SubKey) $file /y /reg:64 2>&1 | Out-Null
}

function Get-RbiSessionBackupDir {
    $ctx = $global:RbiCtx
    if (-not $ctx.SessionBackup) {
        $ctx.SessionBackup = Join-Path $ctx.Backups (Get-Date -Format 'yyyyMMdd-HHmmss')
    }
    if (-not (Test-Path $ctx.SessionBackup) -and -not (Test-RbiDryRun)) { New-Item -ItemType Directory -Force -Path $ctx.SessionBackup | Out-Null }
    return $ctx.SessionBackup
}

# ------------------------------------------------------------------ processes, PATH, downloads

function Invoke-RbiNative {
    # Runs a program, sends its output to the log, returns the exit code.
    param([string]$FilePath, [string[]]$ArgumentList = @(), [switch]$Quiet)
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] $FilePath $($ArgumentList -join ' ')" Dim; return 0 }
    $global:LASTEXITCODE = 0
    try {
        & $FilePath @ArgumentList 2>&1 | ForEach-Object {
            $t = ([string]$_) -replace '[\x00-\x08\x0B\x0C\x0E-\x1F]', ''
            $t = $t.Trim()
            if ($Quiet -or -not $t) { return }
            # winget and others draw spinners and progress bars; keep the log readable
            if ($t -match '^[\-\\|/\s]+$' -or $t -match '[\u2580-\u259F]' -or $t -match '^\d+(\.\d+)?\s*(KB|MB|GB)\s*/') { return }
            Write-RbiLog $t Dim
        }
    } catch {
        Write-RbiLog "$FilePath : $($_.Exception.Message)" Error
        return 1
    }
    return $LASTEXITCODE
}

function Invoke-RbiProcess {
    # Start-Process -Wait with an exit code, for installers that open their own windows.
    param([string]$FilePath, [string[]]$ArgumentList = @())
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] $FilePath $($ArgumentList -join ' ')" Dim; return 0 }
    $p = Start-Process -FilePath $FilePath -ArgumentList $ArgumentList -Wait -PassThru -WindowStyle Hidden
    return $p.ExitCode
}

function Update-RbiProcessPath {
    $m = [Environment]::GetEnvironmentVariable('Path', 'Machine')
    $u = [Environment]::GetEnvironmentVariable('Path', 'User')
    $env:Path = (@($m, $u) | Where-Object { $_ }) -join ';'
}

function Send-RbiSettingChange {
    if (-not ('RbiNative.Env' -as [type])) {
        Add-Type -Namespace RbiNative -Name Env -MemberDefinition @'
[DllImport("user32.dll", SetLastError = true, CharSet = CharSet.Auto)]
public static extern IntPtr SendMessageTimeout(IntPtr hWnd, uint Msg, UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out UIntPtr lpdwResult);
'@
    }
    $r = [UIntPtr]::Zero
    [void][RbiNative.Env]::SendMessageTimeout([IntPtr]0xffff, 0x1A, [UIntPtr]::Zero, 'Environment', 2, 5000, [ref]$r)
}

function Add-RbiUserPath {
    param([string]$Directory)
    $key = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment', $true)
    try {
        $cur = [string]$key.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        $parts = @($cur -split ';' | Where-Object { $_ })
        $present = $parts | Where-Object { [Environment]::ExpandEnvironmentVariables($_).TrimEnd('\') -ieq $Directory.TrimEnd('\') }
        if (-not $present) {
            if (Test-RbiDryRun) { Write-RbiLog "[dry run] add $Directory to your PATH" Dim }
            else {
                $key.SetValue('Path', (($parts + $Directory) -join ';'), [Microsoft.Win32.RegistryValueKind]::ExpandString)
                Send-RbiSettingChange
                Write-RbiLog "Added $Directory to your PATH (new terminals pick it up)." Ok
            }
        }
    } finally { $key.Close() }
    if (($env:Path -split ';') -notcontains $Directory) { $env:Path = $env:Path.TrimEnd(';') + ';' + $Directory }
}

function Get-RbiWebHeaders {
    $h = @{ 'User-Agent' = 'RBI-Window-Debloat-Kit'; 'Accept' = 'application/vnd.github+json' }
    if ($env:GITHUB_TOKEN) { $h['Authorization'] = 'Bearer ' + $env:GITHUB_TOKEN }
    return $h
}

function Invoke-RbiDownload {
    param([string]$Uri, [string]$OutFile)
    $old = $ProgressPreference
    $ProgressPreference = 'SilentlyContinue'
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -Uri $Uri -OutFile $OutFile -UseBasicParsing -Headers @{ 'User-Agent' = 'RBI-Window-Debloat-Kit' } -ErrorAction Stop
    } finally { $ProgressPreference = $old }
}

function Get-RbiTempDir {
    $d = Join-Path ([IO.Path]::GetTempPath()) ('rbi-' + [Guid]::NewGuid().ToString('N').Substring(0, 12))
    New-Item -ItemType Directory -Force -Path $d | Out-Null
    return $d
}

function Invoke-RbiRemoteScript {
    # Runs a project's own installer script in a child Windows PowerShell, so its 'exit' can't close the kit.
    param([string]$Uri, [string[]]$ArgumentList = @())
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] run $Uri $($ArgumentList -join ' ')" Dim; return 0 }
    $tmp = Get-RbiTempDir
    try {
        $file = Join-Path $tmp 'install.ps1'
        Invoke-RbiDownload -Uri $Uri -OutFile $file
        $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        return (Invoke-RbiNative $ps (@('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $file) + $ArgumentList))
    } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

# ------------------------------------------------------------------ settings and restore points

function Get-RbiSettings {
    $f = $global:RbiCtx.SettingsFile
    if (Test-Path $f) { try { return (ConvertTo-RbiHashtable (Get-Content $f -Raw | ConvertFrom-Json)) } catch { } }
    return @{}
}

function Set-RbiSetting {
    param([string]$Name, $Value)
    $s = Get-RbiSettings
    $s[$Name] = $Value
    try { ($s | ConvertTo-Json -Depth 5) | Set-Content -Path $global:RbiCtx.SettingsFile -Encoding UTF8 } catch { }
}

function New-RbiRestorePoint {
    param([string]$Description = 'RBI Window Debloat Kit')
    $ctx = $global:RbiCtx
    if ($ctx.RestorePointDone) { return $true }
    if (Test-RbiDryRun) { Write-RbiLog '[dry run] create a System Restore point' Dim; $ctx.RestorePointDone = $true; return $true }
    Write-RbiLog 'Creating a System Restore point...' Step
    $key = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\SystemRestore'
    $old = Get-RbiRegistryValue $key 'SystemRestorePointCreationFrequency'
    try {
        try { Enable-ComputerRestore -Drive "$env:SystemDrive\" -ErrorAction Stop } catch { }
        # Windows allows one restore point per 24 hours by default; lift that for this one
        Set-RbiRegistryValue $key 'SystemRestorePointCreationFrequency' 0 'DWord'
        Checkpoint-Computer -Description $Description -RestorePointType 'MODIFY_SETTINGS' -ErrorAction Stop
        Write-RbiLog 'Restore point created.' Ok
        $ctx.RestorePointDone = $true
        return $true
    } catch {
        Write-RbiLog "Couldn't create a restore point: $($_.Exception.Message). Registry and service backups are still saved." Warn
        return $false
    } finally {
        if ($old.Exists) { Set-RbiRegistryValue $key 'SystemRestorePointCreationFrequency' $old.Value 'DWord' }
        else { Remove-RbiRegistryValue $key 'SystemRestorePointCreationFrequency' }
    }
}

function Restart-RbiExplorer {
    if (Test-RbiDryRun) { Write-RbiLog '[dry run] restart Explorer' Dim; return }
    Write-RbiLog 'Restarting Explorer so the changes show...' Step
    Get-Process explorer -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 800
    if (-not (Get-Process explorer -ErrorAction SilentlyContinue)) { Start-Process explorer.exe }
}

function Get-RbiLatestVersion {
    # Newest published release of the kit, or $null when offline or rate-limited. Never throws.
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        $r = Invoke-RestMethod -Uri 'https://api.github.com/repos/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/releases/latest' -Headers (Get-RbiWebHeaders) -UseBasicParsing -TimeoutSec 8 -ErrorAction Stop
        return ([string]$r.tag_name).TrimStart('v')
    } catch { return $null }
}

function Test-RbiNewerVersion {
    param([string]$Latest, [string]$Current)
    $a = $null; $b = $null
    if (-not [version]::TryParse($Latest, [ref]$a) -or -not [version]::TryParse($Current, [ref]$b)) { return $false }
    return ($a -gt $b)
}
