# Changelog

## 1.3.0

- **Reset by Windows:** tweaks you applied whose settings Windows later put back (often after a feature update) are marked, and **Re-apply reset** (or `--reapply`) sets them again. `--status` lists them too.
- **Update installed** on the EDX tab (or `--update-edx`) updates each EDX tool the kit installed to its latest release, leaving up-to-date ones alone.
- Tweak tooltips now list exactly what each tweak changes: registry values, services, scheduled tasks and apps.
- 16 Pester unit tests (argument parsing, versions, registry paths, presets, profiles, dry run) and strict catalog checks run on every push.

## 1.2.0

- The Apps tab marks apps that are already installed (read from winget when the window opens, and again after installs).
- **Copy log** button in the drawer, for issue reports.
- Removing preinstalled apps is much faster: Windows' provisioned-package list is read once per batch instead of once per app.
- CI now installs four EDX tools for real (own installer, Python wheel, theme pack and setup exe), runs their commands and tests removal, and installs a winget app for real. Two quick pushes in a row no longer make the bundle commit fail.

## 1.1.0

- Tweaks already in effect on the PC (set by hand, a policy or another tool) now show an **already on** pill, and half-set ones show **partly on**, next to the **applied** pill for tweaks this kit changed.
- New `--status` flag lists every tweak as applied, already on, partly on or off.
- The window checks for a newer release in the background and shows a pill in the header that opens it.
- Ctrl+F jumps to search; Esc clears it.
- The self-test now runs a real background job through the same path every button uses, and CI launches the kit the way people do: through a script block with flags, and loaded from text as `irm | iex` does.

## 1.0.0

First release.

- One command (`irm ... | iex`) opens a six-tab WPF window in E_DX Rose, with Rose Dawn for light mode: EDX & RBI Suite, Apps, Gaming & FOSS, Debloat & Tweaks, Gaming & VR Optimize, Config & Repairs, and System Info.
- 73 tweaks across privacy, Copilot/Recall/ads, preinstalled apps, services, Explorer and taskbar, gaming, input, network, VR, power and Windows Update, with Minimal, Standard, Gaming and Gaming & VR presets.
- A restore point, a `state.json` backup of every original value and `.reg` exports before anything changes; Undo selected and Undo all put everything back. Windows Update, audio, network, security, Bluetooth and VR services are protected.
- Installs all 14 Edx-X11 tools from their latest GitHub releases (or their own installer scripts), checking SHA-256, adding commands to the PATH and installing Java 21, Python 3.12 or the Visual C++ runtime only when needed. The E_DX Rose pack adds Windows Terminal, VS Code / VSCodium and Discord themes.
- 76 winget apps in seven categories with Gaming & VR starter, FOSS essentials and Creator & dev presets, a FOSS only switch, 11 Scoop tools, winget bootstrap and Scoop install.
- Windows features (WSL 2, Hyper-V, Sandbox, .NET 3.5, DirectPlay), Windows Update policy, and SFC, DISM, network, Windows Update, Store and temp-file repairs.
- Live search across every tab, JSON profile import/export, dry run, stop, and a live log drawer; jobs run in the background so the window never freezes.
- Headless mode with `--cli`, `--preset`, `--install-edx-all`, `--install-foss`, `--import-config`, `--export-config`, `--dry-run` and more.
