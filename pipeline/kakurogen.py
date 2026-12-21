"""Kakuro generator and solver.

A puzzle is an r x c grid. Row 0 and column 0 are always blocks, so the playable
area is (r-1) x (c-1). White cells form horizontal and vertical runs of 2..9
cells; every white cell sits in exactly one run of each direction. A run holds
distinct digits 1..9 that add up to its clue.

generate(seed, rows, cols) returns a puzzle with exactly one solution, proven by
the solver. Everything is deterministic for a given seed.
"""

from __future__ import annotations

import random
from itertools import combinations

ALL = 0x1FF  # bits 0..8 stand for digits 1..9


def _bits(mask: int):
    d = 1
    while mask:
        if mask & 1:
            yield d
        mask >>= 1
        d += 1


# (length, sum) -> list of digit-set bitmasks
COMBOS: dict[tuple[int, int], list[int]] = {}
for _k in range(2, 10):
    for _c in combinations(range(1, 10), _k):
        _m = 0
        for _d in _c:
            _m |= 1 << (_d - 1)
        COMBOS.setdefault((_k, sum(_c)), []).append(_m)


# ---------------------------------------------------------------- pattern

def runs_of(white: list[list[bool]]):
    """All maximal horizontal and vertical runs, as lists of (row, col)."""
    r, c = len(white), len(white[0])
    out = []
    for i in range(r):
        j = 0
        while j < c:
            if white[i][j]:
                k = j
                while k < c and white[i][k]:
                    k += 1
                out.append([(i, x) for x in range(j, k)])
                j = k
            else:
                j += 1
    for j in range(c):
        i = 0
        while i < r:
            if white[i][j]:
                k = i
                while k < r and white[k][j]:
                    k += 1
                out.append([(x, j) for x in range(i, k)])
                i = k
            else:
                i += 1
    return out


def _connected(white) -> bool:
    r, c = len(white), len(white[0])
    cells = [(i, j) for i in range(r) for j in range(c) if white[i][j]]
    if not cells:
        return False
    seen = {cells[0]}
    stack = [cells[0]]
    while stack:
        i, j = stack.pop()
        for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
            if 0 <= a < r and 0 <= b < c and white[a][b] and (a, b) not in seen:
                seen.add((a, b))
                stack.append((a, b))
    return len(seen) == len(cells)


def _valid_pattern(white) -> bool:
    for run in runs_of(white):
        if len(run) < 2 or len(run) > 9:
            return False
    return _connected(white)


def make_pattern(rng: random.Random, rows: int, cols: int, density: float):
    """Symmetric block pattern with legal runs, or None."""
    for _ in range(400):
        white = [[i > 0 and j > 0 for j in range(cols)] for i in range(rows)]
        inner = [(i, j) for i in range(1, rows) for j in range(1, cols)]
        target = int(len(inner) * density)
        rng.shuffle(inner)
        placed = 0
        for i, j in inner:
            if placed >= target:
                break
            if not white[i][j]:
                continue
            mi, mj = rows - i, cols - j  # 180 degree mirror inside the playable area
            white[i][j] = False
            white[mi][mj] = False
            if _locally_ok(white, i, j) and _locally_ok(white, mi, mj):
                placed += 1 if (i, j) == (mi, mj) else 2
            else:
                white[i][j] = True
                white[mi][mj] = True
        if _valid_pattern(white):
            return white
    return None


def _locally_ok(white, i, j) -> bool:
    """A new block must not leave a white neighbour in a run of length 1."""
    r, c = len(white), len(white[0])
    for a, b in ((i + 1, j), (i - 1, j), (i, j + 1), (i, j - 1)):
        if 0 <= a < r and 0 <= b < c and white[a][b]:
            h = 1
            x = b - 1
            while x >= 0 and white[a][x]:
                h += 1
                x -= 1
            x = b + 1
            while x < c and white[a][x]:
                h += 1
                x += 1
            v = 1
            y = a - 1
            while y >= 0 and white[y][b]:
                v += 1
                y -= 1
            y = a + 1
            while y < r and white[y][b]:
                v += 1
                y += 1
            if h < 2 or v < 2:
                return False
    return True


