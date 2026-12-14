set -eu
mkdir -p docs/vendor .build
cp node_modules/@breezystack/lamejs/dist/lamejs.iife.js docs/vendor/
cp node_modules/@breezystack/lamejs/LICENSE docs/vendor/lamejs.txt
cp node_modules/libflacjs/dist/libflac.min.wasm.{js,wasm} docs/vendor/
cp node_modules/libflacjs/LICENSE docs/vendor/flac.txt
cp docs/{compress.js,vendor/lamejs.iife.js,vendor/lamejs.txt,vendor/LGPL-3.txt} extension/
chmod 644 docs/vendor/*
(cd extension && zip -q -X ../.build/Piccolo-Chromium.zip manifest.json compress.js lamejs.iife.js lamejs.txt LGPL-3.txt discord.js)
