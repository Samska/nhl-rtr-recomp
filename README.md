# NHL Rock the Rink Recompiled

Static recompilation (PlayStation → native PC) of **NHL Rock the Rink**
(USA, SLUS-01085), built with [PSXRecomp](https://github.com/RetroPortingToolKit/psxrecomp)
and the [recomp-ui](https://github.com/RetroPortingToolKit/recomp-ui) launcher.

> **This repository contains no game data.** No disc image, BIOS, textures, audio,
> video, text or recompiled code. You supply **your own dump** of the disc and the
> setup script generates everything locally on your machine.

## What comes preconfigured

| Feature | Default |
|---|---|
| Internal resolution | 4K (2880×2160) |
| PGXP (geometry, perspective, CPU, depth buffer) | on |
| Texture filtering | xBR, 16× anisotropic, mipmaps |
| 16:9 widescreen (mod `nhl.enhancement.widescreen`) | on in-game; menus and 2D screens stay 4:3 |
| CD speed | 4× (mod `psx.enhancement.cd-speed`) |
| Accurate blending, HQ SPU audio, bicubic FMV | on |
| Rewind | F8 |
| FRONT.BIN / INGAME.BIN overlays | precompiled to native code from your disc |

Tweak everything in `build-release\settings.toml` (option list in
`psxrecomp/recompiler/src/player_settings.h`). F10 opens the launcher menu in-game.

## Requirements (Windows 10/11, x64)

- [Git for Windows](https://git-scm.com/download/win)
- [Python 3.11+](https://www.python.org/downloads/) (tick "Add python.exe to PATH")
- ~6 GB free and an internet connection (submodules + the clang/cmake toolchain,
  downloaded automatically by PSXRecomp to `%USERPROFILE%\.local\share\retcomm`)
- Your dump of **NHL Rock the Rink (USA)** as `.cue` + `.bin`. Setup checks the hashes:

| Data track | Value |
|---|---|
| Size | 517174224 bytes |
| MD5 | `7716e2703cae647b647b560f77f2860e` |
| SHA-1 | `075e745790b520ae12a810878b6dc899a9c9fa0c` |

No BIOS is needed: the runtime uses the OpenBIOS (MIT) bundled with PSXRecomp.

## Installation

In PowerShell:

```powershell
git clone --recursive https://github.com/Samska/nhl-rtr-recomp.git
cd nhl-rtr-recomp
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1 -Disc "C:\path\NHL Rock the Rink.cue"
```

Setup:

1. fetches the submodules and applies `patches/` to PSXRecomp;
2. prepares the clang/cmake toolchain;
3. verifies your disc;
4. recompiles the game executable and overlays to C **from your disc** (`generated/`, never committed);
5. builds `build-release\NHL_Rock_the_Rink_Recompiled.exe`;
6. installs the default settings and creates a desktop shortcut.

The first run takes roughly 10 to 60 minutes depending on the machine. To update,
run `git pull`, `git submodule update --init --recursive` and setup again.
Your settings in `build-release\settings.toml` are not overwritten.

## Playing

Use the **NHL Rock the Rink (Recomp)** shortcut or, from `build-release\`:

```powershell
.\NHL_Rock_the_Rink_Recompiled.exe --game game.toml --disc "..\disc\NHL Rock the Rink.cue" --no-launcher
```

Without `--no-launcher` the recomp-ui launcher opens (controls, mods, disc).
Saves live in `build-release\saves\`.

## Optional content not included

Updated rosters, HD textures and translations are derived from the game's data and
are **not distributed** here. If they are ever published, it will be as tools that
generate that content from your own disc.

## Layout

| Path | Contents |
|---|---|
| `game.toml`, `game_options.toml` | title config for PSXRecomp |
| `seeds/ghidra_funcs.txt` | function addresses (numbers only) for the recompiler |
| `aot/overlays.json` | declarative overlay profile (addresses and hashes, no game bytes) |
| `src/`, `mods/` | 16:9 widescreen plugin and package |
| `config/` | default `settings.toml` and mod state |
| `patches/` | local PSXRecomp fix (test registration at configure time) |
| `scripts/setup.ps1` | full install |
| `psxrecomp/`, `recomp-ui/` | submodules (not vendored) |

## License

The files in this repository are under the [MIT license](LICENSE). PSXRecomp is
licensed under [PolyForm Noncommercial 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0)
with the author's [additional permissions](https://github.com/RetroPortingToolKit/psxrecomp/blob/main/PERMISSIONS.md):
the executable you build is **for free, non-commercial use only**.
NHL Rock the Rink and all of its content belong to their respective owners.
This project is not affiliated with them.
