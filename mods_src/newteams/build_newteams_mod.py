"""Build the nhl.content.new-teams mod from YOUR disc.

Usage: python mods_src/newteams/build_newteams_mod.py "disc/NHL Rock the Rink.cue"

The game has no free NHL team slots, so the three all-star teams become
expansion-era teams with their 2025-26 rosters (newteams_2025_26.csv):
NORTH AMERICA -> VEGAS, WORLD -> SEATTLE, NHL ELITE -> MINNESOTA.
Columbus does not fit (the remaining slots are the game's own teams and the
player's custom team). Logos and uniforms stay those of the all-star teams.
Independent of the roster mod: the two touch different FRONT.BIN bytes.
"""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "roster"))
from build_roster_mod import build  # noqa: E402

RENAMES = {"NORTH AMERICA": "VEGAS", "WORLD": "SEATTLE", "NHL| ELITE": "MINNESOTA"}


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    build(sys.argv[1], HERE / "newteams_2025_26.csv", RENAMES,
          "nhl.content.new-teams", "New teams: Vegas, Seattle, Minnesota",
          "The NORTH AMERICA, WORLD and NHL ELITE all-star teams become Vegas, Seattle and Minnesota "
          "with 2025-26 rosters. Logos and uniforms stay those of the all-star teams.",
          "new-teams", "New teams (Vegas, Seattle, Minnesota)",
          "Replaces the three all-star teams. Off: the original all-star teams.")


if __name__ == "__main__":
    main()
