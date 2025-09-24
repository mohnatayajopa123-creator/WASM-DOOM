#!/bin/bash
echo "Building DOOM with embedded WAD..."

mkdir -p build_wad dist_wad
rm -rf build_wad/* dist_wad/*

# Копируем WAD в папку сборки
cp DOOM1.WAD build_wad/

EMCC_FLAGS="
-Os
-s WASM=1
-s ALLOW_MEMORY_GROWTH=1
-s INITIAL_MEMORY=67108864
-s USE_SDL=2
-s USE_SDL_MIXER=2
-s USE_SDL_NET=2
-s EXPORTED_RUNTIME_METHODS=['callMain','FS']
-s EXPORTED_FUNCTIONS=['_main']
--preload-file build_wad/DOOM1.WAD@DOOM1.WAD
"

# Сборка с встроенным WAD
emcc src/*.c src/doom/*.c $EMCC_FLAGS -I./src -I./src/doom -I./textscreen -I./pcsound -I./opl -o dist_wad/doom-wad.js

if [ $? -eq 0 ]; then
    echo "Build with WAD successful!"
    ls -la dist_wad/
else
    echo "Build failed!"
fi
