"""Validates the bundled packs: structure, legal solution, exactly one solution.

    python pipeline/check_packs.py

Also re-derives a few levels and days to prove the generator is still deterministic.
Exits non-zero on the first problem.
"""

from __future__ import annotations

import datetime as dt
import json
import os
import sys

from build_packs import make_daily, make_level
from kakurogen import verify

ROOT = os.path.join(os.path.dirname(__file__), "..", "Kakuro", "Resources")


def main() -> int:
    levels = json.load(open(os.path.join(ROOT, "levels.json")))["levels"]
    days = json.load(open(os.path.join(ROOT, "daily.json")))["days"]
    for i, lv in enumerate(levels):
        if lv["n"] != i + 1:
            print("level order broken at", i + 1)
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
    for n in (1, 13, 121, 300, len(levels)):
        if make_level(n) != levels[n - 1]:
            print("generator drift at level", n)
            return 1
    for i in (0, 100, len(days) - 1):
        day = dt.date.fromisoformat(days[i]["date"])
        if make_daily(day.toordinal()) != days[i]:
            print("generator drift at day", days[i]["date"])
            return 1
    print(f"ok: {len(levels)} levels, {len(days)} days, all unique")
    return 0


if __name__ == "__main__":
    sys.exit(main())
