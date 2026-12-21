"""Recipes for levels 13–120. Each row of seeds visits all twelve layouts.

Relying on a density alone gave the same layout in 93 out of 108 slots.
The thousands part of each seed identifies its layout. Keeping the seeds
explicit makes each level independently reproducible, even in a worker pool.
"""

from kakurogen import generate

# Five rows of playable space, excluding the top and left clue rails.
LAYOUTS = {
    880: "..#.. ..... #...# ..... ..#..",
    888: "#...# ..... ..#.. ..... #...#",
    892: "##... ..... ..#.. ..... ...##",
    893: "#.... #.... ..#.. ....# ....#",
    894: "...## ..... ..#.. ..... ##...",
    895: "....# ....# ..#.. #.... #....",
    903: "#...# ....# ..#.. #.... #...#",
    904: "##..# ..... ..#.. ..... #..##",
    905: "##... #.... ..#.. ....# ...##",
    906: "#...# #.... ..#.. ....# #...#",
    907: "#..## ..... ..#.. ..... ##..#",
    908: "...## ....# ..#.. #.... ##...",
}

SEEDS = (
    893321, 904305, 908309, 894312, 905303, 895303, 880300, 888303, 906304, 903306, 907300, 892316,
    895322, 894305, 888322, 908304, 907307, 903302, 904309, 905308, 892314, 880302, 893312, 906302,
    894322, 888319, 905307, 903305, 893318, 904303, 892301, 908306, 880305, 906301, 895319, 907301,
    888309, 905305, 894300, 903301, 904307, 907303, 880306, 895302, 906308, 908301, 892303, 893307,
    904302, 905304, 907308, 903308, 892308, 888311, 893328, 906306, 894303, 895323, 880308, 908305,
    903307, 904308, 895327, 907304, 894321, 906307, 908303, 893300, 892306, 888315, 905306, 880307,
    894302, 908302, 893324, 903303, 892334, 904306, 906303, 895318, 888301, 907302, 905301, 880304,
    906305, 893323, 908300, 895321, 907305, 888316, 880303, 905302, 904304, 892326, 903304, 894327,
    880301, 906300, 895309, 892333, 893310, 888307, 894329, 907306, 903300, 904300, 908308, 905300,
)


def easy_puzzle(index: int) -> dict:
    seed = SEEDS[index]
    pattern = [[False] * 6]
    for row in LAYOUTS[seed // 1000].split():
        pattern.append([False] + [ch == "." for ch in row])
    puzzle = generate(seed, 6, 6, max_tries=3, steps=240, pattern=pattern)
    if puzzle is None:
        raise RuntimeError(f"could not rebuild easy puzzle with seed {seed}")
    return {**puzzle, "tier": "easy"}
