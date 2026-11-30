# NHL Rock the Rink Recompiled

**NHL Rock the Rink** (PS1, USA) running natively on Windows in 4K and widescreen,
via static recompilation with [PSXRecomp](https://github.com/RetroPortingToolKit/psxrecomp).

> This repository contains **no game data**. You use your own disc dump and the
> installer rebuilds the game from it on your PC.

## Install (Windows 10/11, x64)

You need your own **NHL Rock the Rink (USA)** dump as `.cue` + `.bin`.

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

- 4K internal resolution, PGXP, xBR texture filtering, 16x anisotropic filtering
- 16:9 widescreen in matches (menus stay 4:3) and 4x CD speed
- Accurate blending, HQ audio, smoother FMVs, rewind on **F8**
- **F10** opens the launcher menu (controls, mods). Settings live in
  `build-release\settings.toml`.

<details>
<summary>Troubleshooting and technical details</summary>

- **"not a matching dump"**: the data track must be 517174224 bytes,
  MD5 `7716e2703cae647b647b560f77f2860e`, SHA-1 `075e745790b520ae12a810878b6dc899a9c9fa0c`.
- **No winget**: install [Git](https://git-scm.com/download/win) and
  [Python 3.11+](https://www.python.org/downloads/) yourself, then run the installer again.
- **Manual setup**: `git clone --recursive https://github.com/Samska/nhl-rtr-recomp.git`, then
  `powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1 -Disc "C:\path\game.cue"`.
- **Without the shortcut**: from `build-release\` run
  `.\NHL_Rock_the_Rink_Recompiled.exe --game game.toml --disc "..\disc\NHL Rock the Rink.cue" --no-launcher`.
- No BIOS is needed (PSXRecomp bundles the MIT OpenBIOS). Uses about 6 GB of disk;
  the toolchain is cached in `%USERPROFILE%\.local\share\retcomm`.
- What the build does: fetches the `psxrecomp` and `recomp-ui` submodules, applies
  `patches/`, verifies the disc, recompiles the game EXE and the FRONT.BIN / INGAME.BIN
  overlays to C in `generated/` (never committed; overlays declared in `aot/overlays.json`),
  builds `build-release\NHL_Rock_the_Rink_Recompiled.exe` and copies the defaults from `config/`.
- Updated rosters, HD textures and translations are derived from game data and are
  not distributed here.

</details>

## License

Files in this repository are [MIT](LICENSE). PSXRecomp is
[PolyForm Noncommercial 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0)
with the author's [additional permissions](https://github.com/RetroPortingToolKit/psxrecomp/blob/main/PERMISSIONS.md),
so the executable you build is **for free, non-commercial use only**.
NHL Rock the Rink belongs to its respective owners; this project is not affiliated with them.
