#!/bin/bash
echo "Building DOOM with embedded WAD (fixed)..."
mkdir -p build_wad dist_wad
rm -rf build_wad/* dist_wad/*
cp DOOM1.WAD build_wad/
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
--preload-file build_wad/DOOM1.WAD@DOOM1.WAD
"

emcc $SOURCE_FILES \
    $EMCC_FLAGS \
    -I./src \
    -I./src/doom \
    -I./textscreen \
    -I./pcsound \
    -I./opl \
    -o dist_wad/doom-wad.js
if [ $? -eq 0 ]; then
    echo "Build with embedded WAD successful!"
cat > dist_wad/index.html << 'HTML_EOF'
<!DOCTYPE html>
<html>
<head>
    <meta charset="utf-8">
    <title>DOOM with embedded WAD</title>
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
            arguments: ['-iwad', 'DOOM1.WAD'],
            print: function(text) { console.log('[DOOM] ' + text); },
            printErr: function(text) { console.error('[DOOM] ' + text); },
            setStatus: function(text) {
                if (text === '') {
                    document.getElementById('status').innerHTML = 'Ready! Use WASD to move, Ctrl to shoot';
                } else {
                    document.getElementById('status').innerHTML = text;
                }
            },
            onRuntimeInitialized: function() {
                console.log('DOOM initialized with embedded WAD!');
            }
        };
    </script>
    <script src="doom-wad.js"></script>
</body>
</html>
HTML_EOF
    
    ls -la dist_wad/
else
    echo "Build failed!"
fi
