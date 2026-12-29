#!/usr/bin/bash
# Stage "daemons": InputPlumber, PowerStation and steamos-manager from their upstream commit plus our
# pull requests (patches/<name>/), release builds, into /out.
set -xeuo pipefail
# shellcheck source=/dev/null
source /ctx/stack.env

OUT=/out
SRC=/tmp/src
# root's home in the base image is /var/roothome, which does not exist during the build
export HOME=/tmp/home CARGO_HOME=/tmp/cargo
mkdir -p "$HOME" "$CARGO_HOME"
rm -rf "$OUT" "$SRC" && mkdir -p "$OUT" "$SRC"

checkout() { # name repo commit: the commit plus patches/<name>/*.patch in $SRC/<name>
    local d=$SRC/$1
    git init -q "$d"
    git -C "$d" fetch -q --depth 1 "$2" "$3"
    git -C "$d" checkout -q FETCH_HEAD
    git -C "$d" -c user.name=acer-atlas -c user.email=acer-atlas@localhost am -q "/ctx/patches/$1"/*.patch
    local n
    n=$(find "/ctx/patches/$1" -name '*.patch' | wc -l)
    { echo "$1: upstream ${3:0:12} + $n patches:"; git -C "$d" log --reverse --format='  %s' -n "$n"; } | tee -a "$OUT/sources.txt"
}

checkout inputplumber "$INPUTPLUMBER_REPO" "$INPUTPLUMBER_BASE"
(cd "$SRC/inputplumber" && cargo build --release --locked)
install -m 755 "$SRC/inputplumber/target/release/inputplumber" "$OUT/inputplumber"

checkout powerstation "$POWERSTATION_REPO" "$POWERSTATION_BASE"
(cd "$SRC/powerstation" && cargo build --release --locked)
install -m 755 "$SRC/powerstation/target/release/powerstation" "$OUT/powerstation"
cp -r "$SRC/powerstation/rootfs/usr/share/powerstation/platform" "$OUT/powerstation-platform"

checkout steamos-manager "$STEAMOS_MANAGER_REPO" "$STEAMOS_MANAGER_BASE"
(cd "$SRC/steamos-manager" && cargo build --release --locked)
install -m 755 "$SRC/steamos-manager/target/release/steamos-manager" "$OUT/steamos-manager"
cp -r "$SRC/steamos-manager/data/devices" "$OUT/steamos-manager-devices"
