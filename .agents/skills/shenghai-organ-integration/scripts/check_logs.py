"""Validate complete Godot logs for this project's organ/mount checks."""
import re
import sys
from pathlib import Path

SUMMARY = re.compile(
    r"^(?:CULTURE_GPU |CULTURE_MOUNT |MOUNT profiles=|ARM_FUSION_TESTS |ARM_WEAPON_TESTS |BATCH4_CAPTURE |BATCH7_CAPTURE |BATCH8_CAPTURE |TIER_BENCH |FINALE_TESTS |FINALE_CAPTURE |COUNTER_TESTS |COUNTER_CAPTURE |ELEMENT_CAPTURE |FLOCK_CAPTURE |DUO_CAPTURE |WEAPON_TRAITS |TRAITS_CAPTURE |SHOWCASE_CAPTURE |SHOWCASE_RANK |GUN |PAIR |SWORD_CAPTURE |SWORD_RANK |TRIO |WEAPON_EVOLUTION_TESTS |RANGED_CAPTURE |WEAPON_INK |WEAPON_GROWTH_TESTS |HEAL_CAPTURE |PIERCE_CAPTURE |SKILL_VFX_TESTS |"
    r"P1_BATCH2_TESTS:|BATCH3_TESTS:|DOC10_P1_RESONANCE_TESTS:|Culture checks:|DOC10_P1_MUTATION_TESTS:|Lab checks:).*?\b(?:failed|failures)[:=]\s*(\d+)\s*$"
)
ERROR = re.compile(r"\b(?:ERROR|FATAL|FAILED|FAIL)\b|^E \d+:")
COVERAGE = re.compile(r"^MOUNT coverage=(\d+)/(\d+)")

def validate(text):
    summaries = []
    coverage = None
    for i, line in enumerate(text.splitlines(), 1):
        if ERROR.search(line):
            return f"line {i}: {line[:180]}"
        row = COVERAGE.match(line)
        if row:
            coverage = tuple(map(int, row.groups()))
            if coverage[0] != coverage[1] or not coverage[0]:
                return "incomplete mount coverage"
        summary = SUMMARY.match(line) or re.fullmatch(r"Phase C1\.5 tests: \d+ checks, (\d+) failures", line)
        if summary:
            if int(summary[1]):
                return line
            if line.startswith("MOUNT profiles=") and not coverage:
                return "missing mount coverage"
            summaries.append(line)
    if len(summaries) != 1:
        return f"expected one test summary, found {len(summaries)}"
    return ""

if __name__ == "__main__":
    if len(sys.argv) < 2:
        sys.exit("usage: python check_logs.py LOG [LOG ...]")
    bad = False
    for arg in sys.argv[1:]:
        data = Path(arg).read_bytes()
        text = data.decode("utf-16" if data.startswith((b"\xff\xfe",b"\xfe\xff")) else "utf-8-sig")
        reason = validate(text)
        bad |= bool(reason)
        print(arg, reason or "OK")
        for line in text.splitlines():
            if "WARNING:" in line:
                print(line)
    sys.exit(int(bad))
