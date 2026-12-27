#!/bin/sh
# Creates project/: two ibuhs projects at fixed commits, with this port's patch and files on top.
set -eu
cd "$(dirname "$0")/.."
WWE=https://github.com/ibuhs/WWE2K17iOS.git
WWE_COMMIT=7371c899cb2d870a95f55f0c4ee85a971c82e60a
FIFA=https://github.com/ibuhs/Fifa19iOS.git
FIFA_COMMIT=c21ea0d731aaed756512f58110d0b5c886837642

if [ -e project ]; then
  echo "project/ already exists. Move it away first; it may hold your build and game files." >&2
  exit 1
fi
fifa=$(mktemp -d)
trap 'rm -rf "$fifa"' EXIT
git clone --quiet "$WWE" project
git -C project checkout --quiet "$WWE_COMMIT"
git clone --quiet "$FIFA" "$fifa/source"
git -C "$fifa/source" checkout --quiet "$FIFA_COMMIT"

# FIFA 17 loads three extra game libraries, like FIFA 19. These files know how to build them.
cp "$fifa/source/stage.py" project/
cp "$fifa/source/ios-app/CMakeLists.txt" project/ios-app/
cp "$fifa/source/fifa19_manifest.toml" project/fifa17_manifest.toml
rm project/wwe2k17_manifest.toml project/game_fixes.cpp project/README.md

git -C project apply "$PWD/patches/fifa17.patch"
cp src/ios-app/* project/ios-app/
mkdir -p project/local
cp -R assets/AppIcon.xcassets project/local/
echo "Ready: project/"
