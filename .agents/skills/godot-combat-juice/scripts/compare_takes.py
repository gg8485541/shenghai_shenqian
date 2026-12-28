"""Compare two Godot take logs without importing any game or modifying files."""
import argparse
from itertools import zip_longest
from pathlib import Path


def trace(path, strict):
    raw = path.read_bytes()
    encoding = "utf-16" if raw.startswith((b'\xff\xfe', b'\xfe\xff')) else "utf-8-sig"
    rows = []
    closed = False
    seen = False
    for line in raw.decode(encoding).splitlines():
        fields = line.split()
        if not fields:
            continue
        tag = fields[0]
        if tag in ("ERROR:", "SCRIPT") and "ERROR:" in fields:
            raise ValueError(f"{path}: {line}")
        if tag not in ("EVENT", "CUE", "TIME", "DONE"):
            continue
        if closed or len(fields) < 3 or not fields[1].isdigit():
            raise ValueError(f"{path}: unexpected row {line}")
        if tag == "TIME" and not strict:
            continue
        if tag in ("EVENT", "CUE"):
            if len(fields) < 5 or fields[2] != "tick" or not fields[3].isdigit():
                raise ValueError(f"{path}: malformed event {line}")
            seen = True
        if tag == "DONE":
            closed = True
        if not strict:
            del fields[1]
        rows.append(" ".join(fields))
    if not (closed and seen):
        raise ValueError(f"{path}: expected events and final DONE")
    return rows


def main():
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument("baseline", type=Path)
    cli.add_argument("candidate", type=Path)
    cli.add_argument("--strict-frames", action="store_true")
    opts = cli.parse_args()
    try:
        a, b = (trace(path, opts.strict_frames) for path in (opts.baseline, opts.candidate))
    except (OSError, ValueError) as exc:
        cli.error(str(exc))
    for i, (x, y) in enumerate(zip_longest(a, b), 1):
        if x != y:
            raise SystemExit(f"Mismatch at record {i}\nA: {x}\nB: {y}")
    print(f"Matched {len(a)} records, strict_frames={opts.strict_frames}")


if __name__ == "__main__":
    main()
