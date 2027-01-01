# RBI Window Debloat Kit - winget and Scoop installers, and the runtimes the EDX tools need.

function Get-RbiApps { return @((Get-RbiData 'apps').apps) }
function Get-RbiAppCategories { return @((Get-RbiData 'apps').categories) }

function Get-RbiAppPresetIds {
    param([string]$Preset)
    return @(Get-RbiApps | Where-Object { @($_.presets) -contains $Preset } | ForEach-Object { $_.id })
}

function Test-RbiWinget {
    $c = Get-Command winget -ErrorAction SilentlyContinue
    if (-not $c) {
        $local = Join-Path $env:LOCALAPPDATA 'Microsoft\WindowsApps\winget.exe'
        if (Test-Path $local) { $env:Path = $env:Path.TrimEnd(';') + ';' + (Split-Path $local) ; return $true }
        return $false
    }
    return $true
}

function Get-RbiWingetVersion {
    if (-not (Test-RbiWinget)) { return $null }
    try { $v = (& winget --version 2>$null | Select-Object -First 1); return ([string]$v).Trim() } catch { return $null }
}

function Install-RbiWinget {
    # winget ships with App Installer. Fresh or LTSC installs can be missing it or have one too old to work.
    $v = Get-RbiWingetVersion
    if ($v -and $v -match '^v?(\d+)\.(\d+)' -and ([int]$Matches[1] -gt 1 -or [int]$Matches[2] -ge 6)) { return $true }
    Write-RbiLog $(if ($v) { "winget $v is too old; updating App Installer..." } else { 'winget is missing; installing App Installer...' }) Step
    if (Test-RbiDryRun) { Write-RbiLog '[dry run] install winget' Dim; return $true }
    try {
        # Microsoft's supported route: the WinGet client module repairs or installs winget with its dependencies.
        if (-not (Get-PackageProvider -ListAvailable -Name NuGet -ErrorAction SilentlyContinue)) {
            Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Force -Scope AllUsers | Out-Null
        }
        if (-not (Get-Module -ListAvailable -Name Microsoft.WinGet.Client)) {
            Install-Module -Name Microsoft.WinGet.Client -Force -Scope AllUsers -AllowClobber -Repository PSGallery -ErrorAction Stop | Out-Null
        }
        Import-Module Microsoft.WinGet.Client -ErrorAction Stop
        Repair-WinGetPackageManager -AllUsers -Latest -Force -ErrorAction Stop | Out-Null
    } catch {
        Write-RbiLog "The WinGet module route failed ($($_.Exception.Message)); trying the App Installer bundle." Warn
        $tmp = Get-RbiTempDir
        try {
            Invoke-RbiDownload 'https://aka.ms/Microsoft.VCLibs.x64.14.00.Desktop.appx' (Join-Path $tmp 'vclibs.appx')
            Invoke-RbiDownload 'https://github.com/microsoft/microsoft-ui-xaml/releases/download/v2.8.6/Microsoft.UI.Xaml.2.8.x64.appx' (Join-Path $tmp 'xaml.appx')
            Invoke-RbiDownload 'https://aka.ms/getwinget' (Join-Path $tmp 'winget.msixbundle')
            foreach ($f in 'vclibs.appx', 'xaml.appx') { try { Add-AppxPackage -Path (Join-Path $tmp $f) -ErrorAction Stop } catch { } }
            Add-AppxPackage -Path (Join-Path $tmp 'winget.msixbundle') -ErrorAction Stop
        } catch {
            Write-RbiLog "Couldn't install winget: $($_.Exception.Message). Install 'App Installer' from the Microsoft Store and try again." Error
            return $false
        } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    }
    Update-RbiProcessPath
    $ok = Test-RbiWinget
    if ($ok) { Write-RbiLog "winget is ready ($(Get-RbiWingetVersion))." Ok }
    return $ok
}

function Test-RbiWingetInstalled {
    param([string]$Id)
    if (-not (Test-RbiWinget)) { return $false }
    $out = & winget list --id $Id -e --accept-source-agreements --disable-interactivity 2>$null
    return [bool]($out | Where-Object { $_ -match [regex]::Escape($Id) })
}

