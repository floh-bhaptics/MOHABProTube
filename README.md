# MOHABProTube — ProTube Mod for Medal of Honor: Above and Beyond

Adds [ProTube](https://www.protubevr.com) (ForceTube) feedback — ProVolver, gunstocks and other ProTube devices — to the VR game **Medal of Honor: Above and Beyond**. Built as a UE4SS Lua mod.

**This mod is based on [Astienth's original mod](https://github.com/Astienth/MedalOfHonorAAB_bHaptics_ProVolver).** He found the hooks in the game, and the effects here are his. This version runs without a separate server or injector: you start the game normally and the mod loads by itself.

For bHaptics feedback, install **[MOHABHaptics](https://github.com/floh-bhaptics/MOHABHaptics)** as well. The two mods work independently, so you can use either or both.

☕ If you'd like to support Astien: https://www.buymeacoffee.com/astienth4

## Requirements

- One or more ProTube devices, paired with your PC via Bluetooth
- **UE4SS v3.0.1** (see installation below)
- [Microsoft Visual C++ Redistributable (x64)](https://aka.ms/vs/17/release/vc_redist.x64.exe) — most PCs already have it

> **Known issue:** the ProTube library can crash the game if your PC has **more than 10 paired Bluetooth devices**. If the game crashes on startup with this mod, remove some old Bluetooth pairings in Windows.

---

## Installation

### Step 1 — Remove the old version (if installed)

If you used the older version of this mod (with `MOHAB_Bhaptics.bat` and the Python server), `Install.bat` in step 3 detects it and moves its files to a backup folder for you.

### Step 2 — Install UE4SS

Skip this if you already installed it for MOHABHaptics.

Download **[UE4SS v3.0.1](https://github.com/UE4SS-RE/RE-UE4SS/releases/download/v3.0.1/UE4SS_v3.0.1.zip)** and extract the contents of the zip directly into your game's `Win64` folder:

```
<Steam>\steamapps\common\respawn-entertainment-medal-of-honor-above-and-beyond\Mohab\Binaries\Win64\
```

If you are unsure where the game is located, right-click it in Steam and go to "Manage" → "Browse local files". You should end up with `dwmapi.dll`, `UE4SS.dll` and a `Mods` folder next to `Mohab-Win64-Shipping.exe`.

### Step 3 — Install the mod

Download **[MOHABProTube.zip](https://github.com/floh-bhaptics/MOHABProTube/releases/latest/download/MOHABProTube.zip)** and extract it anywhere. Then run **`Install.bat`**.

The installer will:
- Locate the game automatically in the default Steam paths, or ask you for the path
- Offer to move the files of the old server-based version out of the way
- Verify that UE4SS is installed
- Copy the mod files into `Mods\MOHABProTube\Scripts\`
- Add `MOHABProTube : 1` to `Mods\mods.txt`

If you don't want to run a batch file, you can do these steps manually.

### Step 4 — Verify

Switch on your ProTube devices and launch the game normally. A few seconds after the game starts, your devices buzz once — that means the mod found them. The game hooks become active once you are in a level. `Win64\UE4SS.log` shows lines starting with `[MOHABProTube]`.

---

## Supported effects

All effects play on all connected ProTube devices.

- Firing (kick), including mounted guns
- Scoped weapons (kick and rumble)
- Reloading, bolts, slides, magazines (rumble)

---

## Troubleshooting

**No feedback at all**
- Make sure your ProTube devices are switched on and paired before starting the game.
- Check `Win64\UE4SS.log` for lines starting with `[MOHABProTube]`.

**No buzz on startup**
- The mod may not have loaded. Make sure `MOHABProTube : 1` is in `Win64\Mods\mods.txt` — re-running `Install.bat` adds it.
- Make sure the old version of the mod is fully removed (no `bhaptics_protube_hook.exe` and no `Mods\Bhaptics` folder).

**Turning the mod off**
- Set `MOHABProTube : 0` in `mods.txt`. MOHABHaptics keeps working.

---

## Building

`protube_wrapper.dll` comes from the [protube_LUA_wrapper](https://github.com/floh-bhaptics/protube_LUA_wrapper) project. Build it there and copy `out\protube_wrapper.dll` into `lib\`.

Then open `MOHABProTube.sln` in Visual Studio and pick a configuration:

- **`Release|x64`** only creates `release\MOHABProTube.zip`. Nothing is copied into the game.
- **`Deploy|x64`** runs `build\deploy.ps1`, which
  - copies `scripts\main.lua` and the two DLLs into the game's `Mods\MOHABProTube\Scripts\` folder (path set in `GameWin64` in the `.vcxproj`)
  - adds the mod to `mods.txt` if needed
  - creates `release\MOHABProTube.zip`

---

## Credits

- **Astienth** — original mod, all hooks and effects: https://github.com/Astienth/MedalOfHonorAAB_bHaptics_ProVolver
- Built with [UE4SS](https://github.com/UE4SS-RE/RE-UE4SS) and the ProTube ForceTubeVR API.
