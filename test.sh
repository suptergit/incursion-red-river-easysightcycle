#!/bin/sh
# EasySightCycle 0.1.2 | suptergit | Implementation by Codex
set -eu
cd "$(dirname "$0")"
s=Test_C/Binaries/Win64/ue4ss/Mods/EasySightCycle/Scripts
for file in "$s"/*.lua tests/*.lua; do luac -p "$file"; done
lua tests/cycle.lua "$s"
lua tests/runtime.lua "$s"
