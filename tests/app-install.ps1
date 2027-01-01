<#
  Real winget install for CI runners: bootstraps winget through the kit if needed, installs Neovim (not on the runner image), checks it,
  then installs it again to check the kit skips apps that are already there.
#>
param([string]$Bundle = (Join-Path $PSScriptRoot '..\dist\rbi-debloat.ps1'))
$ErrorActionPreference = 'Stop'
if (-not $env:CI) { throw 'tests/app-install.ps1 installs software for real; it only runs in CI.' }
$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
$id = 'Neovim.Neovim'
if (winget list --id $id -e --accept-source-agreements 2>$null | Select-String -SimpleMatch $id -Quiet) { throw "$id is already on the runner; pick another app for this test" }
& $ps -NoProfile -ExecutionPolicy Bypass -File $Bundle --cli --install $id
if ($LASTEXITCODE) { throw "install exited with $LASTEXITCODE" }
if (-not (winget list --id $id -e --accept-source-agreements 2>$null | Select-String -SimpleMatch $id -Quiet)) { throw "$id is not installed after the kit ran" }
Write-Host "ok $id installed" -ForegroundColor Green
$log = Join-Path $env:TEMP 'rbi-second.txt'
& $ps -NoProfile -ExecutionPolicy Bypass -File $Bundle --cli --install $id *> $log
if ($LASTEXITCODE) { throw "second install exited with $LASTEXITCODE" }
if (-not (Select-String -Path $log -Pattern 'already installed' -Quiet)) { Get-Content $log; throw 'the second run did not skip the installed app' }
Write-Host 'winget install test passed: installed once, skipped the second time.' -ForegroundColor Green