function Install-RbiWingetApps {
    param([string[]]$Ids, [switch]$Force)
    $Ids = @($Ids | Where-Object { $_ } | Select-Object -Unique)
    $res = @{ installed = @(); skipped = @(); failed = @() }
    if ($Ids.Count -eq 0) { Write-RbiLog 'No apps selected.' Warn; return $res }
    if (-not (Install-RbiWinget)) { $res.failed = $Ids; return $res }
    $catalog = @{}
    foreach ($a in Get-RbiApps) { $catalog[$a.id] = $a }
    Write-RbiLog "Installing $($Ids.Count) app(s) with winget" Step
    $i = 0
    foreach ($id in $Ids) {
        if (Test-RbiCancel) { break }
        $i++
        $name = if ($catalog[$id]) { $catalog[$id].name } else { $id }
        Set-RbiProgress (100.0 * ($i - 1) / $Ids.Count) "Installing $name ($i of $($Ids.Count))"
        if (-not $Force -and (Test-RbiWingetInstalled $id)) { Write-RbiLog "$name is already installed." Dim; $res.skipped += $id; continue }
        Write-RbiLog "Installing $name ($id)" Step
        $code = Invoke-RbiNative 'winget' @('install', '--id', $id, '-e', '--source', 'winget', '--silent',
            '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
        # 0x8A15002B: nothing newer to install; 0x8A150061: already installed (another installer type)
        if ($code -eq 0) { $res.installed += $id; Write-RbiLog "$name installed." Ok }
        elseif ($code -eq -1978335189 -or $code -eq -1978335135) { $res.skipped += $id; Write-RbiLog "$name is already installed." Dim }
        elseif ($code -eq 3010 -or $code -eq 1641) { $res.installed += $id; Write-RbiLog "$name installed; restart to finish." Warn }
        else { $res.failed += $id; Write-RbiLog "$name failed (winget exit $code)." Error }
    }
    Set-RbiProgress 100 'Done'
    Update-RbiProcessPath
    Write-RbiLog "Apps - installed: $($res.installed.Count), already there: $($res.skipped.Count), failed: $($res.failed.Count)." $(if ($res.failed.Count) { 'Warn' } else { 'Ok' })
    if ($res.failed.Count) { Write-RbiLog ('Failed: ' + ($res.failed -join ', ')) Warn }
    return $res
}

function Uninstall-RbiWingetApps {
    param([string[]]$Ids)
    if (-not (Test-RbiWinget)) { Write-RbiLog 'winget is missing.' Error; return }
    foreach ($id in $Ids) {
        if (Test-RbiCancel) { break }
        Write-RbiLog "Uninstalling $id" Step
        $code = Invoke-RbiNative 'winget' @('uninstall', '--id', $id, '-e', '--silent', '--accept-source-agreements', '--disable-interactivity')
        if ($code -eq 0) { Write-RbiLog "$id uninstalled." Ok } else { Write-RbiLog "$id : winget exit $code" Warn }
    }
}

function Update-RbiAllApps {
    if (-not (Install-RbiWinget)) { return }
    Write-RbiLog 'Upgrading every app winget knows about...' Step
    $code = Invoke-RbiNative 'winget' @('upgrade', '--all', '--silent', '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity', '--include-unknown')
    Write-RbiLog "winget upgrade finished (exit $code)." $(if ($code -eq 0) { 'Ok' } else { 'Warn' })
}

# ------------------------------------------------------------------ Scoop

function Get-RbiScoopShim {
    $root = if ($env:SCOOP) { $env:SCOOP } else { Join-Path $env:USERPROFILE 'scoop' }
    $shim = Join-Path $root 'shims\scoop.ps1'
    if (Test-Path $shim) { return $shim }
    return $null
}

function Install-RbiScoop {
    if (Get-RbiScoopShim) { Write-RbiLog 'Scoop is already installed.' Dim; return $true }
    Write-RbiLog 'Installing Scoop (portable command-line apps in your user folder)...' Step
    if (Test-RbiDryRun) { Write-RbiLog '[dry run] install Scoop' Dim; return $true }
    $tmp = Get-RbiTempDir
    try {
        $f = Join-Path $tmp 'install-scoop.ps1'
        Invoke-RbiDownload 'https://get.scoop.sh' $f
        $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
        # The kit runs as administrator, so Scoop needs -RunAsAdmin to agree to install.
        $code = Invoke-RbiNative $ps @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $f, '-RunAsAdmin')
        if ($code -ne 0 -or -not (Get-RbiScoopShim)) { Write-RbiLog "Scoop's installer failed (exit $code)." Error; return $false }
    } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
    Update-RbiProcessPath
    Write-RbiLog 'Scoop installed.' Ok
    return $true
}

