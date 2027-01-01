<#
  Real winget install for CI runners: bootstraps winget through the kit if needed, installs 7-Zip, checks it,
  then installs it again to check the kit skips apps that are already there.
#>
param([string]$Bundle = (Join-Path $PSScriptRoot '..\dist\rbi-debloat.ps1'))
$ErrorActionPreference = 'Stop'
if (-not $env:CI) { throw 'tests/app-install.ps1 installs software for real; it only runs in CI.' }
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
& $ps -NoProfile -ExecutionPolicy Bypass -File $Bundle --cli --install 7zip.7zip
if ($LASTEXITCODE) { throw "install exited with $LASTEXITCODE" }
$exe = @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") | Where-Object { Test-Path $_ } | Select-Object -First 1
if (-not $exe) { throw '7z.exe not found after install' }
Write-Host "ok 7-Zip at $exe" -ForegroundColor Green
$log = Join-Path $env:TEMP 'rbi-second.txt'
& $ps -NoProfile -ExecutionPolicy Bypass -File $Bundle --cli --install 7zip.7zip *> $log
if ($LASTEXITCODE) { throw "second install exited with $LASTEXITCODE" }
if (-not (Select-String -Path $log -Pattern 'already installed' -Quiet)) { Get-Content $log; throw 'the second run did not skip the installed app' }
Write-Host 'winget install test passed: installed once, skipped the second time.' -ForegroundColor Green
