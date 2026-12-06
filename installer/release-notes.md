**These downloads contain no game data.** You need your own dump of
NHL Rock the Rink (USA, SLUS-01085) as `.cue` + `.bin`; the game is recompiled from
your disc on your PC.

## Install (Windows 10/11, x64)

- **`NHL-Rock-the-Rink-Recomp-Setup-<version>.exe`** (recommended): run it, pick your `.cue`
  file, and keep the console window open while it builds the game (about 10 to 60 minutes the
  first time). It creates the **NHL Rock the Rink (Recomp)** shortcut on your desktop and in the
  Start menu. Windows SmartScreen may warn about an unsigned installer: choose
  **More info** > **Run anyway**.
- **`nhl-rtr-recomp-<version>.zip`**: the same files without an installer. Extract it,
  double-click `Install.bat` and pick your `.cue` file.

Both include the PSXRecomp framework and the recomp-ui launcher, so Git is not needed.
Python 3.11+ is installed with winget if missing, and the compiler toolchain is downloaded
during the build. See the [README](https://github.com/Samska/nhl-rtr-recomp#readme) for
settings, mods and troubleshooting.

## License

This project's files are MIT. PSXRecomp is
[PolyForm Noncommercial 1.0.0](https://polyformproject.org/licenses/noncommercial/1.0.0) with
the author's [additional permissions](https://github.com/RetroPortingToolKit/psxrecomp/blob/main/PERMISSIONS.md),
so the game you build is for free, non-commercial use only. NHL Rock the Rink belongs to its
respective owners; this project is not affiliated with them.
