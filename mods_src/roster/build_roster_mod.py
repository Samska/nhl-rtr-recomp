"""Build the nhl.content.roster-2025-26 mod package from roster_2025_26.csv.

Usage: python mods_src/roster/build_roster_mod.py "disc/NHL Rock the Rink.cue"

Reads the stock FRONT.BIN straight from the user's disc image, rewrites the
player table (names, jersey, ratings) and two team names, and writes a mod
package whose [[overlay]] entries replace only the changed bytes when the game
reads them from the disc. The disc image itself is never modified.

FRONT.BIN layout (SLUS-01085), found by inspection:
  player block k (k = 0..300), 84 bytes, starts at PLAYERS - 60 + k*84:
    +0  short name, 30 bytes, NUL padded
    +30 full name,  30 bytes, NUL padded
    +60 id u16 (== k), +62 jersey u8, +63 team u8, +64 build (0/1, 2 = goalie),
    +65..+75 appearance/misc (kept), +76 ratings[7] (+ 1 pad):
        speed, shot power, shot accuracy, agility, checking, fighting, goaltending
  team t owns players 7t .. 7t+6 (7t+6 is the goalie); NHL teams are t = 10..37,
  all-star teams 38 (NORTH AMERICA), 39 (WORLD), 40 (NHL ELITE).
"""
import csv, hashlib, struct, sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from discio import Disc, sha256_file  # noqa: E402

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
PLAYERS = 0x1D724          # file offset of block 0's id field (+60 in block)
BLOCK = 84
TEAM_SLOTS = ["ANAHEIM", "ATLANTA", "BOSTON", "BUFFALO", "CALGARY", "CAROLINA", "CHICAGO",
              "COLORADO", "DALLAS", "DETROIT", "EDMONTON", "FLORIDA", "LOS ANGELES", "MONTREAL",
              "NASHVILLE", "NEW JERSEY", "NY ISLANDERS", "NY RANGERS", "OTTAWA", "PHILADELPHIA",
              "PHOENIX", "PITTSBURGH", "ST. LOUIS", "SAN JOSE", "TAMPA BAY", "TORONTO",
              "VANCOUVER", "WASHINGTON", "NORTH AMERICA", "WORLD", "NHL ELITE"]
TEAM_INDEX = {name: 10 + i for i, name in enumerate(TEAM_SLOTS)}
TEAM_RENAMES = {"ATLANTA": "WINNIPEG", "PHOENIX": "UTAH"}
TEAM_NAME_FIELD = 20

# rating = overall + offset, per role: speed, power, accuracy, agility, checking, fighting
ROLE = {
    "sniper":    (0, 3, -6, 0, -12, -25),
    "playmaker": (2, -4, -8, 4, -14, -28),
    "power":     (-4, 1, -10, -4, 3, -8),
    "offd":      (0, 3, -12, 2, -6, -22),
    "defd":      (-4, -2, -15, -3, 4, -12),
    "enforcer":  (-6, -6, -15, -6, 6, 8),
}


def put_str(buf, off, text, width):
    raw = text.encode("ascii")
    if len(raw) > width - 1:
        sys.exit(f"name too long ({len(raw)} > {width - 1}): {text}")
    buf[off:off + width] = raw + b"\0" * (width - len(raw))


def clamp(v):
    return max(45, min(100, v))


