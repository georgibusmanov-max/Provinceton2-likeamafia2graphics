#!/bin/bash
set -euo pipefail
mkdir -p "$RUNNER_TEMP/p2-tools"
cd "$RUNNER_TEMP/p2-tools"
curl -fsSL --retry 2 --max-time 160 'https://github.com/godotengine/godot-builds/releases/download/4.6.3-stable/Godot_v4.6.3-stable_linux.x86_64.zip' -o godot.zip
echo 'd0bc2113065e481c9c2c2b2c37daa4e8be3fe9e27f0ab9ab0b6096e9a37907f3  godot.zip' | sha256sum -c -
unzip -oq godot.zip
{
  echo "GODOT=$PWD/Godot_v4.6.3-stable_linux.x86_64"
  echo "BLENDER=/usr/bin/blender"
  icd=$(find /usr/share/vulkan/icd.d -name 'lvp_icd*.json' -print -quit)
  test -n "$icd"
  echo "VK_DRIVER_FILES=$icd"
  echo "LP_NUM_THREADS=3"
  echo "PYTHONPATH=/usr/lib/python3/dist-packages"
} >>"$GITHUB_ENV"

