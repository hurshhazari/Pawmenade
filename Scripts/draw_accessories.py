#!/usr/bin/env python3
"""Draws what each pet can wear. Run it with:

    python3 Scripts/draw_accessories.py

This writes Resources/sprites/<pet>/wear/<item>.png: one strip for each item, with
all the frames of walk, sit, happy and sleep side by side. The app draws it over the
pet, so anything the head hides is left out here. Run this again after changing the
shape of a pet.
"""
import importlib

from sprites import FRAME_SIZE, HEAD_Y, OUTPUT, move, png, stack, Layer

BELL = {
    "V": "#543c7c",  # collar
    "R": "#f07a70",  # collar pattern
    "G": "#ecba34",  # bell
    "Y": "#b07c1c",  # bell, shaded
    "W": "#fdf5e6",  # shine on the bell
}
ROPE = {
    "V": "#27405f",  # rope
    "R": "#6f93b0",  # rope, lit
}
SCARF = {
    "V": "#8c1f2f",  # wool
    "R": "#e0a92e",  # stripes and fringe
    "O": "#521019",  # outline of the loose end
}
BANDANA = {
    "V": "#c8323c",  # cloth
    "R": "#fbf1e4",  # dots
    "O": "#6e1620",  # outline
}
# Each frame and its shade, and for some, lenses or a shine.
GLASSES = {
    "square": {"O": "#14606a", "F": "#2fa7b0"},
    "round": {"O": "#8a5508", "F": "#e0a01c"},
    "sunglasses": {"O": "#15151d", "F": "#15151d", "L": "#2c2c3a", "W": "#8f93b0"},
    "hearts": {"O": "#8e1f4c", "F": "#ef5f97", "W": "#ffd9e6"},
}
BOLT = {
    "O": "#4a2c10",  # outline
    "F": "#ffd23e",
}
MOUTH_ITEMS = {
    "wand": {
        "B": "#8a5a34",  # wood
        "N": "#4a2b17",  # handle and shade
        "Y": "#ffd23e",  # sparkle
        "W": "#fffbe8",  # sparkle, bright
    },
    "rose": {
        "O": "#7a1c24",  # outline
        "F": "#d8323f",  # petals
        "E": "#2f7a48",  # stem
    },
}
HATS = {
    "santa": {
        "O": "#7a1c24",  # outline
        "F": "#d23b3b",  # felt
        "W": "#fffaf0",  # fur
        "S": "#b9ae9f",  # fur, shaded
    },
    "wizard": {
        "O": "#2a1f5c",  # outline
        "F": "#4f3d96",  # cloth
        "Y": "#f4c33c",  # stars and band
    },
    "party": {
        "O": "#1c5a66",  # outline
        "F": "#35b3bd",  # paper
        "M": "#ef5f97",  # stripes
        "Y": "#ffd23e",  # pompom
    },
    "crown": {
        "O": "#8a5a10",  # outline
        "F": "#f6c83e",  # gold
        "M": "#d8323f",  # jewels
    },
    "flowers": {
        "O": "#2b6540",  # leaves, shaded
        "F": "#4d9a63",  # leaves
        "M": "#ea5c93",  # pink petals
        "L": "#8a63c9",  # purple petals
        "Y": "#ffd23e",  # centres
    },
    "headphones": {
        "O": "#1c1c24",  # outline
        "F": "#55566b",  # band
        "M": "#35b3bd",  # cups
        "W": "#a9eef2",  # cups, lit
    },
}
BOW = {
    "O": "#7d1f47",  # outline
    "F": "#ea5c93",  # ribbon
    "L": "#f9a3c3",  # ribbon, lit
}
# Wool, stripes and hem. The outline is the pet's own.
SWEATERS = {
    "red": {"F": "#c93b3b", "L": "#f3e3cf", "H": "#962a30"},
    "blue": {"F": "#3f6fb5", "L": "#e6edf5", "H": "#2b4c85"},
    "green": {"F": "#3f8f5b", "L": "#f2e6b8", "H": "#2b6540"},
    "santa": {"F": "#cf3434", "L": "#cf3434", "H": "#fffaf0"},
    "robe": {"F": "#33303f", "L": "#33303f", "H": "#8c1f2f"},
}

