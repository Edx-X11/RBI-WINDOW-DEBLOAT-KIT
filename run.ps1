<#
  Runs RBI Window Debloat Kit from a clone or download of the repository.
  Uses dist/rbi-debloat.ps1 next to this file (rebuilding it from src/ first if src/ is newer);
  without a dist/ folder, it downloads the latest bundle from GitHub.
  Any arguments are passed on, e.g.  .\run.ps1 --cli --preset gaming
#>
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$dist = Join-Path $here 'dist\rbi-debloat.ps1'
$build = Join-Path $here 'build.ps1'
$src = Join-Path $here 'src'

if ((Test-Path $build) -and (Test-Path $src)) {
    $newest = Get-ChildItem $src -Recurse -File | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if (-not (Test-Path $dist) -or ($newest -and $newest.LastWriteTime -gt (Get-Item $dist).LastWriteTime)) {
        Write-Host 'Building dist/rbi-debloat.ps1 from src/...' -ForegroundColor Magenta
        & $build
        if ($LASTEXITCODE) { exit $LASTEXITCODE }
    }
}

if (-not (Test-Path $dist)) {
    $url = 'https://raw.githubusercontent.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/main/dist/rbi-debloat.ps1'
    Write-Host "Downloading $url" -ForegroundColor Magenta
    [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    $dist = Join-Path ([IO.Path]::GetTempPath()) 'rbi-debloat.ps1'
    $ProgressPreference = 'SilentlyContinue'
    Invoke-WebRequest -Uri $url -OutFile $dist -UseBasicParsing
}

& $dist @args
exit $LASTEXITCODE
