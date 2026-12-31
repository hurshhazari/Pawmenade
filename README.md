# DogPet

A small native macOS app that puts Misty, a pixel-art Shih Tzu, at the bottom of your screen, on top of the Dock.

![Misty sitting: four animation frames](Resources/sprites/sit.png)

DogPet is at an early stage. It is written in Swift and AppKit, with no third-party dependencies.

## What Misty does

- Strolls along the top of the Dock, stopping to sit and rest. If your Dock is hidden, she walks along the bottom of the screen and moves up when it opens. If it's on the left or right, she sits in the corner beside it.
- Keeps you company while you work. Start a focus session and she naps beside you, then walks around during your break. Click her to see how long is left.
- Falls asleep when you haven't touched the Mac for two minutes.
- Hops and shows a speech bubble when you click her.
- Can be picked up and dropped with the mouse.
- Greets you at different times of day.
- Stays out of full-screen apps, and hides for an hour when you ask. Focus sessions keep running while she's hidden.

To start or stop a focus session, hide her, open Settings or quit, click Misty's face in the menu bar or right-click her on the Dock.

## Settings

- **Size and walking speed.**
- **Focus and break times.** The defaults are 25 and 5 minutes.
- **Mute sounds.** A short sound plays when a focus session or break ends, unless you mute it.
- **Dock width.** macOS doesn't tell apps how wide the Dock is, so DogPet estimates it. Adjust this if Misty stops short of the Dock's ends or walks past them.
- **Open at login.** Needs macOS 13 or later.

Settings are saved on your Mac.

## Build and run

You need:

- macOS 12 or later. So far, DogPet has only been run on macOS 27, on Apple silicon.
- Swift 5.7 or later, from Xcode or Apple's Command Line Tools. To install the tools, run `xcode-select --install`.

From the project folder, run:

```bash
bash build.sh
```

This builds `DogPet.app` and opens it. If DogPet is already running, the script closes it first.

To run the tests, which need the full Xcode app:

```bash
swift test
```

## Privacy

DogPet makes no network requests and has no accounts or analytics. To know when to nap, it asks macOS how long it has been since the last input. It doesn't read what you type. To find the Dock's edges, it reads the Dock's settings and counts the open apps. This needs no special permission.

## Project files

| Path | Purpose |
| --- | --- |
| `Sources/DogPet/` | The app: window, menu, drawing and mouse input |
| `Sources/DogPetCore/` | The dog's behaviour, kept separate from the interface so it can be tested |
| `Tests/DogPetCoreTests/` | Unit tests for the behaviour |
| `Resources/` | `Info.plist` and Misty's sprites, copied into the app at build time |
| `Scripts/draw_misty.py` | Draws the sprites |
| `build.sh` | Builds, signs (ad hoc) and opens the app |

The nap delay, animation speed and other values that aren't in Settings are in `Sources/DogPet/Configuration.swift`. Run `bash build.sh` again after changing them.

## Changing Misty's look

Misty is drawn by `Scripts/draw_misty.py`, which writes the PNG files the app uses. You only need it to change how she looks: the finished PNG files are included, and the app never runs Python.

1. Edit `Scripts/draw_misty.py`.
2. Redraw the sprites and rebuild the app:

   ```bash
   python3 Scripts/draw_misty.py
   bash build.sh
   ```

The script needs Python 3 and no extra packages.

- **To change a colour**, edit `PALETTE`. For example, `V` is the collar and `G` is the bell. The change applies to every frame.
- **To change a shape**, edit the text drawings, where each letter is one pixel. The head, eyes and ears are shared between frames, so most changes to her face are made once. The small menu bar icon, `ICON_SMALL`, is drawn separately.
- **To change or add frames**, edit `SHEETS`. The app counts the frames by itself.

Make changes in the script, not in the PNG files, because running it overwrites them.

### Using your own sprites

You can also replace the files in `Resources/sprites/` with your own art:

| File | Frames | Size | Shows |
| --- | --- | --- | --- |
| `walk.png` | 4 | 192 × 48 px | Walking |
| `sit.png` | 4 | 192 × 48 px | Sitting, wagging and blinking |
| `sleep.png` | 2 | 96 × 48 px | Sleeping |
| `icon.png` | 1 | 18 × 18 px | Face in the menu bar |
| `icon@2x.png` | 1 | 36 × 36 px | The same face, for Retina displays |

For the walk, sit and sleep files:

- Put the frames side by side in one row. Each frame must be a square as tall as the image.
- Draw the dog facing right. The app flips it when it walks left.
- Use a transparent background, with the paws on the bottom row of pixels.
- Keep frames at 48 × 48 px. They are shown at 96 points, so other sizes may look uneven.

If a file is missing, the app uses a simple built-in dog for that pose, or 🐕 for the menu bar icon.

## Contributing

Before opening a pull request, run `swift test`, then `bash build.sh`, and try your change in the running app. Please describe what you checked by hand. Don't commit `DogPet.app` or personal photos.

## License

No license has been chosen yet.
