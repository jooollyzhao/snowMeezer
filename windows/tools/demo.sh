#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
ffmpeg -loglevel error -y -i assets/cast.png -pix_fmt bgra -f rawvideo build/cast.bgra
ffmpeg -loglevel error -y -i ../mac/Resources/snow.png -pix_fmt bgra -f rawvideo build/grain.bgra
c++ -O2 -std=c++17 tools/preview.cpp -o build/demo
input=(-loglevel error -y -f rawvideo -pixel_format bgra -video_size 2200x928 -framerate 15 -i -)
./build/demo 48 still | ffmpeg "${input[@]}" -vf 'scale=1100:464:flags=lanczos' -frames:v 1 build/preview.png
if [[ "$#" == 0 ]]; then
    ./build/demo 158 | ffmpeg "${input[@]}" -vf 'scale=1100:464:flags=lanczos' -pix_fmt yuv420p -crf 15 -movflags faststart build/windows.mp4
    ffmpeg -loglevel error -y -i build/windows.mp4 -filter_complex 'fps=12,scale=880:-2:flags=lanczos,split[a][b];[a]palettegen=stats_mode=diff[p];[b][p]paletteuse=dither=bayer:bayer_scale=3:diff_mode=rectangle' -loop 0 ../media/windows.gif
fi