def build(cue, csv_path, renames, pkg_id, pkg_name, pkg_desc, feature_id, feature_name, feature_desc):
    """Rewrite the teams listed in csv_path (and rename teams) in FRONT.BIN; write a mod package."""
    disc = Disc(Path(cue))
    FRONT_LBA = disc.lba("FRONT.BIN")
    stock = bytearray(disc.read("FRONT.BIN"))
    buf = bytearray(stock)
    rows = list(csv.DictReader(Path(csv_path).open(encoding="utf-8")))
    by_team = {}
    for r in rows:
        by_team.setdefault(r["team_slot"], []).append(r)
    for slot, players in by_team.items():
        t = TEAM_INDEX[slot]
        skaters = [p for p in players if p["role"] != "goalie"]
        goalie = [p for p in players if p["role"] == "goalie"]
        assert len(skaters) == 6 and len(goalie) == 1, slot
        for i, p in enumerate(skaters + goalie):
            k = 7 * t + i
            base = PLAYERS - 60 + k * BLOCK
            assert struct.unpack_from("<H", buf, base + 60)[0] == k, (slot, k)
            assert buf[base + 63] == t, (slot, k, buf[base + 63])
            put_str(buf, base, p["last"], 30)
            put_str(buf, base + 30, f'{p["first"]} {p["last"]}', 30)
            buf[base + 62] = int(p["jersey"])
            o = int(p["overall"])
            rat = base + 76
            if p["role"] == "goalie":
                assert buf[base + 64] == 2, (slot, k)
                buf[rat + 6] = clamp(o)
            else:
                assert buf[base + 64] != 2, (slot, k)
                for j, off in enumerate(ROLE[p["role"]]):
                    buf[rat + j] = clamp(o + off)
    for old, new in renames.items():
        hits = [i for i in range(len(buf)) if buf.startswith(old.encode() + b"\0", i)]
        assert len(hits) == 1, (old, hits)
        put_str(buf, hits[0], new, TEAM_NAME_FIELD)

    # changed bytes merged into ranges; gaps under 1 KiB are carried as stock bytes
    diff = [i for i in range(len(buf)) if buf[i] != stock[i]]
    ranges = []
    for i in diff:
        if ranges and i - ranges[-1][1] < 1024:
            ranges[-1][1] = i + 1
        else:
            ranges.append([i, i + 1])
    pkg = ROOT / "mods" / "preloaded" / "packages" / pkg_id / "1.0.0"
    (pkg / "assets").mkdir(parents=True, exist_ok=True)
    lines = [
        "format_version = 6",
        f'id = "{pkg_id}"',
        'version = "1.0.0"',
        f'name = "{pkg_name}"',
        'author = "nhl-rtr-recomp"',
        f'description = "{pkg_desc}"',
        'resolver = "declarative"',
        'save_compatibility = "shared"',
        "",
        "[[target]]",
        'game_id = "SLUS-01085"',
        f'disc_sha256 = "{sha256_file(disc.bin)}"',
        "",
        "[[feature]]",
        f'id = "{feature_id}"',
        f'name = "{feature_name}"',
        f'description = "{feature_desc}"',
        'group = "Content"',
        'channel = "experimental"',
        "default_enabled = false",
    ]
    for a, b in ranges:
        name = f"assets/front_{a:06x}.bin"
        (pkg / name).write_bytes(bytes(buf[a:b]))
        lines += [
            "",
            "[[overlay]]",
            f'feature = "{feature_id}"',
            'target = "disc_user"',
            f"offset = {FRONT_LBA * 2048 + a}",
            f'file = "{name}"',
            f'sha256 = "{hashlib.sha256(bytes(buf[a:b])).hexdigest()}"',
            f'expected_sha256 = "{hashlib.sha256(bytes(stock[a:b])).hexdigest()}"',
        ]
    (pkg / "manifest.toml").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"{pkg_id}: {len(rows)} players, {len(ranges)} overlay ranges: "
          + ", ".join(f"0x{a:x}-0x{b:x}" for a, b in ranges))
    return ranges


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    build(sys.argv[1], HERE / "roster_2025_26.csv", TEAM_RENAMES,
          "nhl.content.roster-2025-26", "Rosters 2025-26 (unofficial)",
          "Replaces player names, numbers and ratings of the 28 NHL teams with 2025-26 rosters. "
          "Winnipeg plays in the Atlanta slot and Utah in the Phoenix slot; uniforms and logos stay as on the disc.",
          "roster", "Rosters 2025-26",
          "Unofficial 2025-26 rosters for the NHL teams. Off: the original 1999-2000 players.")


if __name__ == "__main__":
    main()
