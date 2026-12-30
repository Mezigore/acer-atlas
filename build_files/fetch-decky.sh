#!/usr/bin/bash
# Stage "decky": Decky Loader and the plugins the image sets up on first boot, into /out:
#   /out/PluginLoader, /out/VERSION, /out/plugins/<folder>/ (unpacked, as Decky installs them)
# Release files are checked against the sha256 in stack.env.
set -xeuo pipefail
# shellcheck source=/dev/null
source /ctx/stack.env

OUT=/out
W=/tmp/decky
rm -rf "$OUT" "$W" && mkdir -p "$OUT/plugins" "$W"

fetch() { # url sha256 file
    curl -fsSL --retry 3 -o "$3" "$1"
    echo "$2  $3" | sha256sum -c -
}

fetch "$DECKY_URL" "$DECKY_SHA256" "$OUT/PluginLoader"
chmod 755 "$OUT/PluginLoader"
echo "$DECKY_VERSION" >"$OUT/VERSION"

fetch "$DECKY_ATLAS8_URL" "$DECKY_ATLAS8_SHA256" "$W/decky-atlas8.zip"
fetch "$DECKY_XESS_URL" "$DECKY_XESS_SHA256" "$W/decky-xess.zip"
fetch "$AAR_ZIP_URL" "$AAR_ZIP_SHA256" "$W/AnyAspectRatio.zip"
for z in decky-atlas8 decky-xess AnyAspectRatio; do
    unzip -q "$W/$z.zip" -d "$OUT/plugins"
    test -f "$OUT/plugins/$z/plugin.json"
done

{
    echo "decky-loader: $DECKY_VERSION"
    for p in "$OUT"/plugins/*/; do
        echo "decky plugin $(basename "$p"): $(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$p/package.json")"
    done
} >"$OUT/sources.txt"
