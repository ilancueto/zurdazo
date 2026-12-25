#!/bin/sh
# Exporta la versión web a build/web, con los datos del juego dentro de datos.js.
set -e
cd "$(dirname "$0")/.."
rm -rf build/web && mkdir -p build/web
godot --headless --import
godot --headless --export-release Web build/web/index.html
printf 'window.ZURDAZO_DATOS="%s";\n' "$(base64 -w0 build/web/index.pck)" > build/web/datos.js
rm build/web/index.pck