BELL_ART = """
.GGG.
GWGGG
GGGGG
GGYYG
.GGG.
"""
SCARF_END_ART = """
OVVVVO
ORRRRO
OVVVVO
OVVVVO
ORRRRO
OVVVVO
R.RR.R
"""
BANDANA_ART = """
OVVVVVVVVVO
.OVRVVVRVO.
..OVVVVVO..
...OVRVO...
....OVO....
.....O.....
"""
LENSES = {
    "square": """
.FFFFFF.
F......F
F......F
F......F
F......F
F......F
F......F
.OOOOOO.
""",
    "round": """
..FFFF..
.F....F.
F......F
F......F
F......F
O......O
.O....O.
..OOOO..
""",
    "sunglasses": """
........
FFFFFFFF
FWWLLLLF
FWLLLLLF
FLLLLLLF
.FLLLLF.
..FFFF..
""",
    "hearts": """
.OO..OO.
OFFOOFFO
OFWFFFFO
OFFFFFFO
.OFFFFO.
..OFFO..
...OO...
""",
}
BOLT_ART = """
...OO
..OFO
.OFO.
OFFFO
.OFO.
OFO..
OO...
"""
MOUTH_ART = {
    "wand": """
NN..............
BNNNBBBBBB......
NNNNNNNNNNBBB...
""",
    "rose": """
...........OOO..
..........OFFFO.
..........OFOFO.
EEEEEEEEEEEOOO..
....EE..........
""",
}
# The wand's tip, which changes from frame to frame.
SPARKLES = ["""
.W.
WYW
.W.
""", """
W.W
.Y.
W.W
"""]
# Hats cover the forehead, because there is hardly any room above the head.
HAT_ART = {
    "santa": """
.........OOOOOO.....
.......OOFFFFFFOO...
.....OOFFFFFFFFFFO..
....OFFFFFFFFFFFFFO.
...OFFFFFFFFFFFFFFO.
...OFFFFFFFFFFFFFFFO
...SWWWWWWWWWWWWWWWS
...SWWWWWWWWWWWWWWWS
....SSSSSSSSSSSSSSS.
""",
    "wizard": """
......OOOO..........
.....OFFFFOO........
.....OFFYFFFOO......
......OFFFFFFFO.....
.....OFFFFFFYFFO....
.....OFFFYFFFFFO....
....OYYYYYYYYYYYO...
.OOOOFFFFFFFFFFFOOOO
OFFFFFFFFFFFFFFFFFFO
.OOOOOOOOOOOOOOOOOO.
""",
    "party": """
.........YY.........
........YYYY........
.........OO.........
........OFFO........
.......OFMMFO.......
.......OMMFFO.......
......OMFFFFMO......
......OFFFMMMFO.....
.....OFFMMMFFFO.....
.....OOOOOOOOOO.....
""",
    "crown": """
....O....O....O.....
...OFO..OFO..OFO....
...OFFOOFFFOOFFO....
...OFFFFFMFFFFFO....
...OFMFFFFFFFMFO....
...OOOOOOOOOOOOO....
""",
    "flowers": """
....MM........MM....
...MYYM.LL...MYYM...
...MYYMLYYL.LMYYML..
.OFOMMFLYYLFYLMMFYO.
OFFOFFOFLLFOLFOFFOFO
.O..O..OO..O..O..OO.
""",
}
POMPOM_ART = """
.SS.
SWWS
SWWS
.SS.
"""
CUP_ART = """
.OOO.
OMWMO
OMWMO
OMMMO
OMMMO
OMMMO
.OOO.
"""
BOW_ART = """
.OO.....OO.
OFLO...OLFO
OFFLOOOLFFO
OFFFOFOFFFO
OFFLOOOLFFO
OFLO...OLFO
.OO.....OO.
"""

# Above this row, only the tail and the head stick out of the body.
TAIL_END = 24

