"""Validates the bundled packs: structure, legal solution, exactly one solution.

    python pipeline/check_packs.py

Also checks the opening sequence, original saves and generator determinism.
Exits non-zero on the first problem.
"""

from __future__ import annotations

import datetime as dt
import json
import os
import sys
from collections import Counter

from build_packs import (
    CHANGED, DAILY_DAYS, EASY_LEVELS, LADDER_VERSION, LEVELS, make_daily,
    make_legacy_level, make_level, tier_for_level,
)
from kakurogen import verify

ROOT = os.path.join(os.path.dirname(__file__), "..", "Kakuro", "Resources")


def main() -> int:
    pack = json.load(open(os.path.join(ROOT, "levels.json")))
    levels = pack["levels"]
    legacy = json.load(open(os.path.join(ROOT, "levels-v1.json")))["levels"]
    days = json.load(open(os.path.join(ROOT, "daily.json")))["days"]
    if pack["version"] != LADDER_VERSION or len(levels) != LEVELS or len(days) != DAILY_DAYS:
        print("wrong pack version or size")
        return 1
    if [p["n"] for p in legacy] != CHANGED:
        print("missing or unexpected legacy level")
        return 1
    for i, lv in enumerate(levels):
        if lv["n"] != i + 1 or lv["tier"] != tier_for_level(i + 1):
            print("level order or tier broken at", i + 1)
            return 1
    masks = [tuple(levels[n - 1]["mask"]) for n in EASY_LEVELS]
    counts = Counter(masks)
    if len(counts) != 12 or set(counts.values()) != {9}:
        print("expected 12 easy layouts with 9 puzzles each")
        return 1
    for i, mask in enumerate(masks):
        if mask in masks[max(0, i - 4):i]:
            print("easy layout repeated too soon at", EASY_LEVELS[i])
            return 1
    seen = set()
    for item in levels + days:
        name = item.get("n") or item.get("date")
        ok, why = verify(item)
        if not ok:
            print("invalid", name, why)
            return 1
        key = (tuple(item["mask"]), item["sol"])
        if key in seen:
            print("duplicate puzzle", name)
            return 1
        seen.add(key)
    for n in [1, 2, *CHANGED, 300, len(levels)]:
        if make_level(n) != levels[n - 1]:
            print("generator drift at level", n)
            return 1
    for original in legacy:
        if make_legacy_level(original["n"]) != original:
            print("legacy grid changed at", original["n"])
            return 1
    for i in (0, 100, len(days) - 1):
        day = dt.date.fromisoformat(days[i]["date"])
        if make_daily(day.toordinal()) != days[i]:
            print("generator drift at day", days[i]["date"])
            return 1
    print(f"ok: {len(levels)} levels, {len(days)} days, all unique. {len(legacy)} legacy grids verified")
    return 0


if __name__ == "__main__":
    sys.exit(main())
