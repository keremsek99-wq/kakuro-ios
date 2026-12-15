# kakuro-ios

Kakuro for iPhone. Working name; see `studio-hq/decisions/2026-12-15-kakuro-third-slot.md`.

## Status

- Puzzle pipeline: done. 600 ladder levels and 730 daily puzzles, each proven to have exactly one solution and to be solvable by logic alone (no guessing).
- iOS app: first playable build in PR #1 (board, notes, explained hints, combination helper, daily puzzle, AdMob, StoreKit). CI builds, runs the unit tests and publishes screenshots to a `ci-screenshots-*` branch.

## Puzzle pipeline

```
python pipeline/build_packs.py     # writes Kakuro/Resources/levels.json and daily.json (~4 min)
python pipeline/check_packs.py     # structure, legal solution, uniqueness, determinism
```

Pack format, one record per puzzle:

| Field | Meaning |
|---|---|
| `n` or `date` | ladder position, or ISO date for a daily |
| `tier` | `intro` (5x5), `easy` (6x6), `medium` (8x8), `hard` (10x10) |
| `r`, `c` | grid size; row 0 and column 0 hold clues only |
| `mask` | one string per row, `.` white cell, `#` block |
| `sol` | digits of the white cells in row-major order |
| `nodes`, `open` | solver effort; both 0 means pure logic |

Clues are not stored: the app sums each run of the solution.
