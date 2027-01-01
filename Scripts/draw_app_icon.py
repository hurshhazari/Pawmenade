"""Draws the app icon from Misty's face. Run it to update Resources/AppIcon.icns. Needs macOS for iconutil."""
import subprocess
import tempfile
from pathlib import Path

from draw_misty import PALETTE, SHEETS
from sprites import OUTPUT, png

BACKGROUND = {"1": "#9AD0EC"}
# Image size: (face, whole-number scale). There is no 16 px image, because the face needs 18. macOS shrinks the next one.
SIZES = {32: ("icon", 1), 64: ("icon@2x", 1), 128: ("icon@2x", 2), 256: ("icon@2x", 5), 512: ("icon@2x", 10), 1024: ("icon@2x", 20)}
NAMES = {
    32: ["16x16@2x", "32x32"], 64: ["32x32@2x"], 128: ["128x128"], 256: ["128x128@2x", "256x256"],
    512: ["256x256@2x", "512x512"], 1024: ["512x512@2x"],
}


def tile(size):
    """A rounded square with the margins that macOS icons have."""
    margin, radius = round(size * 100 / 1024), size * 185 / 1024
    low, high = margin + radius, size - margin - radius

    def is_inside(x, y):
        if not (margin <= x < size - margin and margin <= y < size - margin):
            return False
        dx = max(low - x - 0.5, x + 0.5 - high, 0)
        dy = max(low - y - 0.5, y + 0.5 - high, 0)
        return dx * dx + dy * dy <= radius * radius

    return [["1" if is_inside(x, y) else "." for x in range(size)] for y in range(size)]


def draw(size):
    name, scale = SIZES[size]
    face = SHEETS[name][0]
    rows = [y for y, row in enumerate(face) if set(row) != {"."}]
    columns = [x for x in range(len(face)) if any(row[x] != "." for row in face)]
    left = (size - (columns[0] + columns[-1] + 1) * scale) // 2
    top = (size - (rows[0] + rows[-1] + 1) * scale) // 2
    grid = tile(size)
    for y in rows:
        for x in columns:
            if face[y][x] != ".":
                for row in grid[top + y * scale:top + (y + 1) * scale]:
                    row[left + x * scale:left + (x + 1) * scale] = face[y][x] * scale
    return grid


if __name__ == "__main__":
    with tempfile.TemporaryDirectory() as folder:
        iconset = Path(folder) / "AppIcon.iconset"
        iconset.mkdir()
        for size, names in NAMES.items():
            image = png([draw(size)], {**PALETTE, **BACKGROUND})
            for name in names:
                (iconset / f"icon_{name}.png").write_bytes(image)
        subprocess.run(["iconutil", "-c", "icns", iconset, "-o", OUTPUT.parent / "AppIcon.icns"], check=True)
    print("Wrote Resources/AppIcon.icns")
