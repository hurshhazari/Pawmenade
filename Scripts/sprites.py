"""Drawing tools shared by the draw_<pet>.py scripts. Only the standard library is needed.

Pets are drawn as text: each letter is one pixel, coloured by the pet's palette,
and "." is see-through.
"""
import struct
import zlib
from pathlib import Path
from typing import NamedTuple

OUTPUT = Path(__file__).resolve().parent.parent / "Resources" / "sprites"
FRAME_SIZE = 48
# How far down the head sits in each frame.
HEAD_Y = {"walk": (3, 2, 3, 2), "sit": (3, 3, 3, 3), "happy": (3, 3, 3, 3), "sleep": (19, 19)}


class Layer(NamedTuple):
    """A drawing and the position of its top-left pixel."""
    x: int
    y: int
    art: str


def move(layers, x=0, y=0):
    return [layer._replace(x=layer.x + x, y=layer.y + y) for layer in layers]


def stack(layers, size=FRAME_SIZE):
    """Stacks the layers, back to front, into a square grid of palette letters."""
    grid = [["."] * size for _ in range(size)]
    for layer in layers:
        for y, row in enumerate(layer.art.split(), start=layer.y):
            for x, letter in enumerate(row, start=layer.x):
                if letter != ".":
                    grid[y][x] = letter
    return grid


def sheets(head, eyes_open, eyes_shut, ear_down, ear_bounce, walk, sit, tail_middle, tail_up, tail_in,
           sleep, icon_small, icon_offset, icon_edges=()):
    """Builds every frame of a pet from its drawings."""
    def frame(*body, head_y, eyes=eyes_open, ear=ear_down):
        return stack([*body, *move([head, eyes, ear], y=head_y)])

    return {
        "walk": [
            frame(body, head_y=y, ear=ear)
            for body, y, ear in zip(walk, HEAD_Y["walk"], (ear_down, ear_bounce) * 2)
        ],
        "sit": [
            frame(sit, tail, head_y=y, eyes=eyes)
            for tail, y, eyes in zip((tail_middle, tail_middle, tail_up, tail_in), HEAD_Y["sit"], (eyes_open,) * 3 + (eyes_shut,))
        ],
        "happy": [
            frame(sit, tail, head_y=y, eyes=eyes_shut)
            for tail, y in zip((tail_middle, tail_up, tail_middle, tail_in), HEAD_Y["happy"])
        ],
        "sleep": [frame(body, head_y=y, eyes=eyes_shut) for body, y in zip(sleep, HEAD_Y["sleep"])],
        "icon": [stack([icon_small], 18)],
        "icon@2x": [stack(move([*icon_edges, head, eyes_open, ear_down], *icon_offset), 36)],
    }


def png(frames, palette):
    """Encodes square frames, side by side, as a transparent PNG."""
    size = len(frames[0])
    colours = {letter: bytes.fromhex(value[1:]) + b"\xff" for letter, value in palette.items()}
    colours["."] = bytes(4)
    pixels = b"".join(
        b"\0" + b"".join(colours[letter] for grid in frames for letter in grid[y])
        for y in range(size)
    )

    def chunk(kind, data):
        return struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))

    header = struct.pack(">IIBBBBB", size * len(frames), size, 8, 6, 0, 0, 0)
    return (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
            + chunk(b"IDAT", zlib.compress(pixels, 9)) + chunk(b"IEND", b""))


def write(pet, sheets, palette):
    """Writes each sheet to Resources/sprites/<pet>/<name>.png."""
    folder = OUTPUT / pet
    folder.mkdir(parents=True, exist_ok=True)
    for name, frames in sheets.items():
        (folder / f"{name}.png").write_bytes(png(frames, palette))
        print(f"Wrote Resources/sprites/{pet}/{name}.png")