# ---------------------------------------------------------------- solver

class Model:
    def __init__(self, white):
        self.rows, self.cols = len(white), len(white[0])
        self.white = white
        self.cells = [(i, j) for i in range(self.rows) for j in range(self.cols) if white[i][j]]
        self.index = {cell: n for n, cell in enumerate(self.cells)}
        self.runs = [[self.index[c] for c in run] for run in runs_of(white)]
        self.cell_runs = [[] for _ in self.cells]
        for n, run in enumerate(self.runs):
            for cell in run:
                self.cell_runs[cell].append(n)


def _propagate(model: Model, sums: list[int], cand: list[int]) -> bool:
    """Narrow candidates until stable. False on contradiction."""
    queue = list(range(len(model.runs)))
    queued = [True] * len(model.runs)
    while queue:
        n = queue.pop()
        queued[n] = False
        run = model.runs[n]
        fixed = 0
        union = 0
        for cell in run:
            m = cand[cell]
            if m == 0:
                return False
            union |= m
            if m & (m - 1) == 0:
                if fixed & m:
                    return False
                fixed |= m
        allowed = 0
        for combo in COMBOS.get((len(run), sums[n]), ()):
            if combo & fixed != fixed or combo & union != combo:
                continue
            # every cell needs one of the combo's digits
            if all(cand[cell] & combo for cell in run):
                allowed |= combo
        if allowed == 0:
            return False
        for cell in run:
            m = cand[cell]
            new = m & allowed
            if new & (new - 1) != 0:
                new &= ~fixed  # an unfixed cell cannot reuse a digit fixed elsewhere in the run
            if new == 0:
                return False
            if new != m:
                cand[cell] = new
                for other in model.cell_runs[cell]:
                    if not queued[other]:
                        queued[other] = True
                        queue.append(other)
    return True


def solve(model: Model, sums: list[int], limit: int = 2, node_cap: int = 3_000):
    """Up to `limit` solutions and the number of search nodes used.

    Returns (solutions, nodes). nodes is -1 when the cap was hit.
    """
    solutions: list[list[int]] = []
    nodes = 0

    def rec(cand):
        nonlocal nodes
        if nodes < 0 or len(solutions) >= limit:
            return
        if not _propagate(model, sums, cand):
            return
        best = -1
        best_n = 10
        for cell, m in enumerate(cand):
            n = bin(m).count("1")
            if 1 < n < best_n:
                best, best_n = cell, n
        if best < 0:
            solutions.append([m.bit_length() for m in cand])
            return
        for d in _bits(cand[best]):
            nodes += 1
            if nodes > node_cap:
                nodes = -1
                return
            nxt = cand[:]
            nxt[best] = 1 << (d - 1)
            rec(nxt)
            if nodes < 0 or len(solutions) >= limit:
                return

    rec([ALL] * len(model.cells))
    return solutions, nodes


# ---------------------------------------------------------------- filling

def _fill(rng: random.Random, model: Model, keep: list[int] | None = None, free: set[int] | None = None):
    """Random digits with no repeat inside a run. Cells not in `free` keep their value."""
    n = len(model.cells)
    val = [0] * n
    order = list(range(n))
    if keep is not None and free is not None:
        for cell in range(n):
            if cell not in free:
                val[cell] = keep[cell]
        order = [c for c in order if c in free]
    rng.shuffle(order)
    used = [0] * len(model.runs)
    for cell in range(n):
        if val[cell]:
            for run in model.cell_runs[cell]:
                used[run] |= 1 << (val[cell] - 1)

    def rec(pos: int) -> bool:
        if pos == len(order):
            return True
        # most constrained free cell first
        best = pos
        best_mask = None
        for p in range(pos, len(order)):
            cell = order[p]
            mask = ALL
            for run in model.cell_runs[cell]:
                mask &= ~used[run]
            if best_mask is None or bin(mask).count("1") < bin(best_mask).count("1"):
                best, best_mask = p, mask
                if mask == 0:
                    return False
        order[pos], order[best] = order[best], order[pos]
        cell = order[pos]
        digits = list(_bits(best_mask))
        rng.shuffle(digits)
        for d in digits:
            bit = 1 << (d - 1)
            val[cell] = d
            for run in model.cell_runs[cell]:
                used[run] |= bit
            if rec(pos + 1):
                return True
            for run in model.cell_runs[cell]:
                used[run] &= ~bit
            val[cell] = 0
        return False

    return val if rec(0) else None


