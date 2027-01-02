# Pawmenade

![Six pixel-art pets side by side: Misty, Leo, Millie, Cymbal, Jupiter and Neptune](docs/pets.png)

A small native macOS app that puts a pixel-art dog or cat at the bottom of your screen, on top of the Dock. Choose from six pets, all based on real ones, and show up to three together.

| | Pet | Habits |
| --- | --- | --- |
| ![](Resources/sprites/misty/icon@2x.png) | **Misty**, a Shih Tzu | The default pet |
| ![](Resources/sprites/leo/icon@2x.png) | **Leo**, a fluffy white dog | Takes it slowly |
| ![](Resources/sprites/millie/icon@2x.png) | **Millie**, a curly red-brown dog | Fast, and rarely sits for long |
| ![](Resources/sprites/cymbal/icon@2x.png) | **Cymbal**, a gold dog with a rope collar | Likes long rests |
| ![](Resources/sprites/jupiter/icon@2x.png) | **Jupiter**, a white cat with tabby, orange and black patches | Sometimes ignores you |
| ![](Resources/sprites/neptune/icon@2x.png) | **Neptune**, a white cat with one blue eye and one green-gold eye | Naps soonest, and ignores you more often |

![Misty sitting: four animation frames](Resources/sprites/misty/sit.png)

Pawmenade is at an early stage. It is written in Swift and AppKit, with no third-party dependencies.

## Install

You need macOS 12 or later. So far, Pawmenade has only been run on macOS 27, on Apple silicon. Use one of the two ways below, not both, or you can end up with two sets of pets.

### Download

For Macs with Apple silicon (M1 or later). You don't need any other tools.

