#!/bin/bash
# Builds Pawmenade from the Swift package and Resources.
#   bash build.sh           builds Pawmenade.app and opens it
#   bash build.sh app       only builds Pawmenade.app. Homebrew uses this. Passes other options to swift build.
#   bash build.sh release   checks the code and packs the source for a release. Doesn't touch the app.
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
2. Write the release notes on GitHub and publish the draft.
3. Change these lines in Formula/pawmenade.rb in the tap:
   url "https://github.com/hurshhazari/Pawmenade/releases/download/$tag/$archive"
   sha256 "$sum"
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
*)
    echo "Usage: bash build.sh [app|release]" >&2
    exit 1
    ;;
esac
