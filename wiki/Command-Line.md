# Command Line

Flags can't be passed through `irm | iex`, so wrap the download in a script block:

```powershell
& ([scriptblock]::Create((irm https://raw.githubusercontent.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/main/dist/rbi-debloat.ps1))) --cli --preset gaming
```

From a downloaded copy or a clone: `.\rbi-debloat.ps1 --cli --preset gaming`, `.\run.ps1 ...`, or `launch.bat ...`.

Any action flag runs without the window; `--cli` alone does nothing but load. If the shell isn't elevated, the kit reopens itself as administrator in a new window that stays open so you can read the result.

## Flags

| Flag | What it does |
|---|---|
| `--cli` | Run without the window |
| `--preset NAME` | Apply a tweak preset: `standard`, `minimal`, `gaming`, `vr` |
| `--tweaks ID,ID` | Apply these tweaks (IDs from `--list` or the [Tweaks](Tweaks) page) |
| `--undo ID,ID` | Undo these tweaks |
| `--undo-all` | Undo every tweak the kit applied |
| `--install-edx-all` | Install the full EDX & RBI suite |
| `--install-edx-cli` | Install the EDX & RBI command-line tools |
| `--install-edx-desktop` | Install the EDX & RBI desktop apps |
| `--install-edx KEY,KEY` | Install these EDX items, e.g. `rbi:cli,edx-quill:app` |
| `--update-edx` | Update the EDX tools this kit installed to their latest releases |
| `--install-foss` | Install the FOSS essentials apps |
| `--install-apps-preset NAME` | `gaming-vr`, `foss-essentials` or `creator-dev` |
| `--install ID,ID` | Install these winget IDs |
| `--scoop NAME,NAME` | Install these Scoop tools (installs Scoop first) |
| `--import-config PATH` | Apply a JSON profile |
| `--export-config PATH` | Save a profile of the tweaks applied on this PC, plus anything selected by other flags |
| `--update-policy MODE` | Windows Update: `default` or `security` |
| `--no-driver-updates` | Stop Windows Update installing drivers |
| `--feature ID,ID` | Turn on Windows features: `wsl`, `hyperv`, `sandbox`, `netfx3`, `directplay` |
| `--repair ID,ID` | `sfc`, `dism`, `network`, `dns`, `wureset`, `store`, `temp`, `restorepoint`, `explorer` |
| `--no-restore-point` | Skip the System Restore point |
| `--no-explorer-restart` | Don't restart Explorer after Explorer tweaks |
| `--dry-run` | Log what would change, change nothing |
| `--theme rose\|dawn` | Window theme |
| `--list` | List every tweak, app and EDX item |
| `--reapply` | Apply again any tweaks Windows has reset since the kit applied them |
| `--status` | Show which tweaks this kit applied, which are already in effect, and which are off |
| `--selftest` | Build the window without showing it, then exit |
| `--version`, `--help` | |

Flags also work as `-preset gaming` or `--preset=gaming`. The exit code is `0` when everything worked and `1` if anything failed.

## Order

In one run the kit does: undo, apply tweaks, Windows Update policy, features, repairs, winget apps, Scoop tools, EDX tools, then export.

## Profiles

A profile is a small JSON file:

```json
{
  "kit": "RBI-WINDOW-DEBLOAT-KIT",
  "format": 1,
  "theme": "rose",
  "tweaks": ["telemetry", "game-mode", "hags", "usb-suspend"],
  "apps": ["Valve.Steam", "VRChat.CreatorCompanion", "VRCX.VRCX"],
  "edx": ["rbi:cli", "edx-quill:app", "gromfetch:cli"],
  "scoop": ["ripgrep", "fastfetch"]
}
```

Export one from the window (**Export config**) or with `--export-config`, copy it to another PC, then **Import config** (which ticks the boxes for you to review) or `--import-config` (which applies it).

## Examples

```powershell
# a new gaming PC, all at once
... --cli --preset vr --install-apps-preset gaming-vr --install-edx-all

# see what the standard preset would change on this PC
... --cli --dry-run --preset standard

# put everything back
... --cli --undo-all
```
