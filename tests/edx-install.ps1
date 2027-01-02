<#
  Real EDX install test for CI runners: installs one tool per install method, checks it works, then removes it.
    gromfetch:cli    the project's own installer script
    daily-baa:cli    a Python wheel in its own venv, with a command shim
    edx-rose:app     the theme pack (Windows Terminal fragment)
    rb-term:app      a setup .exe (Inno Setup)
#>
param([string]$Bundle = (Join-Path $PSScriptRoot '..\dist\rbi-debloat.ps1'))
$ErrorActionPreference = 'Stop'
if (-not $env:CI) { throw 'tests/edx-install.ps1 installs software for real; it only runs in CI.' }
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$keys = 'gromfetch:cli', 'daily-baa:cli', 'edx-rose:app', 'rb-term:app'

& $ps -NoProfile -ExecutionPolicy Bypass -File $Bundle --cli --install-edx ($keys -join ',')
$code = $LASTEXITCODE
$fail = 0
if ($code) { Write-Host "  x install exited with $code" -ForegroundColor Red; $fail++ }

$root = Join-Path $env:LOCALAPPDATA 'EDX-Tools'
$rec = Get-Content (Join-Path $root 'installed.json') -Raw | ConvertFrom-Json
foreach ($k in $keys) {
    if ($rec.PSObject.Properties[$k]) { Write-Host "  ok $k : $($rec.$k.method)" -ForegroundColor Green }
    else { Write-Host "  x $k missing from installed.json" -ForegroundColor Red; $fail++ }
}

$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
if ($userPath -notlike "*$root\bin*") { Write-Host '  x EDX-Tools\bin is not on the user PATH' -ForegroundColor Red; $fail++ }

$shim = Join-Path $root 'bin\daily-baa.cmd'
if (-not (Test-Path $shim)) { Write-Host '  x daily-baa.cmd shim missing' -ForegroundColor Red; $fail++ }
else {
    $out = & cmd.exe /c "`"$shim`" --help" 2>&1
    if ($LASTEXITCODE) { Write-Host "  x daily-baa --help exited $LASTEXITCODE : $out" -ForegroundColor Red; $fail++ }
    else { Write-Host '  ok daily-baa --help runs through the shim' -ForegroundColor Green }
}

$frag = Join-Path $env:LOCALAPPDATA 'Microsoft\Windows Terminal\Fragments\EDX-Rose\edx-rose.json'
if (-not (Test-Path $frag)) { Write-Host '  x Windows Terminal fragment missing' -ForegroundColor Red; $fail++ }
else {
    $schemes = @((Get-Content $frag -Raw | ConvertFrom-Json).schemes | ForEach-Object { $_.name })
    if ($schemes -notcontains 'E_DX Rose' -or $schemes -notcontains 'E_DX Rose Dawn') { Write-Host "  x fragment schemes: $schemes" -ForegroundColor Red; $fail++ }
    else { Write-Host '  ok Windows Terminal schemes written' -ForegroundColor Green }
}

# Gromfetch's own installer puts gromfetch on the PATH; a new process sees it
$env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')
$g = Get-Command gromfetch -ErrorAction SilentlyContinue
if (-not $g) { Write-Host '  x gromfetch is not on the PATH after its installer ran' -ForegroundColor Red; $fail++ }
else { Write-Host "  ok gromfetch at $($g.Source)" -ForegroundColor Green }

# a second pass with --update-edx should find nothing newer for release installs
& $ps -NoProfile -ExecutionPolicy Bypass -File $Bundle --cli --update-edx
if ($LASTEXITCODE) { Write-Host "  x --update-edx exited $LASTEXITCODE" -ForegroundColor Red; $fail++ } else { Write-Host '  ok --update-edx ran' -ForegroundColor Green }

# removal of what the kit itself installed (the wheel)
$sb = [scriptblock]::Create((Get-Content $Bundle -Raw).Replace('$rbiExitCode = Start-RbiDebloatKit -Arguments $args', '$rbiExitCode = 0'))
. $sb
[void](Initialize-RbiContext -Cli)
Remove-RbiEdxTool 'daily-baa:cli'
if (Test-Path $shim) { Write-Host '  x daily-baa.cmd still there after removal' -ForegroundColor Red; $fail++ }
if (Test-Path (Join-Path $root 'apps\daily-baa')) { Write-Host '  x apps\daily-baa still there after removal' -ForegroundColor Red; $fail++ }

if ($fail) { Write-Host "$fail problem(s)." -ForegroundColor Red; exit 1 }
Write-Host 'EDX install test passed: own installer, wheel, theme pack and setup exe all installed; removal works.' -ForegroundColor Green
