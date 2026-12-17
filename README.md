# Maschine Mikro MK3 browser improvements

Version **0.5.0** is a Windows patch for **Maschine 3.7.3 x64 standalone + Maschine Mikro MK3**.

Pick an instrument, narrow it down with tags, load a preset, then get straight into its plug-ins and settings. All from the Mikro. Swap a sample without losing your FX, add another effect, or move between Sound, Group and Master with the encoder.

Use the encoder to choose and enter items, and Shift-click to go back. The Mikro shows your current selection, and the computer view updates as you turn.

Pair it with [Maschine Companion](https://github.com/ybelonozhkin/maschine-companion) to launch and close Maschine from the controller too.

See the [changelog](CHANGELOG.md) for release history.

## Controls

| Mode | Control | Action |
|---|---|---|
| Browse, results or tags | Left / Right | Previous / next file type; returns to results |
| Browse, results or tags | Shift + Left / Right | Previous / next product; returns to results |
| Browse, results | Shift + encoder click | Open Characters, or the deepest available Type level |
| Browse, tags | Turn encoder | Select a tag and update the software filter |
| Browse, tags | Encoder click | Confirm the tag and move to the next level; Characters returns to results |
| Browse, tags | Shift + encoder click | Go back toward Types |
| Browse, FX results | Encoder click | Replace the plug-in in the selected slot |
| Browse, FX results | Shift + Lock + encoder click | Append an effect to the selected channel's chain |
| Browse, Instrument / One-shot / Loop results | Shift + Lock + encoder click | Replace the Sound's source while keeping FX |
| Plug-in navigation menus | Turn encoder or Left / Right | Choose an item at the current level |
| Plug-in navigation menus | Encoder click | Enter the selected item |
| Plug-in / Channel properties | Shift + encoder click | Go back one level |
| Plug-in | Shift + Erase + encoder click | Remove the selected plug-in |
| Events | Turn encoder | Select the previous / next note |
| Events | Shift + turn encoder | Extend or shorten the selection from the starting note |
| Save-changes prompt | Turn encoder | Select Cancel / Discard / Save |
| Save-changes prompt | Encoder click | Confirm on release |

In Browse and the navigation menus, arrows light up when you can move in that direction. The load and remove shortcuts take effect when you release the encoder. The display briefly shows `ADD FX`, `KEEP FX` or `REMOVE`.

### Tags

Press Browse to reach the results, then Shift-click the encoder to enter the tags. The Mikro shows the section and tag name. Turning the encoder selects a tag and updates the filter and results on the computer.

Shift-click goes back through the available Type levels. Click a Type to move into its subtypes, then Characters where available. Click a Character to return to the results. To clear your selected Character, return to Characters and click that entry again.

Projects, Groups and Sounds have up to three Type levels. Instrument and effect presets, Loops and One-shots use Types, subtypes and a separate Characters section. Entering Types or Characters from the controller opens its list on the computer.

`All` is the first entry, before the tags. It appears only on the Mikro display, not in the computer interface. Turn to `All` to clear the filter for that level, then click to continue. At the last level, clicking returns to results.

Left / Right switches file types from both results and tags. Shift + Left / Right switches products. Either action leaves the tag menu and returns to the results for the new selection.

### Plug-ins and Channel properties

Press Plug-in, then Shift-click the encoder to move up from the current screen. The navigation levels are:

- **Plug-ins:** Master / Group / Sound → plug-in slots → parameters.
- **Channel properties:** Master / Group / Sound → Input / Output / Groove / Macro → parameters.

At the top, choose between Plug-ins and Channel properties. Turn or use the arrows to choose an item, click to enter, and Shift-click to go back. The computer view follows your menu selection. In parameter screens, use the arrows to select a parameter and turn the encoder to adjust its value.

After opening Groove with Variation, Shift-click returns to the Channel properties navigation.

### Loading sounds and FX

To replace an effect, select its slot in Plug-in mode, then find an FX preset in Browse and click the encoder. The preset replaces the plug-in in that slot.

Hold **Shift + Lock**, then press and release the encoder. An FX preset goes at the end of the selected Sound, Group or Master chain. An Instrument, One-shot or Loop replaces the Sound's source and keeps its effects. One-shots and loops load into a Sampler.

An ordinary encoder click uses NI's normal loading behavior, just like loading with the mouse. If the first slot is a Sampler, another One-shot replaces the sample and keeps the FX. Loading a One-shot over an instrument such as Bass Synth replaces the chain.

The loaded source plays through your Sound's existing FX, so it can sound different from the browser preview.

### Notes

Press Events, then turn the encoder to select individual notes in the focused Sound's pattern. Notes are ordered by position, then by pitch from low to high when they start together. The selected notes are highlighted on the computer.

Hold Shift while turning to select a range from the starting note. Turn back toward it to shorten the range. Turn without Shift to return to a single note.

This works with MIDI note events. Audio loops use their own event mode. Notes with the same position and pitch cannot be selected separately with the encoder.

### Save-changes prompt

When Maschine asks whether to save changes, the Mikro shows `Save project?` and starts on Cancel. Turn to choose Cancel, Discard or Save, then press and release the encoder.

For an unnamed project, Save may open a Windows filename dialog. Use the computer for that step. Missing Library, sample relocation and other message dialogs require the computer.

### Live slicing

Load a sample into a Sound. Open Sampling on the Mikro and select **Slice → Manual** in Maschine. The display shows `LIVE SLICE` and the current pad bank. Press an assigned pad to audition its slice. Tap a free pad during playback to cut at the preview position. If playback has stopped, the first tap on a free pad starts the last slice.

Turn the encoder to move the selected start by 1,000 sample frames per step, or hold Shift for one frame per step. Shift + pad 15 or 16 selects the previous or next bank of 16. Press and release the encoder to apply the slices to the focused Sound. This feature has been tested with a Lua model and still needs hands-on verification on the Mikro.

## Requirements

- Windows with PowerShell 5.1 or newer.
- The supported Maschine 3.7.3 x64 build running standalone, and a Maschine Mikro MK3.
- Administrator access for installation and restore.

## Installation

1. Download **Source code (zip)** from the [0.5.0 release](https://github.com/ybelonozhkin/maschine-mikro-browser/releases/tag/v0.5.0) and extract it. Keep `patches` and `runtime` beside the scripts.
2. Close Maschine and any DAW hosting Maschine.
3. Double-click **Install.cmd** and approve Windows administrator access.
4. Wait for **All Mikro browser patches installed**, then reopen Maschine.

The package includes the compiled DLL. The installer copies the Lua files and DLL to `%PROGRAMDATA%\MaschineMikroBrowser\0.5.0` and patches the EXE. Once installation succeeds, you can move or remove the downloaded repository.

Run **Check.cmd** to verify the EXE and installed runtime files. Running **Install.cmd** again restores the release's runtime files. **Restore.cmd** puts back the original EXE; keep its backup beside `Maschine 3.exe`.

The default location is `C:\Program Files\Native Instruments\Maschine 3\Maschine 3.exe`. For a custom installation, open PowerShell as administrator and run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Patch.ps1 -Target 'D:\Native Instruments\Maschine 3\Maschine 3.exe'
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Patch.ps1 -Target 'D:\Native Instruments\Maschine 3\Maschine 3.exe' -Check
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Patch.ps1 -Target 'D:\Native Instruments\Maschine 3\Maschine 3.exe' -Restore
```

### Compatibility and backup

The current release targets the latest verified Maschine build. For Maschine 3.7.2, use [release 0.4.1](https://github.com/ybelonozhkin/maschine-mikro-browser/releases/tag/v0.4.1). For Maschine 3.7.1, use [release 0.4.0](https://github.com/ybelonozhkin/maschine-mikro-browser/releases/tag/v0.4.0). Check compatibility here before installing after an NI update.

The installer checks file hashes against `patches/compatibility.json`. It supports the verified original Maschine 3.7.3 build. Each Maschine build needs its own compatibility check.

The original is saved as `Maschine 3.exe.browser-original-3.7.3.bak`. The installer reuses a matching backup. Restore.cmd restores that original; the versioned runtime folder remains available for reinstalling. A Maschine update may overwrite the patch.

## How it works

The installer updates the controller's Lua scripts stored inside `Maschine 3.exe` and adds a loader for the Lua files installed in ProgramData. The scripts use Maschine's own search, filtering and loading functions.

The modified EXE no longer passes verification of Native Instruments’ digital signature. Restoring the original EXE restores its signature.

The DLL uses NI's own interface code to open Types and Characters on the computer. It runs those calls on Maschine's interface thread and checks the code and browser objects it uses. The bridge is built for the supported Maschine 3.7.3 build.

Logs are stored in `%LOCALAPPDATA%\MaschineMikroBrowser`. This is an unofficial community patch.

## For developers

### Building the DLL

The release includes a ready-to-use DLL. If you want to inspect or change the bridge, its C++ source is in `native` and you can build your own copy. MinHook v1.3.4 and its license are included.

Install Visual Studio Build Tools with the C++ x64 compiler and Windows SDK, then run:

```cmd
Build-Bridge.cmd
```

This builds `runtime\maschine-browser-bridge.dll`. A rebuilt binary may have a different hash; update `runtime_files` in `patches/compatibility.json` when preparing your own package.

### Licenses

The bridge and our scripts use the project's [MIT license](LICENSE). MinHook and its HDE components use BSD licenses. When distributing the DLL, include the project's LICENSE and [THIRD-PARTY-NOTICES.txt](runtime/THIRD-PARTY-NOTICES.txt). Source is included so you can inspect, modify and rebuild the bridge.

### Verification

The 3.7.3 checks use a copy of the standalone EXE. Before patching, the four embedded controller scripts match their 3.7.2 counterparts byte for byte. The most recent hands-on Mikro MK3 navigation test was on 3.7.2. Installer tests cover installation, file checks, reinstalling, runtime repair, restore and rejected files. Lua tests check syntax and control routing. Native test hosts check GUI message delivery and the expansion adapter using mock browser objects. See [tests/README.md](tests/README.md) to run the checks.
