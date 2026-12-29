#!/usr/bin/bash
# Stage "decky": Decky Loader and the plugins the image sets up on first boot, into /out:
#   /out/PluginLoader, /out/VERSION, /out/plugins/<folder>/ (unpacked, as Decky installs them)
# Release files are checked against the sha256 in stack.env. AnyAspectRatio's frontend is built from
# source with the Quick Access fixes of its pull request #31.
set -xeuo pipefail
# shellcheck source=/dev/null
source /ctx/stack.env

OUT=/out
W=/tmp/decky
# root's home (/var/roothome) and npm's global prefix (/usr/local -> /var/usrlocal) do not exist here
export HOME=/tmp/home npm_config_prefix=/tmp/npm-global PATH=/tmp/npm-global/bin:$PATH
mkdir -p "$HOME"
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

# AnyAspectRatio's Decky frontend from the pull request branch (only its folder is checked out)
A=$W/aar
git init -q "$A"
# a named remote: the partial fetch makes it the promisor that checkout gets the folder's files from
git -C "$A" remote add origin "$AAR_FRONTEND_REPO"
git -C "$A" sparse-checkout set AnyAspectRatioDecky
git -C "$A" fetch -q --depth 1 --filter=blob:none origin "$AAR_FRONTEND_COMMIT"
git -C "$A" checkout -q FETCH_HEAD
test -f "$A/AnyAspectRatioDecky/package.json"
npm install -g --silent pnpm@9.15.9
(cd "$A/AnyAspectRatioDecky" && pnpm install --frozen-lockfile && pnpm run build)
install -m 644 "$A/AnyAspectRatioDecky/dist/index.js" "$OUT/plugins/AnyAspectRatio/dist/index.js"
got=$(sha256sum "$OUT/plugins/AnyAspectRatio/dist/index.js" | cut -d' ' -f1)
[[ $got == "$AAR_FRONTEND_SHA256" ]] ||
    echo "::warning::AnyAspectRatio frontend sha256 $got differs from the tested build $AAR_FRONTEND_SHA256"

{
    echo "decky-loader: $DECKY_VERSION"
    for p in "$OUT"/plugins/*/; do
        echo "decky plugin $(basename "$p"): $(python3 -c 'import json,sys; print(json.load(open(sys.argv[1]))["version"])' "$p/package.json")"
    done
    echo "AnyAspectRatio frontend: ${AAR_FRONTEND_COMMIT:0:12} (index.js sha256 ${got:0:12})"
} >"$OUT/sources.txt"
