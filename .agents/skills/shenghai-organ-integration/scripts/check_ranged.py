"""Compare the two 30 fps tools/ranged_capture.gd movie passes."""
import json
import math
import re
import sys
from pathlib import Path

CASES = {"scatter": (0,), "mortar": (0,), "harpoon": (1,), "ocular": (0,),
         "spread": (0,), "mixed": (0, 1, 4)}
BOW_CASES = {"mark": (0,), "fang": (1,), "crow": (0,), "blood": (1,), "wing": (0,),
             "rail": (0,), "mixed": (0, 1, 4)}
TICKS = [round(i * 100 / 30) for i in range(-5, 28)]


def read(folder, cases=CASES):
    data = {}
    for line in (folder / "anchors.txt").read_text(encoding="utf-8-sig").splitlines():
        name, tick, slot, row = line.split(maxsplit=3)
        key = name, int(tick), int(slot)
        points, records = row.split("[", 1)
        coords = [float(x) for p in re.findall(r"\(([^)]+)\)", points) for x in p.split(",")]
        arrays = [json.loads(x) for x in re.findall(r"\[[^\]]+\]", "[" + records)]
        if key in data or len(coords) != 6 or not all(map(math.isfinite, coords)):
            raise ValueError(f"invalid or duplicate {key}")
        if len(arrays) != 3 or any(len(a) != 6 for a in arrays):
            raise ValueError(f"missing damage or cooldown {key}")
        data[key] = arrays
    for name, slots in cases.items():
        for tick in TICKS:
            path = folder / f"{name}{tick}.png"
            with path.open("rb") as image:
                if image.read(8) != b"\x89PNG\r\n\x1a\n":
                    raise ValueError(f"bad frame {path}")
            for slot in slots:
                if (name, tick, slot) not in data:
                    raise ValueError(f"missing {name} {tick} {slot}")
    if len(data) != len(TICKS) * sum(map(len, cases.values())):
        raise ValueError(f"unexpected row count {len(data)}")
    return data


if __name__ == "__main__":
    if len(sys.argv) != 3:
        sys.exit("usage: check_ranged.py BEFORE_DIR AFTER_DIR")
    cases = BOW_CASES if Path(sys.argv[1]).name.startswith("bow_") else CASES
    if Path(sys.argv[1]).name.startswith("bow_raven_"):
        cases = {"solo": (0,), "crow": (0,), "mixed": (0, 1, 4)}
    if Path(sys.argv[1]).name.startswith("batch7_"):
        cases = {"sun": (0,), "ice": (1,), "void": (0,), "disc": (1,), "split": (0,), "mixed": (0, 1, 4)}
    if Path(sys.argv[1]).name.startswith("batch8_"):
        cases = {"hunt": (0,), "halo": (1,), "silence": (0,), "seasons": (1,), "rift": (0,), "mixed": (0, 1, 4)}
    before, after = (read(Path(p), cases) for p in sys.argv[1:])
    for key, records in before.items():
        for label, a, b in zip(("damage", "cooldown", "weapon ready"), records, after[key]):
            if a != b:
                sys.exit(f"{key}: {label} changed {a} -> {b}")
    print(f"Ranged: {len(cases)*len(TICKS)} frame pairs, {len(before)} slot records, damage and cooldowns OK")
