# RBI Window Debloat Kit - installs the Edx-X11 tools from their GitHub Releases.
# Order of preference for each tool:
#   1. the project's own Windows installer script, where it has one (rbi, RBIScript, Gromfetch, EDX-HEALTH),
#      so the tool installs and updates exactly the way its README describes;
#   2. a release asset matching the tool's patterns in src/data/edx-tools.json (msi, setup exe, portable zip,
#      jar or Python wheel), checked against the release's SHA256SUMS or GitHub's asset digest;
#   3. if no release has a Windows build yet, the source archive, unpacked for building by hand.
# Command-line shims go in %LOCALAPPDATA%\EDX-Tools\bin, which is added to your user PATH.

function Get-RbiEdxTools { return @((Get-RbiData 'edx-tools').tools) }

function Get-RbiEdxTool {
    param([string]$Id)
    return (Get-RbiEdxTools | Where-Object { $_.id -eq $Id } | Select-Object -First 1)
}

function Get-RbiEdxItems {
    # One selectable item per tool and variant: "<id>:app" (desktop app) or "<id>:cli" (terminal commands).
    $items = @()
    foreach ($t in Get-RbiEdxTools) {
        $variants = @($t.assets | ForEach-Object { $_.variant } | Select-Object -Unique)
        if ((Get-RbiProp $t 'installer') -and $variants -notcontains 'cli') { $variants += 'cli' }
        foreach ($v in $variants) {
            $label = $t.name
            if ($variants.Count -gt 1) { $label += $(if ($v -eq 'cli') { ' (terminal)' } else { ' (desktop app)' }) }
            $items += [pscustomobject]@{ Key = "$($t.id):$v"; Tool = $t; Variant = $v; Label = $label; Group = $(if ($v -eq 'cli') { 'cli' } else { 'desktop' }) }
        }
    }
    return $items
}

function Get-RbiEdxPresetKeys {
    param([ValidateSet('full', 'cli', 'desktop')][string]$Preset)
    $items = Get-RbiEdxItems
    switch ($Preset) {
        'full'    { return @($items | ForEach-Object { $_.Key }) }
        'cli'     { return @($items | Where-Object { $_.Group -eq 'cli' } | ForEach-Object { $_.Key }) }
        'desktop' { return @($items | Where-Object { $_.Group -eq 'desktop' } | ForEach-Object { $_.Key }) }
    }
}

# ------------------------------------------------------------------ GitHub releases

function Invoke-RbiGitHubApi {
    param([string]$Path)
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    return Invoke-RestMethod -Uri ("https://api.github.com/" + $Path.TrimStart('/')) -Headers (Get-RbiWebHeaders) -UseBasicParsing -ErrorAction Stop
}

function Find-RbiReleaseAsset {
    # Latest release first; if it has no matching asset (or there is no "latest"), look back through recent releases,
    # pre-releases included, for the newest one that does.
    param([string]$Repo, [object[]]$Assets)
    $owner = (Get-RbiData 'edx-tools').owner
    $releases = @()
    try { $releases += Invoke-RbiGitHubApi "repos/$owner/$Repo/releases/latest" } catch { }
    try { $releases += @(Invoke-RbiGitHubApi "repos/$owner/$Repo/releases?per_page=20") } catch {
        if ($releases.Count -eq 0) { Write-RbiLog "Couldn't read $Repo's releases: $($_.Exception.Message)" Warn }
    }
    foreach ($rel in $releases) {
        if (-not $rel -or $rel.draft) { continue }
        foreach ($a in $Assets) {
            $hit = @($rel.assets | Where-Object { $_.name -like $a.pattern }) | Select-Object -First 1
            if ($hit) { return [pscustomobject]@{ Release = $rel; Asset = $hit; Spec = $a } }
        }
    }
    return $null
}

