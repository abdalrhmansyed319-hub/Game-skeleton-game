#!/bin/sh
# Exports Windows and Linux builds with launchers into godot/build/ and zips them.
# Needs Godot 4.4.1 and its export templates installed.   GODOT=/path/to/godot tools/export_builds.sh
set -e
cd "$(dirname "$0")/.."
GODOT=${GODOT:-godot}
rm -rf build && mkdir -p build/windows build/linux
"$GODOT" --headless --import >/dev/null
"$GODOT" --headless --export-release "Windows Desktop" build/windows/LastShiftBelow.exe
"$GODOT" --headless --export-release "Linux" build/linux/LastShiftBelow.x86_64
cp tools/launchers/*.bat build/windows/
cp tools/launchers/*.sh build/linux/
chmod +x build/linux/*
(cd build/windows && zip -q -9 ../LastShiftBelow-windows.zip ./*)
(cd build/linux && zip -q -9 ../LastShiftBelow-linux.zip ./*)
ls -la build/*.zip
