# Building and Contributing

## Layout

```text
src/
  core.ps1           context, logging, registry (64-bit view), PATH, downloads, restore points
  theme.ps1          E_DX Rose and Rose Dawn: WPF brushes and control styles, Windows Terminal schemes
  tweaks.ps1         the tweak engine: backup, apply, undo, handlers for power/USB/Nagle/OneDrive
  app-catalog.ps1    winget bootstrap and installs, Scoop, Java/Python/VC++ runtimes
  edx-installer.ps1  Edx-X11 releases: asset matching, SHA-256 checks, msi/setup/zip/jar/wheel installs, shims
  fixes.ps1          Windows features, Windows Update policy, repairs
  sysinfo.ps1        the System Info readout
  ui.ps1             the WPF window, background job runner, search, presets
  main.ps1           flags, elevation, profiles, headless runner
  data/
    tweaks.json      every tweak: registry values, services, tasks, Appx, presets, descriptions
    apps.json        winget apps, categories, presets, Scoop tools
    edx-tools.json   Edx-X11 tools: repos, release file patterns, runtimes, own installers
build.ps1            checks src/ and bundles it into dist/rbi-debloat.ps1
tests/roundtrip.ps1  real apply/undo test for CI runners
tests/edx-install.ps1  real EDX tool installs for CI runners
tests/app-install.ps1  real winget install for CI runners
tools/gen-docs.py    writes the wiki's Tweaks, Apps and EDX-Suite pages and the website from src/data
```

## Build

```powershell
./build.ps1          # check src/, write dist/rbi-debloat.ps1 and its .sha256
./build.ps1 -Check   # checks only
```

The bundle is ASCII-only so Windows PowerShell 5.1 reads it correctly; `build.ps1` refuses non-ASCII characters in `src/`.

## Adding things

- **A tweak:** add it to `src/data/tweaks.json` (registry values, services, tasks or Appx; `presets: []` keeps it out of presets), then run `python3 tools/gen-docs.py`.
- **An app:** add its exact winget ID to `src/data/apps.json`.
- **An EDX tool:** add it to `src/data/edx-tools.json` with its release file patterns in order of preference.

## CI

Every push and pull request runs on `windows-latest`: syntax and ASCII checks, PSScriptAnalyzer, the build, `--selftest` (the full window, built but not shown), dry runs of every preset, the update policy, features, repairs and a profile export/import, a dry run that resolves every EDX tool against its real GitHub release, the real apply/undo round trip, real installs of four EDX tools (one per install method: own installer, Python wheel, theme pack, setup exe) with their commands checked and removal tested, a real winget install of Neovim, and launches done the way people start the kit (a script block with flags, and the bundle loaded from text as `irm | iex` does). On `main` the bundle is committed to `dist/`, and a new `VERSION` gets a GitHub release.
