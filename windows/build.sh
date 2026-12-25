#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p build
prefix=x86_64-w64-mingw32-
if ! command -v "${prefix}g++" >/dev/null; then prefix=""; fi
"${prefix}windres" -I . resources.rc -O coff -o build/resources.o
"${prefix}g++" -std=c++17 -O2 -Wall -Wextra -municode -mwindows -DUNICODE -D_UNICODE \
  -finput-charset=UTF-8 -static -s -Wl,--no-insert-timestamp -o build/snowMeezer.exe \
  src/desktop.cpp build/resources.o -lwindowscodecs -lshcore -ldwmapi -lshell32 -lole32 -luuid -lgdi32 -luser32
