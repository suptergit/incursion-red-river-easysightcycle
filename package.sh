#!/bin/sh
# EasySightCycle 0.1.6 | suptergit | Implementation by Codex
set -eu
cd "$(dirname "$0")"
./test.sh
mod=Test_C/Binaries/Win64/ue4ss/Mods/EasySightCycle
mkdir -p dist
out=dist/Incursion-Red-River-EasySightCycle-0.1.6.zip
tmp=$(mktemp -d)
trap 'rmdir "$tmp"' EXIT
zip -Xq "$tmp/mod.zip" "$mod/enabled.txt" "$mod/Scripts/"*.lua "$mod/Scripts/defaults.ini"
unzip -tq "$tmp/mod.zip"
mv "$tmp/mod.zip" "$out"
