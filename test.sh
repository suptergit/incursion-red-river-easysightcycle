#!/bin/sh
# EasySightCycle 0.2.1 | suptergit | Implementation by Codex
set -eu
cd "$(dirname "$0")"
s=Test_C/Binaries/Win64/ue4ss/Mods/EasySightCycle/Scripts
for file in "$s"/*.lua tests/*.lua; do luac -p "$file"; done
lua tests/cycle.lua "$s"
lua tests/runtime.lua "$s"
tmp=$(mktemp -d)
trap 'rm -f "$tmp/Scripts/gameplay_settings.lua" "$tmp/Scripts/defaults.ini" "$tmp/settings.ini" "$tmp/settings.ini.tmp"; rmdir "$tmp/Scripts" "$tmp"' EXIT
mkdir "$tmp/Scripts"
cp "$s/gameplay_settings.lua" "$s/defaults.ini" "$tmp/Scripts/"
lua tests/settings.lua "$tmp"
