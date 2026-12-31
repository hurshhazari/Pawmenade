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
GLASSES = {
    "O": "#14606a",  # frame, shaded
    "F": "#2fa7b0",  # frame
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
}

BELL_ART = """
.GGG.
GWGGG
GGGGG
GGYYG
.GGG.
"""
LENS_ART = """
.FFFFFF.
F......F
F......F
F......F
F......F
F......F
F......F
.OOOOOO.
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
#   neck        where the collar starts, for walking and sitting
#   bell        left edge of the bell, for walking and sitting
#   walk, sit, sleep
#               the sweater: left edge, right edge and lowest row
FITS = {
    "misty": dict(lenses=[(27, 8), (37, 8)], bow=(17, 1), neck=(26, 25), bell=(33, 33),
                  walk=(13, 35, 36), sit=(16, 34, 40), sleep=(9, 26, 44)),
    "leo": dict(lenses=[(26, 9), (36, 9)], bow=(14, 2), neck=(22, 22), bell=(29, 29),
                walk=(12, 34, 39), sit=(15, 33, 41), sleep=(9, 26, 44)),
    "millie": dict(lenses=[(26, 9), (35, 9)], bow=(16, 5), neck=(24, 24), bell=(29, 29),
                   walk=(12, 34, 39), sit=(15, 33, 41), sleep=(9, 26, 44)),
    "cymbal": dict(lenses=[(27, 9), (36, 9)], bow=(16, 3), neck=(20, 20), bell=(31, 31),
                   walk=(12, 36, 38), sit=(15, 34, 41), sleep=(9, 26, 44)),
    "jupiter": dict(lenses=[(25, 12), (36, 12)], bow=(17, 4), neck=(22, 23), bell=(29, 29),
                    walk=(12, 35, 37), sit=(15, 34, 41), sleep=(9, 26, 44)),
    "neptune": dict(lenses=[(25, 12), (36, 12)], bow=(17, 4), neck=(22, 23), bell=(29, 29),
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


def band(body, head, start, letter):
    """A collar two pixels high that follows the bottom of the head across the body."""
    bottoms = [max((y for y in range(FRAME_SIZE) if head[y][x] != "."), default=0) for x in range(FRAME_SIZE)]
    grid = stack([])
    for x in range(start, FRAME_SIZE - 2):
        top = max(bottoms[x - 2:x + 3]) + 1
        for y in range(top - 1, top + 2):
            if y < FRAME_SIZE and body[y][x] not in ".O":
                grid[y][x] = letter(x, y)
    return grid


def collar(pet, fit, pose, number, body, head, own, letter, bell):
    if pose == "sleep":
        return stack([])   # under the chin
    sitting = pose != "walk"
    if own:
        return behind(head, stack([pet.COLLAR[4 if sitting else number]]))
    grid = band(body, head, fit["neck"][sitting], letter)
    if bell:
        left = fit["bell"][sitting]
        top = max(y for y in range(FRAME_SIZE) if grid[y][left + 2] != ".")
        for y, row in enumerate(BELL_ART.split(), start=top):
            for x, colour in enumerate(row, start=left):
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


def draw(name):
    pet, fit = importlib.import_module("draw_" + name), FITS[name]
    left, right = fit["lenses"]
    bridge = Layer(left[0] + 8, left[1] + 3, "F" * (right[0] - left[0] - 8))
    glasses = [Layer(*left, LENS_ART), Layer(*right, LENS_ART), bridge]
    items = {item: [] for item in ["bell", "rope", "glasses", "bow", *(f"sweater-{colour}" for colour in SWEATERS)]}
    for pose, number, body, head in frames(pet):
        items["bell"].append(collar(pet, fit, pose, number, body, head, name == "misty",
                                    lambda x, y: "R" if x % 4 == 0 else "V", bell=True))
        items["rope"].append(collar(pet, fit, pose, number, body, head, name == "cymbal",
                                    lambda x, y: "R" if (x - y) % 3 == 0 else "V", bell=False))
        head_y = HEAD_Y[pose][number]
        items["glasses"].append(on_head(glasses, head_y))
        items["bow"].append(on_head([Layer(*fit["bow"], BOW_ART)], head_y))
        for colour in SWEATERS:
            items[f"sweater-{colour}"].append(sweater(fit, pose, number, body, head))
    palettes = {"bell": BELL, "rope": ROPE, "glasses": GLASSES, "bow": BOW}
    folder = OUTPUT / name / "wear"
    folder.mkdir(parents=True, exist_ok=True)
    for item, grids in items.items():
        palette = palettes.get(item) or SWEATERS[item.split("-")[1]]
        (folder / f"{item}.png").write_bytes(png(grids, palette))
    print(f"Wrote Resources/sprites/{name}/wear")


if __name__ == "__main__":
    for name in FITS:
        draw(name)
