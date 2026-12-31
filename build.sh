#!/bin/bash
# Builds DogPet.app from the Swift package and Resources, then opens it.
set -euo pipefail
cd "$(dirname "$0")"

APP=DogPet.app
swift build -c release --product DogPet
BINARY="$(swift build -c release --show-bin-path)/DogPet"

pkill -x DogPet || true
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp "$BINARY" "$APP/Contents/MacOS/"
cp Resources/Info.plist "$APP/Contents/"
cp -R Resources/sprites "$APP/Contents/Resources/"

codesign --force --sign - "$APP"
open "$APP"
echo "Done. Your pet is on the Dock. Quit from the pet's face in the menu bar."
