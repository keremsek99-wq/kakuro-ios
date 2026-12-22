# Otto's Counter

A Kakuro puzzle game for iPhone (iOS 17+), built with SwiftUI and XcodeGen.

## Play and progression

- The first four lunches can be solved with single candidates. Optional explanations on levels 1, 2, 3 and 5 teach intersections, distinct digits and elimination. Levels 13–120 rotate through 12 layouts. The first medium puzzle is 121 and the first hard one is 125.
- The 600-level ladder wraps with independent save and star IDs. Keep the 124 original layouts in `levels-v1.json` for returning players. Previous progress and the active board use their original layout. New positions use the revised ladder.
- Best stars unlock nine counter upgrades. The street changes every 25 levels. The archive lets players revisit missing stars.
- The daily challenge rotates at 00:00 UTC. A hint adds 30 seconds to ranked time, including after resume. Five completed puzzles unlock an optional order. Solve the marked plates without hints to collect a keepsake. Three distinct orders in a Monday–Sunday week earn a badge.
- Analytics are disabled by default. On-device milestone flags measure first play, the first correct entry, selected completions and returns on days 1 and 7, starting at the first visit on this version.

## On the counter

- Tap Otto’s question mark on ladder boards for a free arithmetic prompt. The first board continues after the four scripted moves. These questions leave the answer, notes and hint balance alone. Ranked dailies keep the original hint rules.
- Tap the counter to preview the next upgrade and choose an awning. Five colors unlock at 3, 10, 25, 60 and 120 best stars. An automatic color follows the current district. Stars are never spent.
- Each star on the result card has its own rule. Replay a missed order or a lunch with stars left to earn from the result card. Retries keep the original daily reward, best adjusted time and highest stars.
- The daily order ribbon mirrors the marked plates. Tap it to return to a useful plate. The order is only awarded after finishing the entire puzzle.

## Optional ladder comparison

By default every new player receives the new rotation. Only a build with the Swift compilation condition `LADDER_EXPERIMENT` assigns new installations equally to the previous or revised layouts on levels 13–120. The assignment is saved before the first board. Returning players keep their original group. Compare first-time completions at 22 and 40 among players reaching 13, excluding replays and the standard group. Events include a cohort field. Remote measurement would require a separate analytics configuration and a corresponding privacy notice.

## Verification

Run `xcodegen generate` on macOS and test the Kakuro scheme on an iPhone simulator. Pull requests run the simulator suite and screenshot flow without signing. Before a store release, verify the no-fill and retry paths, purchase approval, restore, ad removal and leaderboard delivery in a sandbox. Release script tests use mocks and never contact Apple.

## Puzzle pipeline

```
python3 pipeline/strings.py         # regenerate the string catalogs
python3 -m unittest pipeline.test_release
python3 pipeline/build_packs.py     # writes Kakuro/Resources/levels.json and daily.json (~4 min)
python3 pipeline/check_packs.py     # structure, legal solution, uniqueness, determinism
```

Pack format, one record per puzzle:

| Field | Meaning |
|---|---|
| `n` or `date` | ladder position, or ISO date for a daily |
| `tier` | `intro` (5x5), `easy` (6x6), `medium` (8x8), `hard` (9x9) |
| `r`, `c` | grid size; row 0 and column 0 hold clues only |
| `mask` | one string per row, `.` white cell, `#` block |
| `sol` | digits of the white cells in row-major order |
| `nodes`, `open` | solver effort; both 0 means pure logic |

Clues are not stored: the app sums each run of the solution.