# Where things go on each pet, facing right. Head positions are relative to the top
# of the head drawing, and the rest to the frame.
#   lenses      top left of each lens, on the head
#   bow         top left of the bow, on the head
#   hat         top left of the hat, on the head
#   cups        left edge of each headphone cup, on the head
#   mouth       where the mouth holds things, on the head
#   neck        where the collar starts, for walking and sitting
#   bell        left edge of the bell, for walking and sitting
#   walk, sit, sleep
#               the sweater: left edge, right edge and lowest row
FITS = {
    "misty": dict(lenses=[(27, 8), (37, 8)], bow=(17, 1),
                  hat=(21, -2), cups=(16, 40), mouth=(31, 20), neck=(26, 25), bell=(33, 33),
                  walk=(13, 35, 36), sit=(16, 34, 40), sleep=(9, 26, 44)),
    "leo": dict(lenses=[(26, 9), (36, 9)], bow=(14, 2),
                hat=(21, -1), cups=(18, 41), mouth=(31, 21), neck=(22, 22), bell=(29, 29),
                walk=(12, 34, 39), sit=(15, 33, 41), sleep=(9, 26, 44)),
    "millie": dict(lenses=[(26, 9), (35, 9)], bow=(16, 5),
                   hat=(21, -1), cups=(17, 41), mouth=(31, 21), neck=(24, 24), bell=(29, 29),
                   walk=(12, 34, 39), sit=(15, 33, 41), sleep=(9, 26, 44)),
    "cymbal": dict(lenses=[(27, 9), (36, 9)], bow=(16, 3),
                   hat=(22, -1), cups=(18, 41), mouth=(31, 21), neck=(20, 20), bell=(31, 31),
                   walk=(12, 36, 38), sit=(15, 34, 41), sleep=(9, 26, 44)),
    "jupiter": dict(lenses=[(25, 12), (36, 12)], bow=(17, 4),
                    hat=(21, 0), cups=(16, 41), mouth=(30, 22), neck=(22, 23), bell=(29, 29),
                    walk=(12, 35, 37), sit=(15, 34, 41), sleep=(9, 26, 44)),
    "neptune": dict(lenses=[(25, 12), (36, 12)], bow=(17, 4),
                    hat=(21, 0), cups=(16, 41), mouth=(30, 22), neck=(22, 23), bell=(29, 29),
                    walk=(12, 35, 37), sit=(15, 34, 41), sleep=(9, 26, 44)),
}


def frames(pet):
    """Every frame of the pet, as its pose, number, body and head. The order is the app's."""
    bodies = {
        "walk": [pet.WALK_BODY_1, pet.WALK_BODY_2, pet.WALK_BODY_3, pet.WALK_BODY_4],
        "sit": [pet.SIT_BODY] * 4, "happy": [pet.SIT_BODY] * 4, "sleep": [pet.SLEEP_BODY_1, pet.SLEEP_BODY_2],
    }
    for pose, heights in HEAD_Y.items():
        for number, head_y in enumerate(heights):
            ear = pet.EAR_BOUNCE if pose == "walk" and number % 2 else pet.EAR_DOWN
            yield pose, number, stack([bodies[pose][number]]), stack(move([pet.HEAD, pet.EYES_OPEN, ear], y=head_y))


def behind(head, item):
    """Leaves out what the head hides."""
    return [["." if hidden != "." else letter for letter, hidden in zip(*rows)] for rows in zip(item, head)]


def band(body, head, start, letter, height):
    """A collar that follows the bottom of the head across the body."""
    bottoms = [max((y for y in range(FRAME_SIZE) if head[y][x] != "."), default=0) for x in range(FRAME_SIZE)]
    grid = stack([])
    for x in range(start, FRAME_SIZE - 2):
        top = max(bottoms[x - 2:x + 3]) + 1
        for y in range(top - 1, top + height):
            if y < FRAME_SIZE and body[y][x] not in ".O":
                grid[y][x] = letter(x, y)
    return grid


