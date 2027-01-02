<p align="center"><img src="site/edx-logo.png" alt="E_DX logo" width="96"></p>

<h1 align="center">RBI Window Debloat Kit</h1>

<p align="center">A single-command Windows 10/11 debloater, privacy and gaming/VR optimiser, repair kit and installer for the <b>EDX &amp; RBI tools</b>, <b>winget apps</b> and <b>Scoop tools</b>.<br>
Inspired by Chris Titus Tech's WinUtil, themed in <a href="https://github.com/Edx-X11/E_DX-Rose">E_DX Rose</a> with Rose Dawn for light mode. Every tweak is backed up first and can be undone.</p>

<p align="center">
<a href="https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/actions/workflows/build.yml"><img alt="Build" src="https://img.shields.io/github/actions/workflow/status/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/build.yml?branch=main&style=for-the-badge&labelColor=160c12&color=8fd6a5&label=build"></a>
<a href="https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/releases/latest"><img alt="Release" src="https://img.shields.io/github/v/release/Edx-X11/RBI-WINDOW-DEBLOAT-KIT?style=for-the-badge&labelColor=160c12&color=e7a3ad"></a>
<a href="https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/wiki"><img alt="Wiki" src="https://img.shields.io/badge/wiki-read%20me-f3c1c9?style=for-the-badge&labelColor=160c12"></a>
<img alt="Windows 10 and 11" src="https://img.shields.io/badge/windows-10%20%7C%2011-78c2c0?style=for-the-badge&labelColor=160c12">
<a href="LICENSE"><img alt="Licence" src="https://img.shields.io/badge/licence-MIT-b9a0f0?style=for-the-badge&labelColor=160c12"></a>
</p>

<p align="center"><img src="docs/screenshot-rose.png" alt="RBI Window Debloat Kit in E_DX Rose, on the Debloat and Tweaks tab" width="860"></p>

## Quick launch

Open **PowerShell** or **Terminal** (`Win + X` > *Terminal*) and run:

```powershell
irm https://raw.githubusercontent.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/main/dist/rbi-debloat.ps1 | iex
```

It asks for administrator rights itself. Other ways to start it:

| | |
|---|---|
| Newest release instead of newest build | `irm https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/releases/latest/download/rbi-debloat.ps1 \| iex` |
| Download, check, then run | Get `rbi-debloat.ps1` and `SHA256SUMS` from the [latest release](https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/releases/latest), compare with `Get-FileHash .\rbi-debloat.ps1`, then `powershell -ExecutionPolicy Bypass -File .\rbi-debloat.ps1` |
| From a clone | Double-click `launch.bat`, or run `.\run.ps1` |

### Command line / headless

`irm | iex` can't pass flags, so wrap the download in a script block:

```powershell
# apply a preset without the window
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/main/dist/rbi-debloat.ps1))) --cli --preset gaming

# install the full EDX & RBI suite without the window
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/main/dist/rbi-debloat.ps1))) --cli --install-edx-all
```

| Flag | What it does |
|---|---|
| `--cli` | Run without the window (any action flag implies it) |
| `--preset standard\|minimal\|gaming\|vr` | Apply a tweak preset |
| `--tweaks ID,ID` / `--undo ID,ID` | Apply or undo particular tweaks (IDs from `--list`) |
| `--undo-all` | Undo every tweak the kit applied |
| `--install-edx-all` / `--install-edx-cli` / `--install-edx-desktop` | Install the EDX & RBI suite, its terminal tools, or its desktop apps |
| `--install-edx KEY,KEY` | Install particular EDX items, e.g. `rbi:cli,edx-quill:app` |
| `--update-edx` | Update the EDX tools the kit installed to their latest releases |
| `--install-foss` | Install the FOSS essentials apps |
| `--install-apps-preset NAME` / `--install ID,ID` | Install an app preset (`gaming-vr`, `foss-essentials`, `creator-dev`) or winget IDs |
| `--scoop NAME,NAME` | Install Scoop tools (installs Scoop first) |
| `--export-config PATH` / `--import-config PATH` | Save or apply a JSON profile, to set up another PC the same way |
| `--update-policy default\|security`, `--no-driver-updates` | Windows Update policy |
| `--feature wsl,hyperv,sandbox,netfx3,directplay` | Turn on Windows features |
| `--repair sfc,dism,network,dns,wureset,store,temp` | Run repairs |
| `--no-restore-point`, `--no-explorer-restart` | Skip the restore point / the Explorer restart |
| `--dry-run` | Log what would change, change nothing |
| `--reapply` | Apply again any tweaks Windows reset (for example after a feature update) |
| `--status` | Which tweaks are applied by the kit, already on, or off |
| `--list`, `--help`, `--version` | |

Every flag is explained on the wiki's [Command Line](https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/wiki/Command-Line) page.

## What's inside

