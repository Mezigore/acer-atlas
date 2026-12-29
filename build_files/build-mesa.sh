#!/usr/bin/bash
# Stage "mesa": Mesa main's Intel Vulkan driver (ANV), the same options as the build that runs on the
# maintainer's Atlas 8. It is installed beside the system's Mesa, which keeps OpenGL, video and the
# 32-bit driver.
set -xeuo pipefail
# shellcheck source=/dev/null
source /ctx/stack.env

OUT=/out
SRC=/tmp/mesa
rm -rf "$OUT" "$SRC" && mkdir -p "$OUT"
git init -q "$SRC"
git -C "$SRC" fetch -q --depth 1 "$MESA_REPO" "$MESA_COMMIT"
git -C "$SRC" checkout -q FETCH_HEAD

meson setup "$SRC/build" "$SRC" --prefix=/usr \
    -Dlibdir=lib64/acer-atlas/mesa-main -Ddatadir=share/acer-atlas/mesa-main \
    -Dbuildtype=release -Db_ndebug=true \
    -Dvulkan-drivers=intel -Dgallium-drivers= -Dplatforms=x11,wayland \
    -Dglx=disabled -Degl=disabled -Dgles1=disabled -Dgles2=disabled -Dopengl=false \
    -Dllvm=enabled -Dmesa-clc=enabled -Dintel-rt=enabled \
    -Dvideo-codecs= -Dtools= -Dvulkan-layers=
ninja -C "$SRC/build"
DESTDIR=$OUT meson install -C "$SRC/build" --no-rebuild
test -f "$OUT/usr/lib64/acer-atlas/mesa-main/libvulkan_intel.so"
test -f "$OUT/usr/share/acer-atlas/mesa-main/vulkan/icd.d/intel_icd.x86_64.json"
echo "mesa: $(git -C "$SRC" log -1 --format='%h %cs %s')" >"$OUT/sources.txt"
