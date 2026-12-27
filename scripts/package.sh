#!/bin/sh
# Packs the built app as an IPA with a placeholder signature. Your sideloading tool signs it again.
set -eu
cd "$(dirname "$0")/../project"
VERSION=0.1.0
BUILT=local/build-ios/fifa17.app
[ -d "$BUILT" ] || { echo "Build the app first: $BUILT is missing." >&2; exit 1; }

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/Payload" local/ipa
app="$work/Payload/FIFA17.app"
cp -R "$BUILT" "$app"
for library in "$app"/Frameworks/*.dylib; do
  codesign --force --sign - "$library"
done
codesign --force --sign - --entitlements ios-app/App.entitlements "$app"
codesign --verify --deep --strict "$app"

ipa="$PWD/local/ipa/FIFA17-iOS-$VERSION.ipa"
rm -f "$ipa"
(cd "$work" && zip -qry "$ipa" Payload)
echo "$ipa"
