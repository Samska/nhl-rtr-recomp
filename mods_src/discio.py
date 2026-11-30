"""Read files from the user's own NHL Rock the Rink (SLUS-01085) disc image.

Only reads; nothing is written back to the disc. Used by the content-mod
generators so the repository never has to carry bytes from the game.
"""
import hashlib, re, struct
from pathlib import Path

SECTOR = 2352
USER = 2048
# sha1 of the data track the generators were written against (see README).
DATA_TRACK_SHA1 = "075e745790b520ae12a810878b6dc899a9c9fa0c"


def data_track(cue: Path) -> Path:
    for line in cue.read_text(encoding="utf-8", errors="ignore").splitlines():
        m = re.match(r'\s*FILE\s+"(.+)"', line)
        if m:
            return cue.parent / m.group(1)
    raise SystemExit(f"no FILE entry in {cue}")


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest()


class Disc:
    def __init__(self, cue: Path):
        self.bin = data_track(cue)
        self.f = self.bin.open("rb")
        self.files = {}
        pvd = self.sector(16)
        root = pvd[156:156 + 34]
        self._walk(struct.unpack_from("<I", root, 2)[0], struct.unpack_from("<I", root, 10)[0], "")

    def sector(self, lba):
        self.f.seek(lba * SECTOR)
        return self.f.read(SECTOR)[24:24 + USER]

    def _walk(self, lba, size, prefix):
        for s in range((size + USER - 1) // USER):
            b, i = self.sector(lba + s), 0
            while i < USER and b[i]:
                rec = b[i:i + b[i]]
                ext, ln, flags = struct.unpack_from("<I", rec, 2)[0], struct.unpack_from("<I", rec, 10)[0], rec[25]
                name = rec[33:33 + rec[32]]
                if name not in (b"\0", b"\1"):
                    n = name.decode("ascii").split(";")[0]
                    if flags & 2:
                        self._walk(ext, ln, prefix + n + "/")
                    else:
                        self.files[prefix + n] = (ext, ln)
                i += b[i]

    def lba(self, name):
        return self.files[name][0]

    def read(self, name) -> bytes:
        lba, size = self.files[name]
        return b"".join(self.sector(lba + s) for s in range((size + USER - 1) // USER))[:size]
