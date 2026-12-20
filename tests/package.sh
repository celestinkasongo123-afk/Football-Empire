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
zip -6j "$out/$name" "$out/FootballEmpire.exe" licenses/*.txt data/club_art.json README.md FEATURES.md BUGS.md DATA_SOURCES.md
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
