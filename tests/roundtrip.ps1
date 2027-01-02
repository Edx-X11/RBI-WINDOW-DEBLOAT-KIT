<#
  Real apply-and-undo test, for a throwaway Windows machine (the GitHub Actions runner). Never run it on your own PC.
  1. reads the original registry values and service start types every chosen tweak touches;
  2. applies the tweaks for real with dist/rbi-debloat.ps1;
  3. checks each value is now what the tweak says;
  4. runs --undo-all and checks every value and service is back exactly as it was (or gone, if it didn't exist).
#>
param([string]$Bundle = (Join-Path $PSScriptRoot '..\dist\rbi-debloat.ps1'))
$ErrorActionPreference = 'Stop'
if (-not $env:CI) { throw 'tests/roundtrip.ps1 changes Windows settings for real; it only runs in CI (set CI=true to force).' }

$data = Get-Content (Join-Path $PSScriptRoot '..\src\data\tweaks.json') -Raw | ConvertFrom-Json
$build = [int](Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuildNumber
# Registry and service tweaks only: Appx packages and OneDrive aren't on Windows Server runners.
$tweaks = @($data.tweaks | Where-Object { -not $_.appx -and -not $_.handler -and ($_.os -ne '11' -or $build -ge 22000) })
$ids = @($tweaks | ForEach-Object { $_.id })
Write-Host "Round-trip over $($ids.Count) tweaks" -ForegroundColor Magenta

function Read-Value([string]$Path, [string]$Name) {
    $m = [regex]::Match($Path, '^(HKLM|HKCU):\\(.*)$')
    $hive = if ($m.Groups[1].Value -eq 'HKLM') { [Microsoft.Win32.RegistryHive]::LocalMachine } else { [Microsoft.Win32.RegistryHive]::CurrentUser }
    $k = [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, [Microsoft.Win32.RegistryView]::Registry64).OpenSubKey($m.Groups[2].Value)
    if (-not $k) { return @{ Key = $false; Exists = $false } }
    $vn = if ($Name -eq '(Default)') { '' } else { $Name }
    try {
        if ($k.GetValueNames() -notcontains $vn) { return @{ Key = $true; Exists = $false } }
        return @{ Key = $true; Exists = $true; Value = $k.GetValue($vn, $null, 'DoNotExpandEnvironmentNames') }
    } finally { $k.Close() }
}
function Read-Start([string]$Name) {
    $v = Read-Value "HKLM:\SYSTEM\CurrentControlSet\Services\$Name" 'Start'
    if ($v.Exists) { return [int]$v.Value } else { return $null }
}
function Norm($v) { if ($v -is [int] -or $v -is [long]) { return [uint32]([int64]$v -band 0xFFFFFFFFL) }; return [string]$v }

$before = @{}
foreach ($t in $tweaks) {
    foreach ($r in @($t.registry)) { if ($r) { $before["$($r.path)|$($r.name)"] = Read-Value $r.path $r.name } }
    foreach ($s in @($t.services)) { if ($s) { $before["svc|$($s.name)"] = Read-Start $s.name } }
}

$ps = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
& $ps -NoProfile -ExecutionPolicy Bypass -File $Bundle --cli --tweaks ($ids -join ',') --no-restore-point --no-explorer-restart
if ($LASTEXITCODE) { throw "apply exited with $LASTEXITCODE" }

$fail = 0
foreach ($t in $tweaks) {
    foreach ($r in @($t.registry)) {
        if (-not $r) { continue }
        $now = Read-Value $r.path $r.name
        if (-not $now.Exists -or (Norm $now.Value) -ne (Norm $r.value)) { Write-Host "  x after apply: $($t.id) $($r.path)\$($r.name) = $($now.Value), wanted $($r.value)" -ForegroundColor Red; $fail++ }
    }
    foreach ($s in @($t.services)) {
        if (-not $s -or $null -eq $before["svc|$($s.name)"]) { continue }
        $want = @{ Automatic = 2; Manual = 3; Disabled = 4 }[$s.startup]
        $now = Read-Start $s.name
        if ($now -ne $want) { Write-Host "  x after apply: service $($s.name) start $now, wanted $want" -ForegroundColor Red; $fail++ }
    }
}
if (-not (Test-Path "$env:LOCALAPPDATA\RBI-Debloat-Kit\backups\state.json")) { Write-Host '  x no backups\state.json' -ForegroundColor Red; $fail++ }
if (-not @(Get-ChildItem "$env:LOCALAPPDATA\RBI-Debloat-Kit\backups" -Recurse -Filter *.reg).Count) { Write-Host '  x no .reg exports' -ForegroundColor Red; $fail++ }

# simulate a Windows update putting one value back, then check --status notices and --reapply fixes it
$k = [Microsoft.Win32.RegistryKey]::OpenBaseKey('CurrentUser', 'Registry64').OpenSubKey('Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo', $true)
$k.SetValue('Enabled', 1, 'DWord'); $k.Close()
$st = & $ps -NoProfile -ExecutionPolicy Bypass -File $Bundle --status | Out-String
if ($st -notmatch 'drifted\s+advertising-id') { Write-Host "  x --status did not flag advertising-id as reset" -ForegroundColor Red; $fail++ }
& $ps -NoProfile -ExecutionPolicy Bypass -File $Bundle --cli --reapply --no-restore-point --no-explorer-restart
if ((Read-Value 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled').Value -ne 0) { Write-Host '  x --reapply did not set advertising-id again' -ForegroundColor Red; $fail++ }
else { Write-Host '  ok reset detected and re-applied' -ForegroundColor Green }

& $ps -NoProfile -ExecutionPolicy Bypass -File $Bundle --cli --undo-all --no-restore-point --no-explorer-restart
if ($LASTEXITCODE) { throw "undo exited with $LASTEXITCODE" }

foreach ($k in $before.Keys) {
    $orig = $before[$k]
    if ($k -like 'svc|*') {
        $now = Read-Start ($k.Substring(4))
        if ($now -ne $orig) { Write-Host "  x after undo: $k start $now, was $orig" -ForegroundColor Red; $fail++ }
        continue
    }
    $path, $name = $k -split '\|', 2
    $now = Read-Value $path $name
    if ($orig.Exists -ne $now.Exists -or ($orig.Exists -and (Norm $orig.Value) -ne (Norm $now.Value))) {
        Write-Host "  x after undo: $path\$name = $($now.Value) (exists $($now.Exists)), was $($orig.Value) (exists $($orig.Exists))" -ForegroundColor Red; $fail++
    }
    if (-not $orig.Key -and $now.Key) {
        Write-Host "  x after undo: $path was created by the kit and is still there" -ForegroundColor Red; $fail++
    }
}
$left = Get-Content "$env:LOCALAPPDATA\RBI-Debloat-Kit\backups\state.json" -Raw | ConvertFrom-Json
if (@($left.tweaks.PSObject.Properties).Count) { Write-Host "  x state.json still lists tweaks after undo-all" -ForegroundColor Red; $fail++ }

if ($fail) { Write-Host "$fail problem(s)." -ForegroundColor Red; exit 1 }
Write-Host "Round-trip passed: $($before.Count) values and services applied and restored exactly." -ForegroundColor Green
