#!/usr/bin/bash
# Stage "mangoapp": Steam's performance overlay (MangoHud's mangoapp) with the Atlas fan speeds and
# without the zeros an Intel iGPU cannot report. Same options as the build on the maintainer's Atlas.
# Runs on plain Fedora of the same release as the base image: Bazzite excludes Fedora's Mesa packages,
# and GLFW's development package needs Fedora's GLU. The libraries it links (GLFW, libglvnd, X11,
# Wayland) are in the base image; the final stage checks that.
# wlr-protocols comes from Fedora: MangoHud's fallback downloads it from gitlab.freedesktop.org,
# whose bot protection can answer a CI runner with a page instead of the archive.
set -xeuo pipefail
dnf5 -y install --setopt=install_weak_deps=False gcc-c++ git-core meson ninja-build python3-mako \
    glslang glfw-devel libglvnd-devel libX11-devel libXi-devel wayland-devel libxkbcommon-devel \
    wayland-protocols-devel dbus-devel libdrm-devel vulkan-loader-devel \
    gperf mesa-libgbm-devel libxcb-devel yaml-cpp-devel libcap-devel libstdc++-static \
    wlr-protocols-devel
# shellcheck source=/dev/null
source /ctx/stack.env

OUT=/out
SRC=/tmp/mangohud
rm -rf "$OUT" "$SRC" && mkdir -p "$OUT"
git init -q "$SRC"
git -C "$SRC" fetch -q --depth 1 "$MANGOHUD_REPO" "$MANGOHUD_BASE"
git -C "$SRC" checkout -q FETCH_HEAD
git -C "$SRC" -c user.name=acer-atlas -c user.email=acer-atlas@localhost am -q /ctx/patches/mangohud/*.patch

meson setup "$SRC/build" "$SRC" --prefix=/usr \
    -Dmangoapp=true -Dmangohudctl=false -Dmangoplot=disabled -Dtests=disabled -Dinclude_doc=false \
    -Dwith_nvml=disabled -Dwith_xnvctrl=disabled -Dwith_x11=enabled -Dwith_wayland=enabled \
    -Dwith_dbus=enabled -Duse_system_spdlog=disabled -Ddynamic_string_tokens=true
ninja -C "$SRC/build" src/mangoapp
install -m 755 "$SRC/build/src/mangoapp" "$OUT/mangoapp"
n=$(find /ctx/patches/mangohud -name '*.patch' | wc -l)
{ echo "mangoapp: MangoHud ${MANGOHUD_BASE:0:12} + $n patches:"; git -C "$SRC" log --reverse --format='  %s' -n "$n"; } >"$OUT/sources.txt"
