#!/usr/bin/env bash
set -euo pipefail
repo_root="$(cd "$(dirname "$0")/../.." && pwd)"
cd "$repo_root"
app="build/ios/LxMusicMobile.xcarchive/Products/Applications/LxMusicMobile.app"
test -d "$app"
test -s "$app/main.jsbundle"
test -s "$app/LXMusicNative.bundle/user-api-preload.js"
test -s "$app/LXMusicNative.bundle/icomoon.ttf"
platform="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleSupportedPlatforms:0' "$app/Info.plist")"
[[ "$platform" == 'iPhoneOS' ]] || { echo 'Expected a device build, not a simulator build' >&2; exit 1; }
executable="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleExecutable' "$app/Info.plist")"
lipo -verify_arch arm64 "$app/$executable"
# Work in a new directory instead of deleting a previous Payload or build.
staging="$(mktemp -d "$repo_root/build/ios/package.XXXXXX")"
mkdir -p "$staging/Payload"
ditto "$app" "$staging/Payload/LxMusicMobile.app"
(cd "$staging" && ditto -c -k --keepParent Payload "$repo_root/build/ios/LX-Music-unsigned.ipa")
echo 'Created build/ios/LX-Music-unsigned.ipa (requires re-signing before installation)'
