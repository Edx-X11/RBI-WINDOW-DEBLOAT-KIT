# Pester 5 unit tests for the kit's pure functions. Run: Invoke-Pester tests/unit.Tests.ps1
BeforeAll {
    $bundle = Join-Path $PSScriptRoot '..\dist\rbi-debloat.ps1'
    $text = (Get-Content $bundle -Raw).Replace('$rbiExitCode = Start-RbiDebloatKit -Arguments $args', '$rbiExitCode = 0')
    . ([scriptblock]::Create($text))
    $env:LOCALAPPDATA = Join-Path ([IO.Path]::GetTempPath()) ('rbi-unit-' + [Guid]::NewGuid().ToString('N'))
    [void](Initialize-RbiContext -DryRun)
}

Describe 'ConvertFrom-RbiArguments' {
    It 'reads flags and values in every spelling' {
        $o = ConvertFrom-RbiArguments @('--cli', '--preset', 'gaming', '-dry-run', '--tweaks=a,b', '/list')
        $o.Flags['cli'] | Should -BeTrue
        $o.Flags['dry-run'] | Should -BeTrue
        $o.Flags['list'] | Should -BeTrue
        $o.Values['preset'] | Should -Be 'gaming'
        $o.Values['tweaks'] | Should -Be 'a,b'
    }
    It 'rejects a missing value' { { ConvertFrom-RbiArguments @('--preset') } | Should -Throw }
    It 'rejects stray words' { { ConvertFrom-RbiArguments @('gaming') } | Should -Throw }
    It 'splits lists on commas, semicolons and spaces' { Split-RbiList 'a, b;c  d' | Should -Be @('a', 'b', 'c', 'd') }
}

Describe 'Test-RbiNewerVersion' {
    It 'compares versions' {
        Test-RbiNewerVersion '1.10.0' '1.9.9' | Should -BeTrue
        Test-RbiNewerVersion '1.2.0' '1.2.0' | Should -BeFalse
        Test-RbiNewerVersion '1.0.0' '2.0.0' | Should -BeFalse
        Test-RbiNewerVersion 'nonsense' '1.0.0' | Should -BeFalse
    }
}

Describe 'Split-RbiRegistryPath' {
    It 'maps hives and trims' {
        $s = Split-RbiRegistryPath 'HKCU:\Software\Foo\'
        $s.HiveName | Should -Be 'HKCU'
        $s.SubKey | Should -Be 'Software\Foo'
    }
    It 'refuses other paths' { { Split-RbiRegistryPath 'C:\Windows' } | Should -Throw }
}

Describe 'Catalogs' {
    It 'every preset has tweaks, and vr includes gaming' {
        foreach ($p in 'minimal', 'standard', 'gaming', 'vr') { (Get-RbiPresetTweakIds $p).Count | Should -BeGreaterThan 0 }
        $g = Get-RbiPresetTweakIds 'gaming'; $v = Get-RbiPresetTweakIds 'vr'
        @($g | Where-Object { $v -notcontains $_ }).Count | Should -Be 0
    }
    It 'minimal is inside standard' {
        $m = Get-RbiPresetTweakIds 'minimal'; $s = Get-RbiPresetTweakIds 'standard'
        @($m | Where-Object { $s -notcontains $_ }).Count | Should -Be 0
    }
    It 'no preset removes Xbox sign-in parts' {
        foreach ($p in 'minimal', 'standard', 'gaming', 'vr') { Get-RbiPresetTweakIds $p | Should -Not -Contain 'appx-xbox-identity' }
    }
    It 'no tweak touches a protected service with Manual or Disabled' {
        $prot = Get-RbiProtectedServices
        foreach ($t in Get-RbiTweaks) {
            foreach ($s in @($t.services)) { if ($s -and $s.startup -in 'Manual', 'Disabled') { $prot | Should -Not -Contain $s.name } }
        }
    }
    It 'EDX presets cover every item' {
        (Get-RbiEdxPresetKeys 'full').Count | Should -Be ((Get-RbiEdxPresetKeys 'cli').Count + (Get-RbiEdxPresetKeys 'desktop').Count)
    }
    It 'app presets only name catalog apps' {
        $ids = @(Get-RbiApps | ForEach-Object { $_.id })
        foreach ($p in 'gaming-vr', 'foss-essentials', 'creator-dev') { foreach ($i in Get-RbiAppPresetIds $p) { $ids | Should -Contain $i } }
    }
}

Describe 'Profiles' {
    It 'round-trips through export and read, dropping unknown tweaks' {
        $f = Join-Path $env:LOCALAPPDATA 'p.json'
        Export-RbiConfig -Path $f -Tweaks @('telemetry', 'no-such-tweak') -Apps @('Valve.Steam') -Edx @('rbi:cli') -Scoop @('fd') -Theme 'dawn'
        $c = Read-RbiConfig $f
        $c.tweaks | Should -Be @('telemetry')
        $c.apps | Should -Be @('Valve.Steam')
        $c.edx | Should -Be @('rbi:cli')
        $c.scoop | Should -Be @('fd')
        $c.theme | Should -Be 'dawn'
    }
    It 'refuses files that are not profiles' {
        $f = Join-Path $env:LOCALAPPDATA 'x.json'
        '{"hello":1}' | Set-Content $f
        { Read-RbiConfig $f } | Should -Throw
    }
}

Describe 'Dry run changes nothing' {
    It 'leaves the registry and state alone' {
        $before = Get-RbiRegistryValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled'
        [void](Invoke-RbiTweaks -Ids @('advertising-id') -NoRestorePoint)
        $after = Get-RbiRegistryValue 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled'
        $after.Exists | Should -Be $before.Exists
        if ($before.Exists) { $after.Value | Should -Be $before.Value }
        Test-Path $global:RbiCtx.StateFile | Should -BeFalse
    }
}
