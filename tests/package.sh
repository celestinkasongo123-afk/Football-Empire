#!/bin/bash
# Linux release packaging with official templates already installed.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
out=$(mktemp -d "$PWD/build/windows.XXXXXX")
name=FootballEmpire-Windows.zip
godot --headless --import > "$out/import.log" 2>&1
godot --headless --export-release 'Windows Desktop' "$out/FootballEmpire.exe" > "$out/export.log" 2>&1
file "$out/FootballEmpire.exe" | grep 'PE32+.*x86-64'
objdump -h "$out/FootballEmpire.exe" | grep pck
mkdir "$out/stage"
cp "$out/FootballEmpire.exe" licenses/*.txt data/club_art.json README.md FEATURES.md BUGS.md DATA_SOURCES.md "$out/stage/"
# 7-Zip packs plain ZIP files about three percent tighter than zip does.
if command -v 7z >/dev/null; then
  (cd "$out/stage" && 7z a -tzip -mx=9 -mfb=258 -mpass=15 -bso0 -bsp0 "$out/$name" ./*)
else
  (cd "$out/stage" && zip -q9 "$out/$name" ./*)
fi
# GitHub refuses files above 100 MiB.
[ "$(stat -c %s "$out/$name")" -lt 104857600 ] || { echo "Package is too large: $(stat -c %s "$out/$name") bytes"; exit 1; }
unzip -t "$out/$name"
unzip -q "$out/$name" -d "$out/unpacked"
cmp "$out/FootballEmpire.exe" "$out/unpacked/FootballEmpire.exe"
godot --headless --main-pack "$out/unpacked/FootballEmpire.exe" --quit-after 3 > "$out/boot.log" 2>&1
godot --headless --main-pack "$out/unpacked/FootballEmpire.exe" --script "$PWD/tests/packtest.gd" --quit-after 300 --fixed-fps 60 > "$out/smoke.log" 2>&1
cat "$out/smoke.log"
grep -q "Embedded match running with 22 players" "$out/smoke.log"
if grep -E 'ERROR:' "$out"/*.log; then exit 1; fi
cp "$out/$name" build/
sha256sum "build/$name"