def collar(pet, fit, pose, number, body, head, own, letter, height=2, charm=None):
    """Something around the neck. `charm` is a drawing that hangs from it, in the place of the bell."""
    if pose == "sleep":
        return stack([])   # under the chin
    sitting = pose != "walk"
    if own:
        return behind(head, stack([pet.COLLAR[4 if sitting else number]]))
    grid = band(body, head, fit["neck"][sitting], letter, height)
    if charm:
        rows = charm.split()
        middle = fit["bell"][sitting] + 2
        if height > 2:   # a thick one would show on the far leg
            grid = [["." if x > middle + 4 else letter for x, letter in enumerate(row)] for row in grid]
        top = max(y for y in range(FRAME_SIZE) if grid[y][middle] != ".")
        for y, row in enumerate(rows, start=top):
            for x, colour in enumerate(row, start=middle - len(rows[0]) // 2):
                if colour != ".":
                    grid[y][x] = colour
    return behind(head, grid)


def sweater(fit, pose, number, body, head):
    left, right, hem = fit["sit" if pose == "happy" else pose]
    bob = -1 if pose == "walk" and number % 2 else 0
    grid = stack([])
    for y in range(TAIL_END, hem + bob + 1):
        for x in range(left, right + 1):
            if body[y][x] not in ".O":
                edge = y >= hem + bob - 1 or x <= left + 1
                grid[y][x] = "H" if edge else "L" if (y - bob) % 5 == 0 else "F"
    return behind(head, grid)


def on_head(layers, head_y):
    return stack(move(layers, y=head_y))


def glasses(fit, kind):
    left, right = fit["lenses"]
    lens = LENSES[kind]
    bridge = "F" * (right[0] - left[0] - 8)
    return [Layer(*left, lens), Layer(*right, lens), Layer(left[0] + 8, left[1] + (1 if kind == "sunglasses" else 3), bridge)]


def mouth_item(fit, item, number):
    x, y = fit["mouth"]
    sparkle = [Layer(x + 13, y - 1, SPARKLES[number % 2])] if item == "wand" else []
    return [Layer(x, y, MOUTH_ART[item]), *sparkle]


def headphones(fit):
    left, right = (x + 2 for x in fit["cups"])
    top, width = fit["hat"][1], right - left + 1
    arc = ["." * 4 + "O" * (width - 8) + "." * 4,
           "..OO" + "F" * (width - 8) + "OO..",
           ".OFF" + "O" * (width - 8) + "FFO.",
           "OFO" + "." * (width - 6) + "OFO",
           "OFO" + "." * (width - 6) + "OFO"]
    return [Layer(left, top, "\n".join(arc)), *(Layer(x, top + 5, CUP_ART) for x in fit["cups"])]


def hat(fit, kind, pose, number):
    x, y = fit["hat"]
    if kind == "headphones":
        return headphones(fit)
    swing = 1 if pose == "walk" and number % 2 else 0
    pompom = [Layer(x, y + 4 + swing, POMPOM_ART)] if kind == "santa" else []
    return [Layer(x, y + (1 if kind in ("crown", "flowers") else 0), HAT_ART[kind]), *pompom]


def draw(name):
    pet, fit = importlib.import_module("draw_" + name), FITS[name]
    palettes = {
        "bell": BELL, "rope": ROPE, "scarf": SCARF, "bandana": BANDANA, "bolt": BOLT, "bow": BOW, **MOUTH_ITEMS,
        **{f"glasses-{kind}": palette for kind, palette in GLASSES.items()},
        **{f"hat-{kind}": palette for kind, palette in HATS.items()},
        **{f"sweater-{kind}": palette for kind, palette in SWEATERS.items()},
    }
    items = {item: [] for item in palettes}
    bolt = Layer(fit["lenses"][1][0] - 4, fit["lenses"][1][1] - 7, BOLT_ART)
    for pose, number, body, head in frames(pet):
        def around_neck(own, letter, **more):
            return collar(pet, fit, pose, number, body, head, own, letter, **more)

        items["bell"].append(around_neck(name == "misty", lambda x, y: "R" if x % 4 == 0 else "V", charm=BELL_ART))
        items["rope"].append(around_neck(name == "cymbal", lambda x, y: "R" if (x - y) % 3 == 0 else "V"))
        items["scarf"].append(around_neck(False, lambda x, y: "R" if x % 6 < 2 else "V", height=4, charm=SCARF_END_ART))
        items["bandana"].append(around_neck(False, lambda x, y: "V", charm=BANDANA_ART))
        head_y = HEAD_Y[pose][number]
        items["bolt"].append(on_head([bolt], head_y))
        items["bow"].append(on_head([Layer(*fit["bow"], BOW_ART)], head_y))
        for kind in GLASSES:
            items[f"glasses-{kind}"].append(on_head(glasses(fit, kind), head_y))
        for item in MOUTH_ITEMS:   # put down for naps
            items[item].append(on_head([] if pose == "sleep" else mouth_item(fit, item, number), head_y))
        for kind in HATS:
            items[f"hat-{kind}"].append(on_head(hat(fit, kind, pose, number), head_y))
        for kind in SWEATERS:
            items[f"sweater-{kind}"].append(sweater(fit, pose, number, body, head))
    folder = OUTPUT / name / "wear"
    folder.mkdir(parents=True, exist_ok=True)
    for item, grids in items.items():
        (folder / f"{item}.png").write_bytes(png(grids, palettes[item]))
    print(f"Wrote Resources/sprites/{name}/wear")


if __name__ == "__main__":
    for name in FITS:
        draw(name)
