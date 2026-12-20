# FAQ

**Is it safe?**
It makes a restore point, backs up every value it changes, and can undo every tweak. Presets leave out anything that breaks common setups (Xbox sign-in, the Store, search, Bluetooth, VR). Read the tooltip of anything outside a preset before ticking it. See [Safety and Undo](Safety-and-Undo).

**Does it work on Windows 10?**
Yes. Windows 11-only tweaks are marked *Win 11* and skipped on Windows 10.

**Why does it open a second window?**
Changing system settings needs administrator rights, and the window needs Windows PowerShell 5.1 in an STA thread. If the first window doesn't have those, the kit reopens itself with them.

**Game Pass / the Xbox app stopped signing in.**
You removed *Xbox Identity Provider* or *Xbox TCUI*. Undo that tweak (it reinstalls them from the Store), or install them from the Microsoft Store.

**Telemetry is still "Required" in Settings.**
Windows Home and Pro don't go lower than Required. Only Enterprise and Education can turn diagnostic data off completely.

**An EDX tool says "no Windows build in its releases yet".**
That project hasn't published a Windows file in a release. The kit downloads its source into `%LOCALAPPDATA%\EDX-Tools\apps\<tool>\source` instead; the project's README explains how to build it.

**Can I run it without the window?**
Yes, see [Command Line](Command-Line).

**Where are the logs?**
`%LOCALAPPDATA%\RBI-Debloat-Kit\logs`. The **Logs & backups** button opens the folder.

**Something went wrong.**
Run **Undo all**, or roll back to the restore point from *Settings > System > Recovery > Open System Restore*. Please [open an issue](https://github.com/Edx-X11/RBI-WINDOW-DEBLOAT-KIT/issues) with the log attached.
