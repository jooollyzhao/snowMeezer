#!/bin/bash
set -eu
cd "$(dirname "$0")/.."
mkdir -p build
g++ -std=c++17 -Wall -Wextra -O2 tests/scene.cpp -o build/scene-test
./build/scene-test
