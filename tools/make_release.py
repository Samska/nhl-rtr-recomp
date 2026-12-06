#!/usr/bin/env python3
"""Stage a release package of NHL Rock the Rink Recompiled.

The package is a plain copy of this repository's own files plus the psxrecomp
and recomp-ui submodules (with patches/ already applied), so the end user
needs no Git. It never contains game data: the user still builds the game
from their own disc with scripts/setup.ps1. This script refuses to package
anything that looks like disc data or recompiled game code.

Usage (from the repository root, with submodules checked out):
    python tools/make_release.py --version 0.1.0 --out dist

Writes dist/nhl-rtr-recomp-<version>/ and dist/nhl-rtr-recomp-<version>.zip.
"""
from __future__ import annotations

import argparse
import fnmatch
import shutil
import subprocess
import sys
import zipfile
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent

# Never shipped, wherever they appear: our own repository must hold no game data.
DENY_DIRS = ("generated/", "disc/", "build-release/", "dump/", "textures/", "captures/")
DENY_GLOBS = ("*.cue", "*.iso", "*.img", "*.chd", "*.pbp", "*.ccd", "*.sub",
              "SLUS_*", "*.psxrpl", "overlay_captures.json")
# Binary images and memory cards are only allowed inside the framework's own
# tree (MIT OpenBIOS and test fixtures), never in this title's files.
FRAMEWORK_ONLY_GLOBS = ("*.bin", "*.mcd", "*.mcr")
FRAMEWORK_DIRS = ("psxrecomp/",)
SKIP_PREFIXES = (".github/",)


def git(*args: str, cwd: Path = ROOT) -> str:
    return subprocess.run(["git", *args], cwd=cwd, check=True,
                          capture_output=True, text=True).stdout


def apply_patches() -> None:
    sub = ROOT / "psxrecomp"
    for patch in sorted((ROOT / "patches").glob("psxrecomp-*.patch")):
        already = subprocess.run(["git", "apply", "--reverse", "--check", str(patch)],
                                 cwd=sub, capture_output=True).returncode == 0
        if already:
            print(f"{patch.name}: already applied")
        else:
            git("apply", str(patch), cwd=sub)
            print(f"{patch.name}: applied")


def check_allowed(rel: str) -> None:
    lower = rel.lower()
    name = lower.rsplit("/", 1)[-1]
    if lower.startswith(DENY_DIRS) or any(fnmatch.fnmatch(name, g.lower()) for g in DENY_GLOBS):
        sys.exit(f"refusing to package possible game data: {rel}")
    if any(fnmatch.fnmatch(name, g) for g in FRAMEWORK_ONLY_GLOBS) and not lower.startswith(FRAMEWORK_DIRS):
        sys.exit(f"refusing to package possible game data: {rel}")


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    ap.add_argument("--version", required=True, help="release version, e.g. 0.1.0")
    ap.add_argument("--out", default="dist", help="output folder (default: dist)")
    args = ap.parse_args()
    version = args.version.lstrip("v")

    if not (ROOT / "psxrecomp" / "runtime" / "runtime.cmake").exists():
        sys.exit("psxrecomp submodule missing: run git submodule update --init --recursive")
    apply_patches()

    files = [f for f in git("ls-files", "-z", "--recurse-submodules").split("\0") if f]
    files = [f for f in files if not f.startswith(SKIP_PREFIXES)]
    for f in files:
        check_allowed(f)

    out = (ROOT / args.out).resolve()
    name = f"nhl-rtr-recomp-{version}"
    stage = out / name
    if stage.exists():
        shutil.rmtree(stage)
    for f in files:
        src = ROOT / f
        if not src.is_file():  # deleted in the working tree
            continue
        dst = stage / f
        dst.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, dst)

    subs = git("submodule", "status", "--recursive")
    (stage / "release-snapshot.txt").write_text(
        f"NHL Rock the Rink Recompiled {version}\n"
        f"commit {git('rev-parse', 'HEAD').strip()}\n"
        f"packaged {datetime.now(timezone.utc):%Y-%m-%d %H:%M} UTC\n\n"
        "Release package: the psxrecomp and recomp-ui submodules below are included\n"
        "with patches/ already applied, so scripts/setup.ps1 needs no Git.\n"
        "No game data is included; the game is rebuilt from your own disc.\n\n"
        f"{subs}",
        encoding="utf-8", newline="\r\n")

    zip_path = out / f"{name}.zip"
    zip_path.unlink(missing_ok=True)
    with zipfile.ZipFile(zip_path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as z:
        for p in sorted(stage.rglob("*")):
            if p.is_file():
                z.write(p, p.relative_to(out).as_posix())
    count = sum(1 for p in stage.rglob("*") if p.is_file())
    print(f"staged {count} files in {stage}")
    print(f"wrote {zip_path} ({zip_path.stat().st_size / 1e6:.1f} MB)")


if __name__ == "__main__":
    main()