def _sums(model: Model, val: list[int]) -> list[int]:
    return [sum(val[c] for c in run) for run in model.runs]


def _unresolved(model: Model, sums: list[int]) -> list[int]:
    """Cells that pure propagation (no guessing) leaves open. [] means solved by logic."""
    cand = [ALL] * len(model.cells)
    if not _propagate(model, sums, cand):
        return list(range(len(cand)))
    return [c for c, m in enumerate(cand) if m & (m - 1)]


def generate(seed: int, rows: int, cols: int, density: float = 0.22, max_tries: int = 40,
             max_open: int = 0, steps: int = 400, *, pattern: list[list[bool]] | None = None):
    """A uniquely solvable puzzle as a dict, or None if this seed fails.

    Hill-climbs on the number of cells that logic alone leaves open. `max_open` is how
    many of those the finished puzzle may keep (they need a what-if step, so harder).
    """
    if pattern is not None:
        if (len(pattern) != rows or any(len(row) != cols for row in pattern)
                or any(pattern[0]) or any(row[0] for row in pattern) or not _valid_pattern(pattern)):
            raise ValueError("invalid fixed layout")
    rng = random.Random(seed)
    for _ in range(max_tries):
        white = pattern if pattern is not None else make_pattern(rng, rows, cols, density)
        if white is None:
            continue
        model = Model(white)
        val = _fill(rng, model)
        if val is None:
            continue
        open_cells = _unresolved(model, _sums(model, val))
        for _step in range(steps):
            if len(open_cells) <= max_open:
                sums = _sums(model, val)
                sols, nodes = solve(model, sums)
                if nodes >= 0 and len(sols) == 1:
                    return {
                        "r": rows,
                        "c": cols,
                        "mask": ["".join("." if w else "#" for w in row) for row in white],
                        "sol": "".join(str(v) for v in val),
                        "nodes": nodes,
                        "open": len(open_cells),
                    }
                if not open_cells:
                    break
            pick = rng.choice(open_cells)
            free = set(model.runs[rng.choice(model.cell_runs[pick])])
            new = _fill(rng, model, keep=val, free=free)
            if new is None or new == val:
                continue
            new_open = _unresolved(model, _sums(model, new))
            if len(new_open) <= len(open_cells):
                val, open_cells = new, new_open
    return None


def verify(puzzle: dict) -> tuple[bool, str]:
    """Structure, legal solution and uniqueness."""
    rows, cols = puzzle["r"], puzzle["c"]
    mask = puzzle["mask"]
    if len(mask) != rows or any(len(row) != cols for row in mask):
        return False, "mask size"
    if "." in mask[0] or any(row[0] == "." for row in mask):
        return False, "first row and column must be blocks"
    white = [[ch == "." for ch in row] for row in mask]
    if not _valid_pattern(white):
        return False, "pattern"
    model = Model(white)
    sol = [int(ch) for ch in puzzle["sol"]]
    if len(sol) != len(model.cells) or any(not 1 <= v <= 9 for v in sol):
        return False, "solution length"
    for run in model.runs:
        digits = [sol[c] for c in run]
        if len(set(digits)) != len(digits):
            return False, "repeat in run"
    sols, nodes = solve(model, _sums(model, sol))
    if nodes < 0:
        return False, "solver cap"
    if len(sols) != 1 or sols[0] != sol:
        return False, "not unique"
    return True, "ok"
