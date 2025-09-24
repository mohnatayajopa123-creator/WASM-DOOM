#!/bin/bash

echo "Building DOOM Mobile (Simple Version)..."

# Проверка Emscripten
if ! command -v emcc &> /dev/null; then
    echo "Error: Emscripten not found!"
    exit 1
fi

# Создание директорий
mkdir -p build_mobile dist_mobile

# Очистка старых файлов
rm -rf build_mobile/* dist_mobile/*

# Простые флаги для сборки
EMCC_FLAGS="
-Os
-s WASM=1
-s ALLOW_MEMORY_GROWTH=1
-s INITIAL_MEMORY=67108864
-s USE_SDL=2
-s USE_SDL_MIXER=2
-s USE_SDL_NET=2
-s ASYNCIFY=1
-s EXPORTED_RUNTIME_METHODS=['callMain','FS']
-s EXPORTED_FUNCTIONS=['_main']
-s ERROR_ON_UNDEFINED_SYMBOLS=0
-s ASSERTIONS=0
"

# Сбор исходников
echo "Collecting source files..."
SOURCE_FILES=""

# Файлы, которые нужно исключить (для серверной версии или конфликтующие)
EXCLUDE_FILES="d_dedicated.c z_native.c net_server.c"

for file in src/*.c src/doom/*.c; do
    if [ -f "$file" ]; then
        basename_file=$(basename "$file")
        exclude=false
        
        # Проверяем, не в списке ли исключений
        for exclude_file in $EXCLUDE_FILES; do
            if [ "$basename_file" = "$exclude_file" ]; then
                exclude=true
                break
            fi
        done
        
        if [ "$exclude" = false ]; then
            SOURCE_FILES="$SOURCE_FILES $file"
        fi
    fi
done

echo "Found $(echo $SOURCE_FILES | wc -w) source files"

# Компиляция
echo "Compiling..."
emcc $SOURCE_FILES \
    $EMCC_FLAGS \
    -I./src \
    -I./src/doom \
    -I./textscreen \
    -I./pcsound \
    -I./opl \
    -o build_mobile/doom-mobile.js

if [ $? -eq 0 ]; then
    echo "Build successful!"
    
    # Копирование файлов
    cp build_mobile/doom-mobile.js dist_mobile/
    cp build_mobile/doom-mobile.wasm dist_mobile/
    
    if [ -f "src/index_mobile.html" ]; then
        cp src/index_mobile.html dist_mobile/index.html
    fi
    
    if [ -f "DOOM1.WAD" ]; then
        cp DOOM1.WAD dist_mobile/
    fi
    
    if [ -f "src/default.cfg" ]; then
        cp src/default.cfg dist_mobile/
    fi
    
    echo "Files copied to dist_mobile/"
    echo "Build complete!"
else
    echo "Build failed!"
    exit 1
fi
