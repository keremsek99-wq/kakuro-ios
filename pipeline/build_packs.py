"""Builds the bundled level ladder and the daily puzzles.

    python pipeline/build_packs.py            # both packs
    python pipeline/build_packs.py levels     # one of them

Output: Kakuro/Resources/levels.json, levels-v1.json and daily.json. The same level
number or date always yields the same puzzle, so CI can re-derive any of them.
"""

from __future__ import annotations

import datetime as dt
import json
import os
import sys
from multiprocessing import Pool

from easy_ladder import easy_puzzle
from kakurogen import generate

LADDER_VERSION = 2
DAILY_VERSION = 1
LEVELS = 600
DAILY_START = dt.date(2027, 1, 1)
DAILY_DAYS = 730

# tier -> (rows, cols, block density). Row 0 and column 0 hold clues only.
SHAPES = {
    "intro": (5, 5, 0.20),
    "easy": (6, 6, 0.20),
    "medium": (8, 8, 0.22),
    # 9 x 9 keeps plates at least ~37 pt wide on a 6.1-inch phone.
    "hard": (9, 9, 0.24),
}
INTRO_LEVELS = 12
EASY_LEVELS = range(INTRO_LEVELS + 1, 121)

# Reuse the v1 seeds. The first four warm-ups and the first medium (121)
# and hard (125) boards can all be solved by following single candidates.
REORDERED = {
    3: 5, 4: 6, 5: 3, 6: 9, 7: 8, 8: 10, 9: 7, 10: 11, 11: 12, 12: 4,
    121: 147, 147: 121, 122: 123, 123: 122, 125: 305, 305: 125,
}
CHANGED = sorted(set(EASY_LEVELS) | REORDERED.keys())


def original_tier(n: int) -> str:
    if n <= INTRO_LEVELS:
        return "intro"
    if n <= 120:
        return "easy"
    return ("medium", "hard", "easy", "medium")[n % 4]


def tier_for_level(n: int) -> str:
    return original_tier(REORDERED.get(n, n))


def tier_for_day(ordinal: int) -> str:
    weekday = dt.date.fromordinal(ordinal).weekday()  # Monday 0
    return ("easy", "medium", "medium", "medium", "hard", "hard", "medium")[weekday]


def _make(kind: int, key: int, tier: str) -> dict:
    rows, cols, density = SHAPES[tier]
    for attempt in range(50):
        seed = kind * 1_000_000_007 + key * 7919 + attempt
        puzzle = generate(seed, rows, cols, density)
        if puzzle is not None:
            puzzle["tier"] = tier
            return puzzle
    raise RuntimeError(f"no puzzle for {kind}/{key}")


def make_level(n: int) -> dict:
    if n in EASY_LEVELS:
        puzzle = easy_puzzle(n - EASY_LEVELS.start)
    else:
        puzzle = _make(1, REORDERED.get(n, n), tier_for_level(n))
    return {"n": n, **puzzle}


def make_legacy_level(n: int) -> dict:
    return {"n": n, **_make(1, n, original_tier(n))}


def make_daily(ordinal: int) -> dict:
    puzzle = _make(2, ordinal, tier_for_day(ordinal))
    return {"date": dt.date.fromordinal(ordinal).isoformat(), **puzzle}


def main() -> None:
    which = sys.argv[1] if len(sys.argv) > 1 else "all"
    out = os.path.join(os.path.dirname(__file__), "..", "Kakuro", "Resources")
    os.makedirs(out, exist_ok=True)
    with Pool() as pool:
        if which in ("all", "levels"):
            levels = pool.map(make_level, range(1, LEVELS + 1), chunksize=8)
            legacy = pool.map(make_legacy_level, CHANGED, chunksize=4)
            with open(os.path.join(out, "levels.json"), "w") as f:
                json.dump({"version": LADDER_VERSION, "levels": levels}, f, separators=(",", ":"))
            with open(os.path.join(out, "levels-v1.json"), "w") as f:
                json.dump({"version": 1, "levels": legacy}, f, separators=(",", ":"))
            print("levels", len(levels), "legacy", len(legacy))
        if which in ("all", "daily"):
            first = DAILY_START.toordinal()
            days = pool.map(make_daily, range(first, first + DAILY_DAYS), chunksize=8)
            with open(os.path.join(out, "daily.json"), "w") as f:
                json.dump({"version": DAILY_VERSION, "days": days}, f, separators=(",", ":"))
            print("days", len(days))


if __name__ == "__main__":
    main()