function Install-RbiScoopApps {
    param([string[]]$Names)
    $Names = @($Names | Where-Object { $_ } | Select-Object -Unique)
    if ($Names.Count -eq 0) { return }
    if (-not (Install-RbiScoop)) { return }
    $ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    $i = 0
    foreach ($n in $Names) {
        if (Test-RbiCancel) { break }
        $i++
        Set-RbiProgress (100.0 * ($i - 1) / $Names.Count) "Scoop: $n"
        Write-RbiLog "scoop install $n" Step
        $code = Invoke-RbiNative $ps @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', "& '$(Get-RbiScoopShim)' install $n")
        if ($code -eq 0) { Write-RbiLog "$n ready." Ok } else { Write-RbiLog "$n : scoop exit $code" Warn }
    }
    Set-RbiProgress 100 'Done'
}

# ------------------------------------------------------------------ runtimes

function Find-RbiJava {
    Update-RbiProcessPath
    $cands = @()
    $j = Get-Command java -ErrorAction SilentlyContinue
    if ($j) { $cands += $j.Source }
    foreach ($root in @("$env:ProgramFiles\Eclipse Adoptium", "$env:ProgramFiles\Java", "$env:ProgramFiles\Microsoft")) {
        if (Test-Path $root) { $cands += @(Get-ChildItem $root -Recurse -Filter java.exe -ErrorAction SilentlyContinue -Depth 3 | ForEach-Object { $_.FullName }) }
    }
    foreach ($c in $cands) {
        $v = (& $c -version 2>&1 | Select-Object -First 1) -join ''
        if ($v -match 'version "(\d+)') { if ([int]$Matches[1] -ge 21) { return $c } }
    }
    return $null
}

function Find-RbiPython {
    Update-RbiProcessPath
    $py = Get-Command py -ErrorAction SilentlyContinue
    if ($py) {
        $exe = (& $py.Source -3 -c 'import sys; print(sys.executable)' 2>$null | Select-Object -First 1)
        if ($exe -and (Test-Path ([string]$exe).Trim())) { return ([string]$exe).Trim() }
    }
    foreach ($c in @(Get-Command python -All -ErrorAction SilentlyContinue)) {
        if ($c.Source -match '\\WindowsApps\\') { continue }   # the Microsoft Store alias, not a real Python
        $v = (& $c.Source -c 'import sys; print(sys.version_info[0])' 2>$null | Select-Object -First 1)
        if ([string]$v -eq '3') { return $c.Source }
    }
    return $null
}

function Test-RbiVcRedist {
    foreach ($p in @('HKLM:\SOFTWARE\Microsoft\VisualStudio\14.0\VC\Runtimes\X64', 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\VisualStudio\14.0\VC\Runtimes\x64')) {
        $v = Get-RbiRegistryValue $p 'Installed'
        if ($v.Exists -and [int]$v.Value -eq 1) { return $true }
    }
    return $false
}

function Install-RbiRuntime {
    param([ValidateSet('java21', 'python3', 'vcredist')][string]$Name)
    switch ($Name) {
        'java21' {
            if (Find-RbiJava) { return $true }
            Write-RbiLog 'Java 21 is needed; installing Eclipse Temurin 21 JRE...' Step
            [void](Install-RbiWingetApps @('EclipseAdoptium.Temurin.21.JRE'))
            return ((Test-RbiDryRun) -or [bool](Find-RbiJava))
        }
        'python3' {
            if (Find-RbiPython) { return $true }
            Write-RbiLog 'Python 3 is needed; installing Python 3.12...' Step
            [void](Install-RbiWingetApps @('Python.Python.3.12'))
            return ((Test-RbiDryRun) -or [bool](Find-RbiPython))
        }
        'vcredist' {
            if (Test-RbiVcRedist) { return $true }
            Write-RbiLog 'Installing the Visual C++ 2015-2022 runtime...' Step
            [void](Install-RbiWingetApps @('Microsoft.VCRedist.2015+.x64'))
            return ((Test-RbiDryRun) -or (Test-RbiVcRedist))
        }
    }
    return $false
}

function Get-RbiWingetInstalledIds {
    # IDs of everything winget sees installed (from its own export), or an empty list. Takes a few seconds.
    if (-not (Test-RbiWinget)) { return @() }
    $f = Join-Path ([IO.Path]::GetTempPath()) ('rbi-winget-' + [Guid]::NewGuid().ToString('N') + '.json')
    try {
        & winget export -o $f --accept-source-agreements --disable-interactivity 2>&1 | Out-Null
        if (-not (Test-Path $f)) { return @() }
        $j = Get-Content $f -Raw | ConvertFrom-Json
        return @($j.Sources | ForEach-Object { $_.Packages } | ForEach-Object { $_.PackageIdentifier } | Where-Object { $_ })
    } catch { return @() } finally { Remove-Item $f -Force -ErrorAction SilentlyContinue }
}
