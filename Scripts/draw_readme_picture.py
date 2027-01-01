"""Draws the six pets side by side for the top of README.md. Run it to update docs/pets.png."""
import draw_cymbal
import draw_jupiter
import draw_leo
import draw_millie
import draw_misty
import draw_neptune
from sprites import OUTPUT, png

PETS = [(draw_misty, "sit"), (draw_leo, "walk"), (draw_millie, "happy"),
        (draw_cymbal, "sit"), (draw_jupiter, "walk"), (draw_neptune, "sit")]
SCALE = 3


def enlarge(frame, pet):
    """Scales the frame up. Each pet has its own palette, so its number becomes part of each colour's key."""
    return [[letter if letter == "." else f"{letter}{pet}" for letter in row for _ in range(SCALE)]
            for row in frame for _ in range(SCALE)]


if __name__ == "__main__":
    frames = [enlarge(script.SHEETS[pose][0], number) for number, (script, pose) in enumerate(PETS)]
    palette = {f"{letter}{number}": colour for number, (script, _) in enumerate(PETS) for letter, colour in script.PALETTE.items()}
    path = OUTPUT.parent.parent / "docs" / "pets.png"
    path.write_bytes(png(frames, palette))
    print("Wrote docs/pets.png")
