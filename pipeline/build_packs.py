"""Builds the bundled level ladder and the daily puzzles.

    python pipeline/build_packs.py            # both packs
    python pipeline/build_packs.py levels     # one of them

Output: Kakuro/Resources/levels.json and daily.json. Deterministic: the same level
number or date always yields the same puzzle, so CI can re-derive any of them.
"""

from __future__ import annotations

import datetime as dt
import json
import os
import sys
from multiprocessing import Pool

from kakurogen import generate

VERSION = 1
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


def tier_for_level(n: int) -> str:
    if n <= INTRO_LEVELS:
        return "intro"
    if n <= 120:
        return "easy"
    # after level 120 the ladder cycles easy, medium, medium, hard so sessions vary
    return ("medium", "hard", "easy", "medium")[n % 4]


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
    puzzle = _make(1, n, tier_for_level(n))
    return {"n": n, **puzzle}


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
            with open(os.path.join(out, "levels.json"), "w") as f:
                json.dump({"version": VERSION, "levels": levels}, f, separators=(",", ":"))
            print("levels", len(levels))
        if which in ("all", "daily"):
            first = DAILY_START.toordinal()
            days = pool.map(make_daily, range(first, first + DAILY_DAYS), chunksize=8)
            with open(os.path.join(out, "daily.json"), "w") as f:
                json.dump({"version": VERSION, "days": days}, f, separators=(",", ":"))
            print("days", len(days))


if __name__ == "__main__":
    main()
