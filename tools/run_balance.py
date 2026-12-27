"""Run one matrix group from the project root in isolated Godot processes."""
import argparse
import concurrent.futures
import os
from pathlib import Path
import subprocess
import time

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument("group", choices=["levels", "entry", "new", "arms", "ablation", "r2_levels", "r2_new", "r2_arms", "r2_stress"])
parser.add_argument("count", type=int, choices=range(1, 33))
parser.add_argument("--retry", action="store_true", help="Only repeat rooms' trips that hit the 120s limit")
parser.add_argument("--jobs", type=int, default=4, help="Concurrent processes, independent of shard count")
parser.add_argument("--pilot", choices=["pace","ice"], default="")
args = parser.parse_args()
godot = os.getenv("GODOT", "E:/tools/Godot/Godot_v4.4-stable_win64_console.exe")
base = Path("build/.matrix").resolve()

def run(index):
    folder = base / f"{args.group}{index}"
    folder.mkdir(parents=True, exist_ok=True)
    log = folder / ("retry.log" if args.retry else "out.log")
    cmd = [godot, "--headless", "--quit-after", "5", "-s", "doc15_pacing_bench.gd", "--",
           "--part=matrix", f"--group={args.group}", f"--count={args.count}",
           f"--pilot={args.pilot}", f"--shard={index}", f"--retry={int(args.retry)}"]
    with log.open("w") as target:
        result = subprocess.run(cmd, stdout=target, stderr=subprocess.STDOUT, timeout=1800,
                                env=dict(os.environ, APPDATA=str(folder)),
                                creationflags=getattr(subprocess, "BELOW_NORMAL_PRIORITY_CLASS", 0))
    text = log.read_text(encoding="utf8", errors="replace")
    ok = result.returncode == 0 and "ERROR" not in text and "MATRIX_DONE" in text
    print(f"{args.group} {index+1}/{args.count}  {'OK' if ok else log}", flush=True)
    return ok

if args.pilot and args.group != {'pace':'levels','ice':'new'}[args.pilot]:
    parser.error('Use --pilot pace with levels or --pilot ice with new')

start = time.monotonic()
started_ns = time.time_ns()
prefix = f'pilot_{args.pilot}' if args.pilot else args.group
suffix = '.jsonl.retry' if args.retry else '.jsonl'
outputs = [Path('build') / f'{prefix}_{i}{suffix}' for i in range(args.count)]

def report_progress(pending):
    trips = 0
    for p in outputs:
        try:
            if p.stat().st_mtime_ns >= started_ns:
                trips += p.read_bytes().count(b'\n')
        except (FileNotFoundError, PermissionError):
            continue
    print(f'{prefix}{suffix}  {trips} trips written, {len(pending)} shards left, '
          f'{time.monotonic()-start:.0f}s elapsed', flush=True)

with concurrent.futures.ThreadPoolExecutor(max_workers=min(args.jobs, args.count)) as executor:
    tasks = [executor.submit(run, i) for i in range(args.count)]
    pending = set(tasks)
    while pending:
        _, pending = concurrent.futures.wait(pending, timeout=30)
        if pending:
            report_progress(pending)
    results = [task.result() for task in tasks]
print(args.group, sum(results), "/", len(results), round(time.monotonic()-start, 1), "s")
raise SystemExit(0 if all(results) else 1)