| Tab | |
|---|---|
| **EDX & RBI Suite** | Every Edx-X11 tool from its latest GitHub release, with **Install full EDX/RBI suite**, **CLI tools only** and **Desktop apps only** buttons |
| **Apps, Gaming & FOSS** | winget apps in columns with three presets and a **FOSS only** switch, plus Scoop tools |
| **Debloat & Tweaks** | Telemetry, Copilot, Recall, Bing, Start menu ads, preinstalled apps, OneDrive, services, Explorer and taskbar |
| **Gaming & VR Optimize** | Ultimate Performance, GPU scheduling, Game Mode, Game DVR, mouse acceleration, network latency, USB selective suspend for VR |
| **Config & Repairs** | WSL 2, Hyper-V, Sandbox, .NET 3.5, DirectPlay; Windows Update policy; SFC, DISM, network, Windows Update and Store repairs |
| **System Info** | A Gromfetch-style readout of Windows, CPU, GPU, memory, disks, power plan, runtimes and installed EDX tools, with **Copy specs to clipboard** |

A search box filters every tab at once, **Select all** / **Clear** work per tab, **Import config** / **Export config** save your choices as JSON, and the drawer at the bottom shows live progress and the log. **Dry run** shows what would change without changing anything. The header switch flips between E_DX Rose and Rose Dawn. Tweaks show **applied** when this kit changed them and **already on** when the PC already has those settings. Ctrl+F jumps to search.

### Presets

| Preset | |
|---|---|
| **Minimal (safe)** | Privacy and ad settings that never break anything |
| **Standard (recommended)** | Minimal, plus Copilot, Recall and Activity History off, Widgets off, common preinstalled apps removed, unused services to Manual |
| **Gaming** | Standard, plus Game Mode, GPU scheduling, Game DVR off, mouse acceleration off, network throttling off, Ultimate Performance. Xbox parts stay, so Game Pass keeps working |
| **Gaming & VR** | Gaming, plus USB selective suspend off and Bluetooth/HID services kept automatic, for SteamVR, VRChat, VIVE, Index and Quest Link |

Presets only tick boxes; nothing changes until you press **Apply selected**. Anything risky or a matter of taste is in no preset. All of them: [Tweaks](https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/wiki/Tweaks).

## The EDX & RBI suite