1. Download the file ending in `apple-silicon.dmg` from the [latest release](https://github.com/hurshhazari/Pawmenade/releases/latest).
2. Open it, drag Pawmenade to Applications and open it from there. macOS says it can't check the app. Close the message, but don't move the app to the Trash.
3. Open **System Settings > Privacy & Security** and scroll down to **Security**. Next to Pawmenade, click **Open Anyway** and confirm.

macOS asks because Pawmenade is free and isn't notarized, which means Apple hasn't checked it. You do this once for each version. Only download Pawmenade from this page. Some work and school Macs don't allow **Open Anyway**.

To update, choose **Check for Updates…** in the menu. If there's a new version, quit Pawmenade, then repeat these steps and replace the old app.

To remove it, turn off **Open at login**, quit Pawmenade and move it from Applications to the Trash.

### Homebrew

With [Homebrew](https://brew.sh), run:

```bash
brew install hurshhazari/tap/pawmenade
open "$(brew --prefix pawmenade)/Pawmenade.app"
```

Homebrew builds the app on your Mac, so macOS opens it without a warning. The app stays in Homebrew's folder, not in Applications.

Homebrew needs Apple's Command Line Tools, and refuses to build if you have an Xcode that is too old for your macOS. This way also compiles for Intel Macs, but nobody has run Pawmenade on one.

To update, run the command below, then quit Pawmenade and open it again.

```bash
brew update && brew upgrade pawmenade
```

To remove it, turn off **Open at login**, quit Pawmenade and run:

```bash
brew uninstall pawmenade
```

### After an update or removal

After an update, check that **Open at login** is still on in Settings if you use it.

Your settings stay on the Mac when you update or remove Pawmenade. To delete them too, run `defaults delete io.github.hurshhazari.pawmenade`.

To see which version you have, choose **About Pawmenade** in the menu. Each version is listed under [Releases](https://github.com/hurshhazari/Pawmenade/releases). You can also [build it yourself](#build-and-run).

## What your pet does

- Strolls along the top of the Dock, stopping to sit and rest. If your Dock is hidden, your pet walks along the bottom of the screen and moves up when it opens. If it's on the left or right, your pet sits in the corner beside it.
- Keeps you company while you work. Start a focus session and your pet naps beside you, then walks around during your break. Click your pet to see how long is left.
- Falls asleep when you haven't touched the Mac for one to three minutes, depending on the pet.
- Shares the Dock with up to two others. Pets walk past each other, but find their own spots to rest.
- Hops and shows a speech bubble when you click. The cats sometimes just answer "...".
- Visits your other screens. Where two screens meet side by side, your pet sometimes walks across, jumping up or dropping down if one sits lower. On a screen without the Dock, pets walk along the bottom edge. If you disconnect a screen, its pets return to the Dock.
- Can be picked up and dropped with the mouse, including onto another screen. Let go mid-swing and your pet flies, bounces and shakes itself off.
- Greets you at different times of day.
- Reminds you to drink water, stretch or anything else you type, as often as you like.
- Dresses up as a wizard, for Christmas, as a rock star or however you like, with hats, glasses, scarves, sweaters and something to carry.
- Stays out of full-screen apps, and hides for an hour when you ask. Focus sessions keep running while your pet is hidden.
- Goes easy on your Mac. On the Apple silicon Mac used for testing, one napping pet takes about 0.1% of one processor core, and pets stop moving when something covers them.

### Playing

- **Stroke your pet** by moving the cursor back and forth over it, without clicking. Dogs never get tired of it. Jupiter has had enough after six strokes, and Neptune after three.
- **Give a Treat**, in the menu, drops a biscuit for your pets to race to. Neptune may turn it down.
- **Play Ball**, in the menu, brings out a ball. Drag it and let go mid-swing to throw it. Dogs bring it back, and cats just watch.

Pets also play by themselves now and then. They race from end to end, especially when a break starts. They meet nose to nose, and dogs may chase each other. Cats have been known to push a mug off the Dock; click the cat to stop it. When a focus session starts, two pets that go well together nap side by side. You can turn all of this off in Settings.

Games stop during focus sessions.

### Reminders

Add reminders in Settings, each with your own text and interval. When one is due, a pet hops and shows it in a speech bubble for 15 seconds. Click the pet to dismiss it sooner.

Reminders wait during focus sessions and appear at the break, one after the other. They also wait while your pets are hidden or covered by another app, and when you haven't touched the Mac for five minutes. One that waited appears once, however long you were away.

All intervals start again when Pawmenade opens.

### The menu

The **Pets** menu shows a single pet or a pair that goes well together. For any other mix, use Settings. Your saved presets are in this menu too.

To change pets, start or stop a focus session, hide your pet, open Settings or quit, click the pet's face in the menu bar or right-click the pet on the Dock.

## Settings

- **Pets.** Tick one to three pets to show them now. Click **Make Default** to have the same ones appear each time Pawmenade opens.
- **Playful surprises.** Turn this off to stop pets racing about, meeting and getting into mischief by themselves. Strokes, treats and the ball still work.
- **Presets.** Save the pets on screen under a name, with the settings and accessories of each. Pick the preset later to bring it all back. Saving with the same name replaces it. A preset doesn't include phrases, so using one never overwrites what you typed.

The **Each Pet** tab changes one pet at a time. Choose the pet next to **Change**.

- **Size and walking speed.** Every pet also has its own natural pace, so Millie is quicker than Neptune at the same speed.
- **Walk between screens.** Turn this off to keep the pet on its current screen. You can still drag it across. With the Dock on the left or right, pets don't cross by themselves.
- **Rests and nap delay.** Short halves the pet's usual time and long doubles it. Focus sessions and breaks stay the same.
- **Phrases.** Write what the pet says when clicked, one phrase on each line. Leave it empty for the pet's own phrases. The cats may still answer "...".

The **Wardrobe** tab dresses one pet at a time, and shows how it looks even if the pet isn't on screen.

| Place | Choices |
| --- | --- |
| Hat | Santa, wizard, party, crown, flowers, headphones |
| Glasses | Square, round, sunglasses, hearts |
| Mouth | Wand, rose |
| Neck | Bell, rope, scarf, bandana |
| Clothes | Red, blue or green sweater, Santa suit, wizard robe |
| Extras | Lightning bolt, bow |

- **Looks** puts on a whole outfit: Wizard, Christmas, Birthday, Royal or Rock Star. It replaces everything the pet wears, and no other settings.
- **Surprise Me** picks something at random for each place.
- **Take Everything Off** leaves only the pet's own collar. Misty starts with a bell and Cymbal with a rope. To take those off too, set **Neck** to None.

Hats cover the lightning bolt. While a pet naps, its collar or scarf is hidden and it puts down what it carries. The menu bar icon doesn't change.

The **Reminders** tab holds up to 10 reminders. Each has a switch, a text of up to 40 characters, and an interval from 5 minutes to 8 hours. Changing the interval, or switching a reminder on, starts its interval again.

The **General** tab has the rest.

- **Focus and break times.** The defaults are 25 and 5 minutes.
- **Mute sounds.** A short sound plays when a focus session or break ends, and a softer one with each reminder, unless you mute them.
- **Dock width.** macOS doesn't tell apps how wide the Dock is, so Pawmenade estimates it. Adjust this if your pet stops short of the Dock's ends or walks past them.
- **Open at login.** Needs macOS 13 or later.

Settings are saved on your Mac.

## Build and run

You need:

- macOS 12 or later.
- Swift 5.7 or later, from Xcode or Apple's Command Line Tools. To install the tools, run `xcode-select --install`.

From the project folder, run:

```bash
bash build.sh
```

This builds `Pawmenade.app` and opens it. If Pawmenade is already running, the script closes it first.

To run the tests, which need the full Xcode app:

```bash
swift test
```

## Privacy

Pawmenade has no accounts or analytics. It uses the network only when you choose **Check for Updates…**, which asks GitHub for the latest version. That request contains nothing about you, your pets or your settings, but GitHub sees your IP address, as with any website. To know when to nap, it asks macOS how long it has been since the last input. It doesn't read what you type in other apps. Your reminders and phrases are saved only on your Mac. To find the Dock's edges, it reads the Dock's settings and counts the open apps. It follows the cursor to notice strokes over your pet, and to tell when a hidden Dock opens. None of this needs special permission.

## Project files

| Path | Purpose |
| --- | --- |
| `Sources/Pawmenade/` | The app: window, menu, drawing and mouse input |
| `Sources/PawmenadeCore/` | The pets and their behaviour, kept separate from the interface so it can be tested |
| `Tests/PawmenadeCoreTests/` | Unit tests for the behaviour |
| `Resources/` | `Info.plist`, the app icon and the sprites of the pets and toys, copied into the app at build time, and the instructions that go in the download |
| `Scripts/` | One drawing script for each pet, one each for the toys, the accessories, the app icon and the picture above, and the tools they share |
| `build.sh` | Builds, signs (ad hoc) and opens the app. `bash build.sh release` packs the source for a release, and `bash build.sh dmg` makes the download. |

Animation speed and other values that aren't in Settings are in `Sources/Pawmenade/Configuration.swift`. Each pet's habits are in `Sources/PawmenadeCore/PetProfile.swift`. Run `bash build.sh` again after changing them.

## Changing how a pet looks

Each pet is drawn by its own script, such as `Scripts/draw_misty.py`, which writes the PNG files the app uses. You only need the scripts to change how a pet looks: the finished PNG files are included, and the app never runs Python.

1. Edit the pet's script.
2. Redraw the sprites and rebuild the app:

   ```bash
   python3 Scripts/draw_misty.py
   bash build.sh
   ```

The scripts need Python 3 and no extra packages.

- **To change a colour**, edit `PALETTE`. The change applies to every frame.
- **To change a shape**, edit the text drawings, where each letter is one pixel. The head, eyes and ears are shared between frames, so most changes to the face are made once. The small menu bar icon, `ICON_SMALL`, is drawn separately.
- **To change how the frames are put together**, edit `sheets` in `Scripts/sprites.py`. It applies to every pet.

Make changes in the scripts, not in the PNG files, because running a script overwrites them.

### Changing accessories

`Scripts/draw_accessories.py` draws every accessory for every pet. The art and colours are at the top, and `FITS` says where things go on each pet. Clothes are made from the shape of the pet's body, so a new one only needs its colours. Hats cover the forehead, because there is hardly any room above the head. To add an item, also add it to its list in `Sources/PawmenadeCore/PetStyle.swift`.

Run it after changing an accessory, and after changing the shape of a pet:

```bash
python3 Scripts/draw_accessories.py
```

### Adding a pet

1. Copy one of the scripts, change the drawings, and change the name in its last line. Run it to create `Resources/sprites/<name>/`.
2. Add the pet to `PetProfile.all` in `Sources/PawmenadeCore/PetProfile.swift`, using the folder name as its `id`. Its speed, rest times, nap delay and phrases are set there too, along with how it takes to strokes, treats and racing about. The pairs in the menu are in `PetProfile.pairs`.
3. Add the pet to `FITS` in `Scripts/draw_accessories.py` and run that script.
4. Run `swift test`, which checks that every pet has all its images and accessories, then `bash build.sh`.

### Using your own sprites

You can also replace the files in a pet's folder with your own art:

| File | Frames | Size | Shows |
| --- | --- | --- | --- |
| `walk.png` | 4 | 192 × 48 px | Walking |
| `sit.png` | 4 | 192 × 48 px | Sitting, wagging and blinking |
| `happy.png` | 4 | 192 × 48 px | Enjoying a stroke or a treat |
| `sleep.png` | 2 | 96 × 48 px | Sleeping |
| `icon.png` | 1 | 18 × 18 px | Face in the menu bar |
| `icon@2x.png` | 1 | 36 × 36 px | The same face, for Retina displays |

For the walk, sit, happy and sleep files:

- Put the frames side by side in one row. Each frame must be a square as tall as the image.
- Draw the pet facing right. The app flips it when it walks left.
- Use a transparent background, with the paws on the bottom row of pixels.
- Keep frames at 48 × 48 px. They are shown at 48, 96 or 144 points, so other sizes may look uneven.

Accessories are in the pet's `wear` folder. Each is one 672 × 48 px strip with the frames of walk, sit, happy and sleep in that order, drawn over the pet. If your art has a different shape, they won't line up: take them off in Settings.

If a file is missing, the app uses a simple built-in dog for that pose, or 🐕 for the menu bar icon.

## Contributing

To see a surprise without waiting for one, quit the app and run `open Pawmenade.app --args -surprise zoomies`. You can also use `crime`, which needs a cat, or `meeting`, which needs two pets. To choose the pets, add `-defaultPets '(misty, jupiter)'`.

Before opening a pull request, run `swift test`, then `bash build.sh`, and try your change in the running app. Please describe what you checked by hand. Don't commit `Pawmenade.app` or personal photos. GitHub builds and tests each pull request.

## License

The code is under the [MIT license](LICENSE). The pet art isn't: the pets are drawn from real ones, and their art is all rights reserved. [LICENSE-ART.md](LICENSE-ART.md) says what you may do with it.
