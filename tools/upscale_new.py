"""Upscale texture dumps that have no HD replacement yet (Real-ESRGAN 4x).

1. In the launcher (F10) Mods page enable "HD Texture Packs" with
   "Dump textures" and "Load replacements" on, then play.
2. Close the game (dumps are finished on exit) and run upscale_new.bat.
3. The new replacements load the next time the game starts.

Needs realesrgan-ncnn-vulkan (official release, see README) in
tools_ext/realesrgan/. Textures under 16 px (player name labels, bonus
meters) are redrawn by the game every frame; an upscaled copy shows stale or
noisy pixels, so they are skipped.
"""
import shutil, subprocess, sys, tempfile
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
PACK = ROOT / "build-release" / "mods" / "texture-packs" / "SLUS-01085"
DUMPS, REPL = PACK / "dumps", PACK / "replacements"
ESRGAN = ROOT / "tools_ext" / "realesrgan" / "realesrgan-ncnn-vulkan.exe"


def main():
    if not ESRGAN.exists():
        print(f"Real-ESRGAN not found at {ESRGAN}. See README (HD textures).")
        return 1
    if not DUMPS.exists():
        print(f"No dumps in {DUMPS}. Enable Dump textures in the launcher's Mods page and play first.")
        return 1
    REPL.mkdir(parents=True, exist_ok=True)
    # Font atlases are uploaded in partial variants; an upscaled variant can lack a
    # glyph another string needs (seen as "PAU A" for "PAUSA"), so fonts listed in
    # upscale_skip.txt keep the game's own pixels.
    skip = set()
    for skip_file in (ROOT / "tools" / "upscale_skip.txt", PACK / "upscale_skip.txt"):
        if skip_file.exists():
            skip |= set(skip_file.read_text().split())
    new = [p for p in DUMPS.glob("*.png")
           if p.name not in skip and not (REPL / p.name).exists() and min(Image.open(p).size) >= 16]
    if not new:
        print("No new textures to upscale.")
        return 0
    print(f"{len(new)} new textures. Upscaling 4x...")
    with tempfile.TemporaryDirectory() as tmp:
        src, dst = Path(tmp, "in"), Path(tmp, "out")
        src.mkdir(); dst.mkdir()
        for p in new:
            shutil.copy2(p, src / p.name)
        r = subprocess.run([str(ESRGAN), "-i", str(src), "-o", str(dst),
                            "-n", "realesrgan-x4plus-anime", "-s", "4", "-f", "png"],
                           cwd=ESRGAN.parent, capture_output=True, text=True)
        done = 0
        for p in new:
            out = dst / p.name
            if out.exists():
                shutil.copy2(out, REPL / p.name)
                done += 1
        if done < len(new):
            print(r.stderr[-2000:])
    print(f"Done: {done} of {len(new)} textures added to {REPL}")
    return 0 if done == len(new) else 1


if __name__ == "__main__":
    sys.exit(main())
