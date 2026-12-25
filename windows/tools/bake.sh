#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p build assets
sources=()
for f in ../mac/Sources/*.swift; do
    [[ "$f" == */main.swift ]] || sources+=("$f")
done
swiftc -swift-version 5 -O -whole-module-optimization -num-threads 6 -module-cache-path "$PWD/../mac/.cache" "${sources[@]}" tools/Bake.swift -o build/bake
./build/bake