function Test-RbiAssetHash {
    # 'verified' when SHA256SUMS (or <asset>.sha256, or GitHub's digest) matches; throws on a mismatch.
    param([string]$File, $Release, $Asset)
    $actual = (Get-FileHash -Algorithm SHA256 -Path $File).Hash.ToLowerInvariant()
    $expected = $null
    foreach ($n in @('SHA256SUMS', 'SHA256SUMS.txt', "$($Asset.name).sha256")) {
        $s = @($Release.assets | Where-Object { $_.name -eq $n }) | Select-Object -First 1
        if (-not $s) { continue }
        $tmp = [IO.Path]::GetTempFileName()
        try {
            Invoke-RbiDownload $s.browser_download_url $tmp
            foreach ($line in Get-Content $tmp) {
                $parts = $line.Trim() -split '\s+', 2
                if ($parts.Count -eq 1 -and $n -like '*.sha256' -and $parts[0] -match '^[0-9a-fA-F]{64}$') { $expected = $parts[0].ToLowerInvariant(); break }
                if ($parts.Count -eq 2 -and ($parts[1].TrimStart('*').Trim() -eq $Asset.name -or ($n -like '*.sha256' -and $parts[0] -match '^[0-9a-fA-F]{64}$'))) { $expected = $parts[0].ToLowerInvariant(); break }
            }
        } finally { Remove-Item $tmp -Force -ErrorAction SilentlyContinue }
        if ($expected) { break }
    }
    if (-not $expected) {
        $d = Get-RbiProp $Asset 'digest'
        if ($d -and ([string]$d) -match '^sha256:([0-9a-fA-F]{64})$') { $expected = $Matches[1].ToLowerInvariant() }
    }
    if (-not $expected) { return 'unverified' }
    if ($expected -ne $actual) { throw "SHA-256 mismatch for $($Asset.name): expected $expected, got $actual. The download was damaged or changed; nothing was installed." }
    return 'verified'
}

# ------------------------------------------------------------------ install helpers

function New-RbiShim {
    param([string]$Name, [string]$Body)
    $bin = $global:RbiCtx.ToolsBin
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] create $bin\$Name.cmd" Dim; return }
    if (-not (Test-Path $bin)) { New-Item -ItemType Directory -Force -Path $bin | Out-Null }
    $f = Join-Path $bin "$Name.cmd"
    [IO.File]::WriteAllText($f, "@echo off`r`n" + $Body + "`r`n", (New-Object System.Text.ASCIIEncoding))
    Write-RbiLog "Command: $Name" Dim
}

function New-RbiStartMenuShortcut {
    param([string]$Name, [string]$Target, [string]$Arguments = '', [string]$WorkingDirectory = '', [string]$Icon = '')
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] Start menu shortcut $Name" Dim; return }
    $dir = Join-Path ([Environment]::GetFolderPath('Programs')) 'EDX Tools'
    if (-not (Test-Path $dir)) { New-Item -ItemType Directory -Force -Path $dir | Out-Null }
    $ws = New-Object -ComObject WScript.Shell
    $lnk = $ws.CreateShortcut((Join-Path $dir "$Name.lnk"))
    $lnk.TargetPath = $Target
    $lnk.Arguments = $Arguments
    if ($WorkingDirectory) { $lnk.WorkingDirectory = $WorkingDirectory }
    if ($Icon) { $lnk.IconLocation = $Icon }
    $lnk.Save()
    Write-RbiLog "Start menu: EDX Tools\$Name" Dim
}

function Set-RbiInstalledRecord {
    param([string]$Key, [hashtable]$Record)
    if (Test-RbiDryRun) { return }
    $f = Join-Path $global:RbiCtx.ToolsRoot 'installed.json'
    if (-not (Test-Path $global:RbiCtx.ToolsRoot)) { New-Item -ItemType Directory -Force -Path $global:RbiCtx.ToolsRoot | Out-Null }
    $all = @{}
    if (Test-Path $f) { try { $all = ConvertTo-RbiHashtable (Get-Content $f -Raw | ConvertFrom-Json) } catch { } }
    if ($null -eq $Record) { $all.Remove($Key) } else { $all[$Key] = $Record }
    ($all | ConvertTo-Json -Depth 6) | Set-Content -Path $f -Encoding UTF8
}

