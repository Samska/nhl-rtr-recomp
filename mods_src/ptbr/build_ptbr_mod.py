"""Build the nhl.localization.pt-br mod from YOUR disc.

Usage: python mods_src/ptbr/build_ptbr_mod.py "disc/NHL Rock the Rink.cue"

The tables (pt_exe.tsv, pt_front.tsv) hold only Portuguese text, keyed by a
hash of the original string, so this repository carries no text from the game.
The script scans SLUS_010.85 and FRONT.BIN on the disc, hashes every
NUL-terminated string and replaces those with a table entry by the first
Portuguese alternative that fits the original slot (the string plus its NUL
padding up to the next 4-byte boundary, keeping one terminator). No accents:
the game's font has none.

SLUS_010.85 strings -> [[patch]] target main_exe (guarded equal-length writes).
FRONT.BIN strings   -> one [[overlay]] target disc_user, outside the roster
                       mod's ranges. The disc image is never modified.
"""
import hashlib, re, sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
sys.path.insert(0, str(HERE.parent))
from discio import Disc, sha256_file  # noqa: E402

EXE_BASE = 0x80010000 - 0x800          # SLUS_010.85 file offset -> guest address
ROSTER_RANGES = [(0x1D6E8, 0x23520), (0x23E00, 0x24900)]
PKG = ROOT / "mods" / "preloaded" / "packages" / "nhl.localization.pt-br" / "1.0.0"
STRING = re.compile(rb"(?<=\x00)[ -~]{2,}(?=\x00)")
# 4-character lookup tags that spell an English word (the game's menu tables pair
# each label with a tag such as "HELP BOXES" -> "HELP"). Translating one breaks
# the lookup and blanks the menu row, so these offsets keep their bytes.
SKIP = {
    "SLUS_010.85": {0x6DB8C, 0x6DFAC, 0x6E0E8, 0x6E0F4, 0x6E1C0, 0x6E28C, 0x6EAE8,
                    0x6ECDC, 0x6F3D4, 0x70214, 0x70278},
    "FRONT.BIN": {0x1A0, 0x1D0, 0x82C, 0xA60, 0x29A8, 0x29C0, 0x29C8},
}


def key(text: bytes) -> str:
    return hashlib.sha1(text).hexdigest()[:16]


def load_table(name):
    table = {}
    for line in (HERE / name).read_text(encoding="utf-8").splitlines():
        if not line.strip() or line.startswith("#"):
            continue
        k, pt = line.split("\t", 1)
        table[k] = [a for a in pt.split("|") if a and all(32 <= ord(c) < 127 for c in a)]
    return table


def translate(buf, table, skip=lambda o: False):
    done, missed, changes = 0, [], []
    for m in list(STRING.finditer(bytes(buf))):
        off, text = m.start(), m.group()
        k = key(text)
        if k not in table or skip(off):
            continue
        end = m.end()
        room = 0
        while end + room < len(buf) and buf[end + room] == 0:
            room += 1
        slot_end = min(end + room, (end // 4 + 1) * 4)
        cap = slot_end - off - 1
        pick = next((a for a in table[k] if len(a) <= cap), None)
        if pick is None:
            missed.append(f"{off:#07x}\t{cap}\t{k}\t{table[k]}")
            continue
        new = pick.encode().ljust(slot_end - off, b"\0")
        if bytes(buf[off:slot_end]) != new:
            changes.append((off, bytes(buf[off:slot_end]), new))
            buf[off:slot_end] = new
        done += 1
    return done, missed, changes


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    disc = Disc(Path(sys.argv[1]))
    front_lba = disc.lba("FRONT.BIN")
    exe = bytearray(disc.read("SLUS_010.85"))
    stock_front = disc.read("FRONT.BIN")
    front = bytearray(stock_front)
    in_roster = lambda o: any(a <= o < b for a, b in ROSTER_RANGES)
    n_exe, miss_exe, exe_changes = translate(exe, load_table("pt_exe.tsv"),
                                             lambda o: o in SKIP["SLUS_010.85"])
    n_front, miss_front, front_changes = translate(front, load_table("pt_front.tsv"),
                                                   lambda o: in_roster(o) or o in SKIP["FRONT.BIN"])
    for off, _, new in front_changes:
        assert not any(a < off + len(new) and off < b for a, b in ROSTER_RANGES), hex(off)

    (PKG / "assets").mkdir(parents=True, exist_ok=True)
    lines = [
        "format_version = 6",
        'id = "nhl.localization.pt-br"',
        'version = "1.0.0"',
        'name = "Portugues (Brasil)"',
        'author = "nhl-rtr-recomp"',
        'description = "Menus and game text in Brazilian Portuguese, without accents (the game font has none)."',
        'resolver = "declarative"',
        'save_compatibility = "shared"',
        "",
        "[[target]]",
        'game_id = "SLUS-01085"',
        f'disc_sha256 = "{sha256_file(disc.bin)}"',
        "",
        "[[feature]]",
        'id = "pt-br"',
        'name = "Portugues (Brasil)"',
        'description = "Menus and texts in Portuguese. Disable to return to English."',
        'group = "Localization"',
        'channel = "experimental"',
        "default_enabled = false",
    ]
    for off, old, new in exe_changes:
        lines += ["", "[[patch]]", 'feature = "pt-br"', 'target = "main_exe"',
                  f"address = {EXE_BASE + off:#010x}",
                  f'expected = "{old.hex(" ")}"', f'replace = "{new.hex(" ")}"']
    if front_changes:
        a = min(o for o, _, _ in front_changes)
        b = max(o + len(n) for o, _, n in front_changes)
        name = f"assets/front_{a:06x}.bin"
        (PKG / name).write_bytes(bytes(front[a:b]))
        lines += ["", "[[overlay]]", 'feature = "pt-br"', 'target = "disc_user"',
                  f"offset = {front_lba * 2048 + a}", f'file = "{name}"',
                  f'sha256 = "{hashlib.sha256(bytes(front[a:b])).hexdigest()}"',
                  f'expected_sha256 = "{hashlib.sha256(bytes(stock_front[a:b])).hexdigest()}"']
    (PKG / "manifest.toml").write_text("\n".join(lines) + "\n", encoding="utf-8")
    for m in miss_exe + miss_front:
        print("did not fit:", m)
    print(f"EXE {n_exe} translated, FRONT {n_front} translated, "
          f"{len(miss_exe) + len(miss_front)} kept in English")


if __name__ == "__main__":
    main()
