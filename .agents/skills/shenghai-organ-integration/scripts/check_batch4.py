"""Check paired movie captures from tools/batch4_capture.gd, without dependencies."""
import json
import math
import re
import sys
from pathlib import Path

SLOTS = {"melee_maul": (0,), "melee_scythe": (1,), "melee_hook": (0,),
         "magic_storm_blood": (0, 1), "magic_frost_bow": (0, 1), "multi_3arm": (0, 1, 4)}
TICKS = [round(frame * 100 / 30) for frame in range(-6, 36)]


def load(folder):
    rows = {}
    for line in (folder / "anchors.txt").read_text(encoding="utf-8-sig").splitlines():
        name, tick, slot, detail = line.split(maxsplit=3)
        key = name, int(tick), int(slot)
        if key in rows:
            raise ValueError(f"duplicate {key}")
        points, values = detail.split("[", 1)
        coords = [float(v) for xy in re.findall(r"\(([^)]+)\)", points) for v in xy.split(",")]
        damage = json.loads("[" + values)
        if len(coords) != 6 or not all(map(math.isfinite, coords)) or len(damage) != 6:
            raise ValueError(f"invalid row {key}")
        rows[key] = (points.split()[-2], damage)
    for name, slots in SLOTS.items():
        for tick in TICKS:
            image = folder / f"{name}{tick}.png"
            with image.open("rb") as file:
                if file.read(8) != b"\x89PNG\r\n\x1a\n":
                    raise ValueError(f"bad frame {image}")
            for slot in slots:
                if (name, tick, slot) not in rows:
                    raise ValueError(f"missing {name} {tick} {slot}")
    if len(rows) != len(TICKS) * sum(map(len, SLOTS.values())):
        raise ValueError("unexpected rows")
    return rows


def compare(before, after):
    for key in before:
        if before[key][1] != after[key][1]:
            raise ValueError(f"damage changed {key}")
    for tick in (17, 20, 27):
        roles = {after["multi_3arm", tick, s][0] for s in (0, 1, 4)}
        if roles != {"primary", "secondary", "support"}:
            raise ValueError(f"three-arm roles {tick}: {roles}")


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: check_batch4.py BEFORE_DIR AFTER_DIR")
    compare(load(Path(sys.argv[1])), load(Path(sys.argv[2])))
    print("Batch 4: 252 frame pairs, 420 slot records, damage and concurrent roles OK")