function Get-RbiInstalledRecords {
    $f = Join-Path $global:RbiCtx.ToolsRoot 'installed.json'
    if (Test-Path $f) { try { return (ConvertTo-RbiHashtable (Get-Content $f -Raw | ConvertFrom-Json)) } catch { } }
    return @{}
}

function Install-RbiReleaseFile {
    # Installs one downloaded asset by its type. Returns a short description of what was done.
    param($Tool, $Spec, [string]$File)
    $apps = Join-Path $global:RbiCtx.ToolsApps $Tool.id
    $type = $Spec.type
    switch ($type) {
        'msi' {
            $code = Invoke-RbiProcess 'msiexec.exe' @('/i', "`"$File`"", '/qn', '/norestart')
            if ($code -notin @(0, 3010, 1641)) { throw "msiexec exited with $code" }
            return 'installed with its .msi (find it in Settings > Apps)'
        }
        'inno' {
            $code = Invoke-RbiProcess $File @('/VERYSILENT', '/SUPPRESSMSGBOXES', '/NORESTART', '/SP-')
            if ($code -ne 0) { throw "setup exited with $code" }
            return 'installed with its setup (find it in Settings > Apps)'
        }
        'nsis' {
            $code = Invoke-RbiProcess $File @('/S')
            if ($code -ne 0) { throw "setup exited with $code" }
            return 'installed with its setup (find it in Settings > Apps)'
        }
        'zip' {
            if (Test-RbiDryRun) { Write-RbiLog "[dry run] unpack into $apps" Dim; return 'portable' }
            if (Test-Path $apps) { Remove-Item $apps -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $apps | Out-Null
            Expand-Archive -Path $File -DestinationPath $apps -Force
            $exe = Get-ChildItem $apps -Recurse -Filter $Spec.exe -ErrorAction SilentlyContinue | Select-Object -First 1
            if (-not $exe) { $exe = Get-ChildItem $apps -Recurse -Filter '*.exe' | Select-Object -First 1 }
            if (-not $exe) { throw "no .exe inside $($Spec.pattern)" }
            New-RbiStartMenuShortcut -Name $Tool.name -Target $exe.FullName -WorkingDirectory $exe.DirectoryName
            New-RbiShim -Name $Tool.id -Body ("start `"`" `"" + $exe.FullName + "`" %*")
            return "portable, in $apps"
        }
        'jar' {
            $java = Find-RbiJava
            $jarName = if ($Spec.pattern -notmatch '\*') { $Spec.pattern } else { $Tool.id + '.jar' }
            $jar = Join-Path $apps $jarName
            if (Test-RbiDryRun) { Write-RbiLog "[dry run] copy to $jar" Dim }
            else {
                if (-not (Test-Path $apps)) { New-Item -ItemType Directory -Force -Path $apps | Out-Null }
                Copy-Item $File $jar -Force
            }
            $shim = Get-RbiProp $Spec 'shim' $Tool.id
            New-RbiShim -Name $shim -Body ('java -jar "%~dp0..\apps\' + $Tool.id + '\' + $jarName + '" %*')
            if (Get-RbiProp $Spec 'gui') {
                $javaw = if ($java) { Join-Path (Split-Path $java) 'javaw.exe' } else { 'javaw.exe' }
                New-RbiStartMenuShortcut -Name $Tool.name -Target $javaw -Arguments ('-jar "' + $jar + '"') -WorkingDirectory $apps
            }
            return "jar, run with '$shim'"
        }
        'exe' {
            $shim = Get-RbiProp $Spec 'shim' $Tool.id
            if ($Spec.variant -eq 'cli') {
                $dest = Join-Path $global:RbiCtx.ToolsBin "$shim.exe"
                if (Test-RbiDryRun) { Write-RbiLog "[dry run] copy to $dest" Dim }
                else {
                    if (-not (Test-Path $global:RbiCtx.ToolsBin)) { New-Item -ItemType Directory -Force -Path $global:RbiCtx.ToolsBin | Out-Null }
                    Copy-Item $File $dest -Force
                }
                return "command '$shim'"
            }
            $dest = Join-Path $apps ([IO.Path]::GetFileName($File))
            if (-not (Test-RbiDryRun)) {
                if (-not (Test-Path $apps)) { New-Item -ItemType Directory -Force -Path $apps | Out-Null }
                Copy-Item $File $dest -Force
            }
            New-RbiStartMenuShortcut -Name $Tool.name -Target $dest -WorkingDirectory $apps
            New-RbiShim -Name $shim -Body ("start `"`" `"" + $dest + "`" %*")
            return "portable, in $apps"
        }
        'wheel' {
            $py = Find-RbiPython
            if (-not $py -and -not (Test-RbiDryRun)) { throw 'Python 3 is missing' }
            $venv = Join-Path $apps 'venv'
            if (Test-RbiDryRun) { Write-RbiLog "[dry run] venv $venv, pip install $([IO.Path]::GetFileName($File))" Dim }
            else {
                if (-not (Test-Path (Join-Path $venv 'Scripts\python.exe'))) {
                    if (-not (Test-Path $apps)) { New-Item -ItemType Directory -Force -Path $apps | Out-Null }
                    $c = Invoke-RbiNative $py @('-m', 'venv', $venv)
                    if ($c -ne 0) { throw "python -m venv exited with $c" }
                }
                # pip wants the wheel's real file name, which the temp download keeps
                $c = Invoke-RbiNative (Join-Path $venv 'Scripts\python.exe') @('-m', 'pip', 'install', '--upgrade', '--disable-pip-version-check', '--quiet', $File)
                if ($c -ne 0) { throw "pip exited with $c" }
            }
            foreach ($cmd in @($Spec.commands)) {
                New-RbiShim -Name $cmd -Body ('"%~dp0..\apps\' + $Tool.id + '\venv\Scripts\' + $cmd + '.exe" %*')
            }
            return ("Python app in its own venv, run with '" + (@($Spec.commands) -join "', '") + "'")
        }
        'theme' {
            if (Test-RbiDryRun) { Write-RbiLog "[dry run] unpack the theme pack into $apps and apply it" Dim; return 'theme' }
            if (Test-Path $apps) { Remove-Item $apps -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $apps | Out-Null
            Expand-Archive -Path $File -DestinationPath $apps -Force
            Install-RbiRoseTheme -Root $apps
            return "theme pack in $apps"
        }
    }
    throw "unknown asset type '$type'"
}

function Install-RbiRoseTheme {
    # Windows Terminal (as a JSON fragment, so settings.json is never rewritten), VS Code / VSCodium and Discord mods.
    param([string]$Root, [string]$Vsix)
    $frag = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\EDX-Rose'
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] Windows Terminal fragment in $frag" Dim }
    else {
        New-Item -ItemType Directory -Force -Path $frag | Out-Null
        $json = @{ schemes = @(Get-RbiWindowsTerminalSchemes) } | ConvertTo-Json -Depth 4
        [IO.File]::WriteAllText((Join-Path $frag 'edx-rose.json'), $json, (New-Object System.Text.UTF8Encoding($false)))
        Write-RbiLog "Windows Terminal: 'E_DX Rose' and 'E_DX Rose Dawn' schemes added (Settings > Profiles > Appearance > Color scheme)." Ok
    }
    if ($Vsix -and (Test-Path $Vsix)) {
        foreach ($editor in @('code', 'codium')) {
            $c = Get-Command "$editor.cmd" -ErrorAction SilentlyContinue
            if (-not $c) { $c = Get-Command $editor -ErrorAction SilentlyContinue }
            if ($c) {
                $code = Invoke-RbiNative $c.Source @('--install-extension', $Vsix, '--force')
                if ($code -eq 0) { Write-RbiLog "$editor : E_DX Rose installed (Ctrl+K Ctrl+T to pick it)." Ok }
            }
        }
    }
    if ($Root -and (Test-Path $Root)) {
        $css = @(Get-ChildItem $Root -Recurse -Include 'EDX-Rose.theme.css', 'EDX-Rose-Dawn.theme.css' -ErrorAction SilentlyContinue)
        foreach ($d in @("$env:APPDATA\Vencord\themes", "$env:APPDATA\vesktop\themes", "$env:APPDATA\BetterDiscord\themes")) {
            if ($css.Count -and (Test-Path (Split-Path $d))) {
                if (Test-RbiDryRun) { Write-RbiLog "[dry run] copy Discord themes to $d" Dim; continue }
                New-Item -ItemType Directory -Force -Path $d | Out-Null
                foreach ($f in $css) { Copy-Item $f.FullName $d -Force }
                Write-RbiLog "Discord: themes copied to $d (turn them on in the mod's Themes settings)." Ok
            }
        }
    }
}

function Install-RbiSourceFallback {
    param($Tool)
    $owner = (Get-RbiData 'edx-tools').owner
    $dest = Join-Path (Join-Path $global:RbiCtx.ToolsApps $Tool.id) 'source'
    $site = Get-RbiProp $Tool 'site' "https://github.com/$owner/$($Tool.repo)"
    Write-RbiLog "$($Tool.name) has no Windows build in its releases yet." Warn
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] download the source into $dest" Dim; return 'source' }
    try {
        $repo = Invoke-RbiGitHubApi "repos/$owner/$($Tool.repo)"
        $zipUrl = "https://github.com/$owner/$($Tool.repo)/archive/refs/heads/$($repo.default_branch).zip"
        $tmp = Get-RbiTempDir
        try {
            Invoke-RbiDownload $zipUrl (Join-Path $tmp 'src.zip')
            if (Test-Path $dest) { Remove-Item $dest -Recurse -Force }
            New-Item -ItemType Directory -Force -Path $dest | Out-Null
            Expand-Archive (Join-Path $tmp 'src.zip') $dest -Force
        } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
        Write-RbiLog "Source saved in $dest; its README explains how to build it. Project page: $site" Warn
        return 'source'
    } catch {
        Write-RbiLog "Couldn't download the source either: $($_.Exception.Message). Project page: $site" Error
        return $null
    }
}

function Install-RbiEdxTool {
    param([Parameter(Mandatory)][string]$Key)
    $id, $variant = $Key -split ':', 2
    if (-not $variant) { $variant = 'app' }
    $t = Get-RbiEdxTool $id
    if (-not $t) { Write-RbiLog "Unknown EDX tool '$id'." Warn; return $false }
    Write-RbiLog "$($t.name) ($variant)" Step

    $runtimes = @(Get-RbiProp $t 'runtimes' @())
    if ($runtimes.Count -eq 0 -and (Get-RbiProp $t 'runtime')) { $runtimes = @($t.runtime) }

    # 1. the project's own installer
    $own = Get-RbiProp $t 'installer'
    if ($own -and $variant -eq 'cli') {
        foreach ($r in $runtimes) { if (-not (Install-RbiRuntime $r)) { Write-RbiLog "$r couldn't be installed; $($t.name) may not run." Warn } }
        Write-RbiLog "Using $($t.name)'s own installer" Dim
        try {
            $code = Invoke-RbiRemoteScript -Uri $own.url -ArgumentList @($own.args)
            if ($code -eq 0) {
                Set-RbiInstalledRecord $Key @{ name = $t.name; method = 'own installer'; source = $own.url; date = (Get-Date).ToString('s') }
                Write-RbiLog "$($t.name) installed." Ok
                return $true
            }
            Write-RbiLog "$($t.name)'s installer exited with $code; trying its release files directly." Warn
        } catch { Write-RbiLog "$($t.name)'s installer failed: $($_.Exception.Message); trying its release files directly." Warn }
    }

    # 2. a release asset
    $specs = @($t.assets | Where-Object { $_.variant -eq $variant -and -not (Get-RbiProp $_ 'optional') })
    if ($specs.Count -eq 0) {
        if ($own) { Write-RbiLog "$($t.name) only installs through its own installer, which failed." Error; return $false }
        Write-RbiLog "$($t.name) has no $variant build." Warn; return $false
    }
    $hit = Find-RbiReleaseAsset -Repo $t.repo -Assets $specs
    if (-not $hit) { return [bool](Install-RbiSourceFallback $t) }
    $assetRuntime = Get-RbiProp $hit.Spec 'runtime'
    foreach ($r in @($runtimes + $assetRuntime | Where-Object { $_ } | Select-Object -Unique)) {
        if (($r -eq 'java21') -and $hit.Spec.type -ne 'jar' -and -not $assetRuntime) { continue }   # msi/zip builds bundle their Java
        if (-not (Install-RbiRuntime $r)) { Write-RbiLog "$r couldn't be installed; $($t.name) may not run." Warn }
    }
    $ver = [string]$hit.Release.tag_name
    Write-RbiLog "Release $ver : $($hit.Asset.name)" Dim
    if (Test-RbiDryRun) {
        Write-RbiLog "[dry run] download $($hit.Asset.browser_download_url)" Dim
        [void](Install-RbiReleaseFile -Tool $t -Spec $hit.Spec -File (Join-Path $env:TEMP $hit.Asset.name))
        return $true
    }
    $tmp = Get-RbiTempDir
    try {
        $file = Join-Path $tmp $hit.Asset.name
        Invoke-RbiDownload $hit.Asset.browser_download_url $file
        $check = Test-RbiAssetHash -File $file -Release $hit.Release -Asset $hit.Asset
        if ($check -eq 'verified') { Write-RbiLog 'SHA-256 verified.' Dim }
        else { Write-RbiLog "This release publishes no checksum for $($hit.Asset.name); installed unverified." Warn }
        $how = Install-RbiReleaseFile -Tool $t -Spec $hit.Spec -File $file
        if (Get-RbiProp $t 'theme') {
            $vs = @($t.assets | Where-Object { $_.type -eq 'vsix' }) | Select-Object -First 1
            if ($vs) {
                $v = @($hit.Release.assets | Where-Object { $_.name -like $vs.pattern }) | Select-Object -First 1
                if ($v) {
                    try {
                        $vf = Join-Path $tmp $v.name
                        Invoke-RbiDownload $v.browser_download_url $vf
                        [void](Test-RbiAssetHash -File $vf -Release $hit.Release -Asset $v)
                        Install-RbiRoseTheme -Vsix $vf
                    } catch { Write-RbiLog "VS Code theme skipped: $($_.Exception.Message)" Warn }
                }
            }
        }
        Set-RbiInstalledRecord $Key @{ name = $t.name; version = $ver; asset = $hit.Asset.name; method = $how; date = (Get-Date).ToString('s') }
        Write-RbiLog "$($t.name) $ver : $how." Ok
        return $true
    } catch {
        Write-RbiLog "$($t.name) failed: $($_.Exception.Message)" Error
        return $false
    } finally { Remove-Item $tmp -Recurse -Force -ErrorAction SilentlyContinue }
}

function Install-RbiEdxSelection {
    param([string[]]$Keys)
    $Keys = @($Keys | Where-Object { $_ } | Select-Object -Unique)
    $res = @{ installed = @(); failed = @() }
    if ($Keys.Count -eq 0) { Write-RbiLog 'No EDX tools selected.' Warn; return $res }
    Write-RbiLog "Installing $($Keys.Count) EDX / RBI item(s) from github.com/Edx-X11" Step
    if (-not (Test-RbiDryRun)) { foreach ($d in @($global:RbiCtx.ToolsRoot, $global:RbiCtx.ToolsBin, $global:RbiCtx.ToolsApps)) { if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null } } }
    Add-RbiUserPath $global:RbiCtx.ToolsBin
    $i = 0
    foreach ($k in $Keys) {
        if (Test-RbiCancel) { break }
        $i++
        Set-RbiProgress (100.0 * ($i - 1) / $Keys.Count) "EDX tools: $i of $($Keys.Count)"
        if (Install-RbiEdxTool -Key $k) { $res.installed += $k } else { $res.failed += $k }
    }
    Set-RbiProgress 100 'Done'
    Write-RbiLog "EDX tools - done: $($res.installed.Count), failed: $($res.failed.Count)." $(if ($res.failed.Count) { 'Warn' } else { 'Ok' })
    return $res
}

function Remove-RbiEdxTool {
    # Removes what the kit itself put down (portable apps, jars, venvs, shims, shortcuts).
    # Tools installed by an .msi or setup are uninstalled from Settings > Apps like any other app.
    param([string]$Key)
    $id = ($Key -split ':', 2)[0]
    $t = Get-RbiEdxTool $id
    $rec = (Get-RbiInstalledRecords)[$Key]
    if ($rec -and ([string]$rec.method) -match 'Settings > Apps') {
        Write-RbiLog "$($t.name) was installed with its own installer: uninstall it from Settings > Apps." Warn
        return
    }
    if ($rec -and $rec.method -eq 'own installer') {
        Write-RbiLog "$($t.name) was installed by its own installer script; see its README to remove it." Warn
        return
    }
    $apps = Join-Path $global:RbiCtx.ToolsApps $id
    if (Test-RbiDryRun) { Write-RbiLog "[dry run] remove $apps and its commands" Dim; return }
    if (Test-Path $apps) { Remove-Item $apps -Recurse -Force -ErrorAction SilentlyContinue }
    $names = @($id) + @($t.assets | ForEach-Object { Get-RbiProp $_ 'shim' } | Where-Object { $_ }) + @($t.assets | ForEach-Object { @(Get-RbiProp $_ 'commands' @()) })
    foreach ($n in $names | Select-Object -Unique) {
        foreach ($ext in '.cmd', '.exe') { Remove-Item (Join-Path $global:RbiCtx.ToolsBin ($n + $ext)) -Force -ErrorAction SilentlyContinue }
    }
    Remove-Item (Join-Path (Join-Path ([Environment]::GetFolderPath('Programs')) 'EDX Tools') "$($t.name).lnk") -Force -ErrorAction SilentlyContinue
    Set-RbiInstalledRecord $Key $null
    Write-RbiLog "$($t.name) removed." Ok
}

function Update-RbiEdxTools {
    # Reinstalls installed EDX tools whose latest release is newer than the installed one. Tools installed by their
    # own installer script are run again (those scripts update in place). Returns keys updated.
    $rec = Get-RbiInstalledRecords
    if (-not $rec.Count) { Write-RbiLog 'No EDX tools installed by this kit yet.' Ok; return @() }
    Write-RbiLog "Checking $($rec.Count) installed EDX item(s) for updates" Step
    $todo = @()
    foreach ($k in ($rec.Keys | Sort-Object)) {
        $r = $rec[$k]
        $id, $variant = $k -split ':', 2
        $t = Get-RbiEdxTool $id
        if (-not $t) { continue }
        if ($r.method -eq 'own installer') { $todo += $k; Write-RbiLog "$($t.name): re-running its installer to update" Dim; continue }
        $specs = @($t.assets | Where-Object { $_.variant -eq $variant -and -not (Get-RbiProp $_ 'optional') })
        $hit = Find-RbiReleaseAsset -Repo $t.repo -Assets $specs
        if (-not $hit) { continue }
        $latest = [string]$hit.Release.tag_name
        if ($latest -ne [string]$r.version) { $todo += $k; Write-RbiLog "$($t.name): $($r.version) -> $latest" Dim }
        else { Write-RbiLog "$($t.name) $latest is up to date." Dim }
    }
    if (-not $todo.Count) { Write-RbiLog 'Every EDX tool is up to date.' Ok; return @() }
    $res = Install-RbiEdxSelection -Keys $todo
    return @($res.installed)
}
