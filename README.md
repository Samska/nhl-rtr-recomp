# NHL Rock the Rink Recompiled

**NHL Rock the Rink** (PS1, USA) running natively on Windows in 4K and widescreen,
via static recompilation with [PSXRecomp](https://github.com/RetroPortingToolKit/psxrecomp).

> This repository and its releases contain **no disc data**. You need your own disc dump:
> the game reads it the first time you play.

## Install (Windows 10/11, x64)

You need your own **NHL Rock the Rink (USA)** dump as `.cue` + `.bin`.

### Download (recommended)

1. From the [latest release](https://github.com/Samska/nhl-rtr-recomp/releases/latest) download
   `NHL-Rock-the-Rink-Recomp-Setup-v<version>.exe` and run it (no admin needed). If SmartScreen
   warns about an unsigned installer, choose **More info** > **Run anyway**.
   Or download the `.zip`, extract it to a folder you can write to and run
   `NHL_Rock_the_Rink_Recompiled.exe`.
2. The first time you play, pick your `.cue` file. The game checks it and remembers it.

To update, run a newer Setup: your settings and memory cards are kept.

### Build it yourself

1. Open **PowerShell** and paste:
   ```powershell
   irm https://raw.githubusercontent.com/Samska/nhl-rtr-recomp/main/install.ps1 | iex
   ```
   Or download [`Install.bat`](https://raw.githubusercontent.com/Samska/nhl-rtr-recomp/main/Install.bat) and double-click it.
2. Pick your `.cue` file when asked.
3. Wait for the build (about 10 to 60 minutes the first time).
4. Play with the **NHL Rock the Rink (Recomp)** shortcut on your desktop.

The installer handles everything else: Git and Python (through winget, if missing),
the compiler toolchain, and the game code, recompiled from your own disc. It installs
to `%USERPROFILE%\Games\nhl-rtr-recomp`. Run it again any time to update; your
settings are kept.

## What you get

The game starts as the original (English, 1999-2000 rosters) with better graphics, 16:9 widescreen
and borderless fullscreen (**Alt+Enter** switches to a window).

**Settings and mods**: the shortcut opens the launcher first. Set things up there, then press
**PLAY**: the **Settings** button (General / Display / PGXP / Hotkeys), the **Mods** button and the
player 1 controller setup. In game,
**F10** opens a quick menu (fullscreen, renderer, VSync, volume); **F10** > **System** >
**Return to launcher** (press twice) goes back to the launcher.

Graphics upgrades, on by default (each one can be turned off in the launcher's Settings > Display / PGXP):

- 4K internal resolution, PGXP, xBR texture filtering, 16x anisotropic filtering, mipmaps
- **Widescreen 16:9** in matches; turn it off in the launcher's Mods page for 4:3
- **Blurred side bars**: menus, videos and other 4:3 screens get a blurred, darkened copy of the
  picture beside them instead of black bars (Mods page; OpenGL renderer)
- Accurate blending, HQ audio, smoother FMVs, rewind on **F8**

Mods, off by default:

- **CD Speed** (4x faster loading).
- **Shared upgrades**: NHL Challenge progress (skate, gear and stick upgrades, games and
  tournaments won, unlocked championships) counts for every team, so switching teams keeps it.
  Anything won or lost changes it for all teams, and progress shared while it is on stays on
  every team in your save.
- **HD Texture Packs**: see below.

Controller vibration: on the launcher's main page set player 1's input to your controller and the
type to Analog (DualShock), then turn VIBRATION on in the game's Options. The game drives the
rumble itself; turn VIBRATION off in the game's Options to stop it.

<details>
<summary>Troubleshooting and technical details</summary>

- **"not a matching dump"**: the data track must be 517174224 bytes,
  MD5 `7716e2703cae647b647b560f77f2860e`, SHA-1 `075e745790b520ae12a810878b6dc899a9c9fa0c`.
- **No winget**: install [Git](https://git-scm.com/download/win) and
  [Python 3.11+](https://www.python.org/downloads/) yourself, then run the installer again.
- **Manual setup**: `git clone --recursive https://github.com/Samska/nhl-rtr-recomp.git`, then
  `powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1 -Disc "C:\path\game.cue"`.
- **Without the shortcut**: from `build-release\` run
  `.\NHL_Rock_the_Rink_Recompiled.exe --game game.toml --disc "..\disc\NHL Rock the Rink.cue"`
  (add `--no-launcher` to skip the launcher).
- No BIOS is needed (PSXRecomp bundles the MIT OpenBIOS). Uses about 6 GB of disk;
  the toolchain is cached in `%USERPROFILE%\.local\share\retcomm`.
- What the build does: fetches the `psxrecomp` and `recomp-ui` submodules, applies
  `patches/`, verifies the disc, recompiles the game EXE and the FRONT.BIN / INGAME.BIN
  overlays to C in `generated/` (never committed; overlays declared in `aot/overlays.json`),
  builds `build-release\NHL_Rock_the_Rink_Recompiled.exe` and copies the defaults from `config/`.
- **HD textures (optional)**: download the official
  [Real-ESRGAN ncnn-vulkan](https://github.com/xinntao/Real-ESRGAN/releases/tag/v0.2.5.0)
  Windows build and extract it to `tools_ext\realesrgan\`. In the launcher's Mods page enable
  **HD Texture Packs** with **Dump textures** and **Load replacements**, play, close the game and
  run `upscale_new.bat`: it upscales the new dumps 4x into the pack. Turn **Dump textures** off again afterwards: capturing
  costs frame time (stutter). No textures are distributed here.

- **Making a release** (maintainers): bump `VERSION`, build with `scripts\setup.ps1`, then run
  `.\scripts\package_release.ps1`. It stages only what the game needs from `build-release\`,
  refuses disc data and personal files, and writes the portable zip, the Inno Setup installer
  (`installer\nhl-rtr-recomp.iss`; Inno Setup is installed with winget if missing) and
  `SHA256SUMS.txt` to `dist\`. Publish them as a GitHub Release for tag `v<version>` with
  `installer\release-notes.md` as the notes.

</details>

## License

Files in this repository are [MIT](LICENSE). PSXRecomp is
[PolyForm Noncommercial 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0)
with the author's [additional permissions](https://github.com/RetroPortingToolKit/psxrecomp/blob/main/PERMISSIONS.md),
so the executable (downloaded or built) is **for free, non-commercial use only**.
NHL Rock the Rink belongs to its respective owners; this project is not affiliated with them.