Each tool comes from its own repository's latest release. Where a project has its own Windows installer script, the kit runs it; otherwise it picks the release file that fits, checks it against the release's `SHA256SUMS` (or GitHub's SHA-256 digest), and installs it. Commands go in `%LOCALAPPDATA%\EDX-Tools\bin`, which is added to your PATH. Java 21, Python 3.12 and the Visual C++ runtime are installed only when a tool needs them.

<!-- tools:start -->
| Tool | Repository | Gets you | Website |
|---|---|---|---|
| **EDX Studio** | [`Edx-X11/EDX-Studio`](https://github.com/Edx-X11/EDX-Studio) | desktop app |  |
| **EDX Quill** | [`Edx-X11/EDX-Quill`](https://github.com/Edx-X11/EDX-Quill) | desktop app | [quill.etworks.xyz](https://quill.etworks.xyz) |
| **RBI Archive (rbi)** | [`Edx-X11/rbi`](https://github.com/Edx-X11/rbi) | terminal (`rbi`) | [rbi.etworks.xyz](https://rbi.etworks.xyz) |
| **RBI Crate** | [`Edx-X11/rbicrate`](https://github.com/Edx-X11/rbicrate) | desktop app, terminal (`rbicrate`) | [rbicrate.etworks.xyz](https://rbicrate.etworks.xyz) |
| **RBIScript (rbis)** | [`Edx-X11/RBIScript`](https://github.com/Edx-X11/RBIScript) | terminal (`rbis`) | [script.etworks.xyz](https://script.etworks.xyz) |
| **RB-Files** | [`Edx-X11/RB-Files`](https://github.com/Edx-X11/RB-Files) | desktop app | [files.etworks.xyz](https://files.etworks.xyz) |
| **RB-Term** | [`Edx-X11/-RB-Term`](https://github.com/Edx-X11/-RB-Term) | desktop app | [term.etworks.xyz](https://term.etworks.xyz) |
| **Gromfetch** | [`Edx-X11/Gromfetch`](https://github.com/Edx-X11/Gromfetch) | terminal (`gromfetch`) | [gromfetch.etworks.xyz](https://gromfetch.etworks.xyz) |
| **EDX Live Weather** | [`Edx-X11/E_DX-s-weather-script`](https://github.com/Edx-X11/E_DX-s-weather-script) | desktop app | [weather.etworks.xyz](https://weather.etworks.xyz) |
| **EDX Health** | [`Edx-X11/EDX-HEALTH`](https://github.com/Edx-X11/EDX-HEALTH) | terminal |  |
| **EDX Days** | [`Edx-X11/EDX-Days`](https://github.com/Edx-X11/EDX-Days) | desktop app, terminal (`days`) | [days.etworks.xyz](https://days.etworks.xyz) |
| **Daily Baa** | [`Edx-X11/Daily-Baa`](https://github.com/Edx-X11/Daily-Baa) | desktop app, terminal (`daily-baa`) | [guess.etworks.xyz](https://guess.etworks.xyz) |
| **EDX Terminal Arcade** | [`Edx-X11/EDX-Terminal-Arcade`](https://github.com/Edx-X11/EDX-Terminal-Arcade) | desktop app, terminal (`edx-arcade`) | [arcade.etworks.xyz](https://arcade.etworks.xyz) |
| **E_DX Rose theme pack** | [`Edx-X11/E_DX-Rose`](https://github.com/Edx-X11/E_DX-Rose) | Windows Terminal, VS Code and Discord themes | [rose.etworks.xyz](https://rose.etworks.xyz) |
<!-- tools:end -->

How each one installs: [EDX & RBI Suite](https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/wiki/EDX-Suite).

## Apps

Installed with `winget install --id <ID> -e --silent`, skipping anything already installed, with a summary of what was installed, skipped and failed.

<!-- apps:start -->
- **Gaming & VR:** Steam, Epic Games Launcher, GOG Galaxy, Playnite (FOSS), Heroic Games Launcher (FOSS), Prism Launcher (FOSS), Modrinth App (FOSS), Unity Hub, VRChat Creator Companion, VRCX (FOSS), Discord, Vesktop (FOSS), Parsec, Moonlight (FOSS), Sunshine (FOSS), RetroArch (FOSS), MSI Afterburner.
- **Browsers & privacy:** LibreWolf (FOSS), Firefox (FOSS), Brave (FOSS), Zen Browser (FOSS), Mullvad VPN (FOSS), Proton VPN (FOSS), Bitwarden (FOSS), KeePassXC (FOSS).
- **Media, graphics & audio:** VLC (FOSS), mpv.net (FOSS), OBS Studio (FOSS), GIMP (FOSS), Krita (FOSS), Blender (FOSS), Inkscape (FOSS), Kdenlive (FOSS), Audacity (FOSS), Tenacity (FOSS), HandBrake (FOSS), ShareX (FOSS), Flameshot (FOSS).
- **Utilities & archives:** 7-Zip (FOSS), PeaZip (FOSS), Everything, PowerToys (FOSS), BleachBit (FOSS), LocalSend (FOSS), Rufus (FOSS), Ventoy (FOSS), SumatraPDF (FOSS), CrystalDiskInfo (FOSS), WinDirStat (FOSS), Autoruns, Process Explorer, AutoHotkey (FOSS), qBittorrent (FOSS).
- **Development & terminals:** Git (FOSS), GitHub CLI (FOSS), Windows Terminal (FOSS), PowerShell 7 (FOSS), VSCodium (FOSS), Visual Studio Code, Neovim (FOSS), Notepad++ (FOSS), WinMerge (FOSS), Temurin 21 JDK (FOSS), Python 3.12 (FOSS), Node.js LTS (FOSS), Rustup (FOSS), CMake (FOSS), .NET 8 SDK (FOSS), Docker Desktop, Podman Desktop (FOSS).
- **Office & chat:** LibreOffice (FOSS), Thunderbird (FOSS).
- **Runtimes:** Visual C++ 2015-2022 (x64), DirectX End-User Runtime, .NET 8 Desktop Runtime (FOSS), Temurin 21 JRE (FOSS).
- **Scoop:** ripgrep, fd, fzf, bat, jq, yt-dlp, ffmpeg, fastfetch, starship, zoxide, gsudo.
<!-- apps:end -->

Every app with its winget ID: [Apps](https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/wiki/Apps).

## Safety and undo

- **A System Restore point** before tweaks are applied.
- **A backup of every original value** (registry values, service start types, scheduled tasks, power settings) in `%LOCALAPPDATA%\RBI-Debloat-Kit\backups\state.json`, plus `.reg` exports of every key in `backups\<date-time>\`.
- **Undo selected** and **Undo all** (`--undo-all`) put every value back exactly, delete values and keys that didn't exist before, and reinstall removed preinstalled apps from the Microsoft Store where possible.
- **Protected services:** Windows Update, audio, networking, Defender, Bluetooth, controllers and VR services are never set to Manual or Disabled.
- **Logs** of every run in `%LOCALAPPDATA%\RBI-Debloat-Kit\logs\`.

Every build applies all registry and service tweaks for real on a fresh Windows runner, undoes them, and fails if a single value differs from how it started. More in [Safety and Undo](https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/wiki/Safety-and-Undo).

To roll back by hand: **Undo all** in the kit, or *Settings > System > Recovery > Open System Restore* and pick the *RBI Window Debloat Kit* restore point.

## Building

The source is split under `src/` and bundled into the one file people run:

```powershell
./build.ps1          # check src/ and write dist/rbi-debloat.ps1 (+ .sha256)
```

On every push the [build workflow](.github/workflows/build.yml) checks and lints the source, builds the bundle, tests it on Windows (window self-test, dry runs of every preset and installer, the real apply/undo round trip), commits `dist/` on `main`, and publishes a release when `VERSION` changes. See [Building and Contributing](https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/wiki/Building-and-Contributing).

## Licence

MIT. Made by [Maddie/Matta (E_DX)](https://maddie.etworks.xyz/) for RBIndustries.
