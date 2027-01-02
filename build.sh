#!/bin/bash
# Builds Pawmenade from the Swift package and Resources.
#   bash build.sh           builds Pawmenade.app and opens it
#   bash build.sh app       only builds Pawmenade.app. Homebrew uses this. Passes other options to swift build.
#   bash build.sh release   checks the code and packs the source for a release. Doesn't touch the app.
#   bash build.sh dmg       packs the released version as a disk image for Apple silicon. Doesn't touch the app.
set -euo pipefail
cd "$(dirname "$0")"

APP=Pawmenade.app

build_app() {
    swift build -c release --product Pawmenade "$@"
    local binary
    binary="$(swift build -c release --show-bin-path "$@")/Pawmenade"

    rm -rf "$APP"
    mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
    cp "$binary" "$APP/Contents/MacOS/"
    cp Resources/Info.plist "$APP/Contents/"
    cp -R Resources/sprites Resources/AppIcon.icns "$APP/Contents/Resources/"
    codesign --force --sign - "$APP"
}

release() {
    local version tag archive sum
    version="$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
    tag="v$version"
    archive="pawmenade-$version.tar.gz"

    if [ -n "$(git status --porcelain)" ]; then
        echo "Commit or remove these changes first:" >&2
        git status --short >&2
        exit 1
    fi
    if git rev-parse -q --verify "refs/tags/$tag" > /dev/null; then
        echo "$tag already exists. Change the version in Resources/Info.plist." >&2
        exit 1
    fi

    swift test
    # Users build the source on their own Mac, so check that it compiles for both kinds.
    swift build -c release --product Pawmenade --arch arm64 --arch x86_64 -Xswiftc -warnings-as-errors

    git archive --prefix="pawmenade-$version/" -o "$archive" HEAD
    sum="$(shasum -a 256 "$archive" | cut -d ' ' -f 1)"
    cat <<END

Pawmenade $version is ready: $archive

1. Push the commit, then make the tag and a draft release:
   git tag $tag && git push origin $tag
   gh release create $tag $archive --draft --verify-tag --title "Pawmenade $version"
   bash build.sh dmg, then run the command it prints
2. Write the release notes on GitHub and publish the draft.
3. Change these lines in Formula/pawmenade.rb in the tap:
   url "https://github.com/hurshhazari/Pawmenade/releases/download/$tag/$archive"
   sha256 "$sum"
END
}

dmg() {
    local version tag image program
    version="$(plutil -extract CFBundleShortVersionString raw Resources/Info.plist)"
    tag="v$version"
    image="Pawmenade-$version-apple-silicon.dmg"

    if [ -n "$(git status --porcelain)" ]; then
        echo "Commit or remove these changes first:" >&2
        git status --short >&2
        exit 1
    fi
    if ! git rev-parse -q --verify "refs/tags/$tag" > /dev/null; then
        echo "$tag doesn't exist. Run bash build.sh release first." >&2
        exit 1
    fi
    # The download must be the same app as the published source.
    if ! git diff --quiet "$tag" -- Sources Package.swift Resources/Info.plist Resources/AppIcon.icns Resources/sprites; then
        echo "The app has changed since $tag. Change the version in Resources/Info.plist and release it first." >&2
        exit 1
    fi

    # Not local, because the trap runs after this function ends.
    stage="$(mktemp -d)"
    trap 'rm -rf "$stage"' EXIT
    APP="$stage/Pawmenade.app"
    program="$APP/Contents/MacOS/Pawmenade"
    build_app --arch arm64

    # Debug information holds the folder names of this Mac. Removing it breaks the signature, so sign again.
    strip -S "$program" 2> /dev/null
    codesign --force --sign - "$APP"
    if LC_ALL=C grep -aqF -e "$HOME" -e "$PWD" "$program"; then
        echo "The app still contains private folder names. Don't publish it." >&2
        exit 1
    fi
    codesign --verify --strict "$APP"
    [ "$(lipo -archs "$program")" = arm64 ]

    cp "Resources/How to open.txt" "$stage/"
    ln -s /Applications "$stage/Applications"
    # The temporary folder is private to this user, and the disk image keeps that.
    chmod 755 "$stage"
    rm -f "$image"
    # ponytail: needs a recent macOS on the release Mac only. Use hdiutil create to release from an older one.
    diskutil image create from --format ULFO --volumeName Pawmenade "$stage" "$image"
    cat <<END

$image is ready. Test it, then add it to the release:
   gh release upload $tag $image
END
}

case "${1:-}" in
"")
    build_app
    pkill -x Pawmenade || true
    open "$APP"
    echo "Done. Your pet is on the Dock. Quit from the pet's face in the menu bar."
    ;;
app)
    shift
    build_app "$@"
    ;;
release) release ;;
dmg) dmg ;;
*)
    echo "Usage: bash build.sh [app|release|dmg]" >&2
    exit 1
    ;;
esac
