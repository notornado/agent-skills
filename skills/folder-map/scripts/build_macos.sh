#!/bin/bash
# Build a local, ad-hoc signed companion for one trusted, adjacent folder map.
set -euo pipefail
if [[ $# != 2 || $1 != *.html || $2 != *.app || ! -f $1 || -L $1 || -e $2 || -L $2 ]]; then
    echo 'Usage: build_macos.sh <existing-guide.html> <new-viewer.app>' >&2
    exit 1
fi
src="$(cd "$(dirname "$0")/../macos" && pwd -P)"
parent="$(cd "$(dirname "$1")" && pwd -P)"
[[ "$parent" == "$(cd "$(dirname "$2")" && pwd -P)" ]] || { echo 'The app and guide must be siblings.' >&2; exit 1; }
page="$(basename "$1")"
name="$(basename "$2" .app)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/folder-map.XXXXXXXX")"
trap 'rm -rf -- "$tmp"' EXIT
app="$tmp/Viewer.app"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$tmp/Guide.iconset"
info="$app/Contents/Info.plist"
plutil -create xml1 "$info"
put() { plutil -insert "$1" -string "$2" "$info"; }
put CFBundleIdentifier "local.foldermap.viewer.$(printf '%s' "$parent/$name" | shasum -a 256 | cut -c1-12)"
put CFBundleName "$name"
put CFBundleDisplayName "$name"
put CFBundleExecutable FolderMap
put CFBundlePackageType APPL
put CFBundleVersion 1
put CFBundleShortVersionString 1.0
put CFBundleIconFile Guide.icns
put GuidePage "$page"
plutil -insert NSHighResolutionCapable -bool true "$info"
xcrun swiftc -swift-version 5 -parse-as-library -O "$src/FolderMap.swift" -o "$app/Contents/MacOS/FolderMap"
xcrun swiftc "$src/Icon.swift" -o "$tmp/CreateIcon"
"$tmp/CreateIcon" "$tmp/Guide.iconset"
iconutil -c icns "$tmp/Guide.iconset" -o "$app/Contents/Resources/Guide.icns"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
[[ ! -e $2 && ! -L $2 ]] || exit 1
mv -n "$app" "$2"
[[ ! -e "$app" ]]
