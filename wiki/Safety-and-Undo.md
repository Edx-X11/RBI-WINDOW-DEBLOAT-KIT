# Safety and Undo

## Before anything changes

1. **A System Restore point.** Applying tweaks creates one first (untick **Restore point first** to skip it, or pass `--no-restore-point`). If System Restore is off, the kit turns it on for the system drive. Windows normally allows one restore point a day; the kit lifts that limit for its own point and puts the setting back afterwards.
2. **A backup of every original value.** The first time a tweak runs, the kit saves what it is about to change in `%LOCALAPPDATA%\RBI-Debloat-Kit\backups\state.json`:
   - each registry value: whether it existed, its value and its type, and the highest registry key the tweak had to *create*;
   - each service's start type (Automatic, Automatic (delayed), Manual, Disabled);
   - each scheduled task's state;
   - power plan and power settings for the power tweaks;
   - which preinstalled apps were actually removed.
3. **A `.reg` export** of every existing registry key it touches, in `backups\<date-time>\`, so you can also restore by double-clicking.

Applying a tweak again keeps the *first* backup, so undo always returns to how the PC was before the kit.

## Undo

- **Undo selected** puts the ticked tweaks back. **Undo all** (or `--undo-all`) undoes everything in `state.json`.
- Values that didn't exist are deleted again, and registry keys the kit created are removed (unless another applied tweak still uses them; then that tweak removes them when it is undone).
- Services and scheduled tasks go back to their original start type and state.
- Removed preinstalled apps are reinstalled from the Microsoft Store with winget where the kit knows their Store ID; otherwise the log tells you to get them from the Store.
- OneDrive is reinstalled with winget.

A GitHub Actions test applies every registry and service tweak for real on a fresh Windows runner, checks each value, runs **Undo all**, and checks that every value and service is exactly as it was. The build fails if anything differs.

## After big Windows updates

Feature updates sometimes put settings back. Tweaks the kit applied whose values no longer match are marked **reset by Windows**; **Re-apply reset** (or `--reapply`) sets them again, keeping the original backup so undo still returns to how the PC first was.

## What it won't touch

These services are on a protected list: the kit never sets them to Manual or Disabled, whatever a tweak or an imported profile asks:

Windows Update (`wuauserv`, `BITS`, `UsoSvc`, `WaaSMedicSvc`, `CryptSvc`, `TrustedInstaller`, `msiserver`), audio (`Audiosrv`, `AudioEndpointBuilder`, `MMCSS`), networking (`Dhcp`, `Dnscache`, `NlaSvc`, `nsi`, `netprofm`, `WlanSvc`, `LanmanWorkstation`, `mpssvc`, `BFE`), security (`WinDefend`, `SecurityHealthService`, `wscsvc`), core Windows (`EventLog`, `RpcSs`, `DcomLaunch`, `PlugPlay`, `Power`, `Schedule`, `ProfSvc`, `Themes`), and Bluetooth, controllers and VR (`bthserv`, `BthAvctpSvc`, `hidserv`, `XboxGipSvc`, `SteamVR`, `OVRService`).

It doesn't disable Windows Defender, Windows Update or the Microsoft Store, and it doesn't remove the Store, the Xbox app, or anything in a preset that Game Pass or VR needs.

## Things to know

- **Windows Home and Pro** treat `AllowTelemetry = 0` as *Required*, their lowest level. Only Enterprise and Education turn diagnostic data fully off.
- **Windows Update deferral** policies (Security updates only) work on Pro, Education and Enterprise; Home ignores them.
- **Some tweaks need a restart** (GPU scheduling, some policies) or a sign-out (mouse acceleration). The log says so.
- **Explorer restarts** after Explorer and taskbar tweaks, closing open Explorer windows (`--no-explorer-restart` to skip).
- Settings under `HKCU` belong to the account that runs the kit. If a standard user elevates with a *different* administrator account, those settings apply to the administrator account.
- Your files are never deleted, except by **Clear temporary files**, which only removes items older than a day from the two Temp folders.

## Files

| Path | What |
|---|---|
| `%LOCALAPPDATA%\RBI-Debloat-Kit\logs\` | One log per run |
| `%LOCALAPPDATA%\RBI-Debloat-Kit\backups\state.json` | Original values for undo |
| `%LOCALAPPDATA%\RBI-Debloat-Kit\backups\<date-time>\*.reg` | Registry exports |
| `%LOCALAPPDATA%\RBI-Debloat-Kit\settings.json` | Window theme |
| `%LOCALAPPDATA%\EDX-Tools\` | EDX tools the kit installed (`bin`, `apps`, `installed.json`) |
