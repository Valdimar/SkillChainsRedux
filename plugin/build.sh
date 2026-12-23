#!/bin/sh
# Build libs/_skillchainsredux.dll: SkillchainsReduxModule.cpp plus nui (plugin/nui), one static 32-bit DLL.
# Unload the addon first (//lua unload skillchainsredux): the game locks a loaded DLL.
set -e
cd "$(dirname "$0")"
GXX="${NUI_GXX:-i686-w64-mingw32-g++}"
OUT="${NUI_OUT:-../libs/_skillchainsredux.dll}"
mkdir -p "$(dirname "$OUT")"
"$GXX" -std=c++17 -O2 -m32 -shared -Wall -Wextra -Inui \
    SkillchainsReduxModule.cpp nui/*.cpp exports.def \
    -o "$OUT" -s -static -static-libgcc -static-libstdc++
echo "built $OUT"
