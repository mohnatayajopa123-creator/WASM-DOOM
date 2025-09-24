#!/bin/bash

echo "Building DOOM (Ultra Simple Version)..."

# Проверка Emscripten
if ! command -v emcc &> /dev/null; then
    echo "Error: Emscripten not found!"
    exit 1
fi

# Создание директорий
mkdir -p build_simple dist_simple

# Очистка старых файлов
rm -rf build_simple/* dist_simple/*

# Минимальные флаги для сборки без ASYNCIFY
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
-s ERROR_ON_UNDEFINED_SYMBOLS=0
-s ASSERTIONS=0
-s MODULARIZE=0
-s ENVIRONMENT=web
"

# Файлы для исключения
EXCLUDE_FILES="d_dedicated.c z_native.c net_server.c"

echo "Collecting source files..."
SOURCE_FILES=""

for file in src/*.c src/doom/*.c; do
    if [ -f "$file" ]; then
        basename_file=$(basename "$file")
        exclude=false
        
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
    -o build_simple/doom-simple.js

if [ $? -eq 0 ]; then
    echo "Build successful!"
    
    # Копирование файлов
    cp build_simple/doom-simple.js dist_simple/
    cp build_simple/doom-simple.wasm dist_simple/
    
    # Простой HTML
    cat > dist_simple/index.html << 'EOF'
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <title>DOOM Simple</title>
    <style>
        body { margin: 0; background: black; color: white; font-family: Arial; }
        #container { text-align: center; padding: 20px; }
        canvas { border: 1px solid #333; }
    </style>
</head>
<body>
    <div id="container">
        <h1>DOOM WebAssembly</h1>
        <canvas id="canvas" width="640" height="480"></canvas>
        <br><br>
        <div id="status">Loading...</div>
    </div>
    
    <script>
        var Module = {
            canvas: document.getElementById('canvas'),
            print: function(text) { console.log('[DOOM] ' + text); },
            printErr: function(text) { console.error('[DOOM] ' + text); },
            onRuntimeInitialized: function() {
                document.getElementById('status').innerHTML = 'Ready! Use WASD to move, Ctrl to shoot, Space for action';
                console.log('DOOM initialized successfully!');
            },
            onAbort: function(what) {
                console.error('DOOM aborted:', what);
                document.getElementById('status').innerHTML = 'Failed to load: ' + what;
            }
        };
    </script>
    <script src="doom-simple.js"></script>
</body>
</html>
EOF
    
    if [ -f "DOOM1.WAD" ]; then
        cp DOOM1.WAD dist_simple/
    fi
    
    if [ -f "src/default.cfg" ]; then
        cp src/default.cfg dist_simple/
    fi
    
    echo "Simple build complete! Files in dist_simple/"
    ls -la dist_simple/
else
    echo "Build failed!"
    exit 1
fi
