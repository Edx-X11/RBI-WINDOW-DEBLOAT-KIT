# Getting Started

## Run it

Open **PowerShell** or **Terminal** (it doesn't have to be as administrator) and paste:

```powershell
irm https://raw.githubusercontent.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/main/dist/rbi-debloat.ps1 | iex
```

If the window isn't already elevated, the kit opens a new administrator Windows PowerShell window (you'll see the UAC prompt) and closes the first one.

Other ways in:

- **A pinned version:** `irm https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/releases/latest/download/rbi-debloat.ps1 | iex` runs the newest *release* rather than the newest build from `main`.
- **Download and check first:** save `rbi-debloat.ps1` from the [latest release](https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/releases/latest), compare it with `SHA256SUMS` (`Get-FileHash .\rbi-debloat.ps1`), then run `powershell -ExecutionPolicy Bypass -File .\rbi-debloat.ps1`.
- **From a clone:** double-click `launch.bat`, or run `.\run.ps1`. It rebuilds `dist/` from `src/` when the source is newer.

## The tabs

| Tab | What's on it |
|---|---|
| **EDX & RBI Suite** | Every Edx-X11 tool, as a desktop app or terminal command. **Install full EDX/RBI suite**, **CLI tools only** and **Desktop apps only** install a whole group in one go. |
| **Apps, Gaming & FOSS** | winget apps in columns, three presets (**Gaming & VR starter**, **FOSS essentials**, **Creator & dev**), a **FOSS only** switch, and Scoop tools. |
| **Debloat & Tweaks** | Privacy, Copilot/Recall/ads, preinstalled apps, services, Explorer and taskbar. |
| **Gaming & VR Optimize** | Performance, input, network, VR and power tweaks. |
| **Config & Repairs** | Windows features (WSL 2, Hyper-V, Sandbox, .NET 3.5, DirectPlay), Windows Update policy, and repair buttons. |
| **System Info** | A Gromfetch-style readout of Windows, CPU, GPU, memory, disks, power plan, runtimes and installed EDX tools, with **Copy specs to clipboard**. |

Hover anything for what it does. The search box at the top (Ctrl+F) filters every tab at once.

Next to each tweak, **applied** means this kit changed it (and can undo it), **already on** means the PC already has those settings, and **partly on** means some of them. A pill in the header appears when a newer version is out.

## Presets

Presets only **tick** boxes; nothing changes until you press **Apply selected**.

| Preset | For |
|---|---|
| **Minimal (safe)** | Privacy and ad settings that never break anything: telemetry minimum, no advertising ID, no Bing in Start, no Start menu ads, file extensions shown. |
| **Standard (recommended)** | Minimal plus Copilot and Recall off, Activity History off, Widgets off, the common preinstalled apps removed, and a few unused services set to Manual. |
| **Gaming** | Standard plus Game Mode, GPU scheduling, Game DVR off, mouse acceleration off, network throttling off and the Ultimate Performance plan. Xbox parts are kept, so Game Pass still works. |
| **Gaming & VR** | Gaming plus USB selective suspend off and Bluetooth/HID services kept automatic, for SteamVR, VRChat, VIVE, Index and Quest Link. |

Anything risky or a matter of taste (classic right-click menu, taskbar on the left, dark mode, hibernation off, location off, Xbox apps) is in **no** preset: tick it yourself.

## The drawer

The bar at the bottom shows progress and the log. **Dry run** makes every action log what it *would* do and change nothing. **Stop** finishes the current item and skips the rest. **Logs & backups** opens `%LOCALAPPDATA%\RBI-Debloat-Kit`.
