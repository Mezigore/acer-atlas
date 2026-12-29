#!/usr/bin/bash
# Build tools for every builder stage, installed once on a copy of the base image (the stage
# "builder" is never shipped). Building on the base image itself keeps the kernel headers and the
# libraries the same as in the final image.
set -xeuo pipefail

dnf5 -y install --setopt=install_weak_deps=False --skip-unavailable \
    gcc gcc-c++ make git-core curl unzip patch pkgconf-pkg-config \
    elfutils-libelf-devel \
    cargo rust clang-devel llvm-devel cmake \
    libevdev-devel systemd-devel libusb1-devel pciutils-devel glib2-devel speech-dispatcher-devel \
    meson ninja-build python3-mako python3-pyyaml python3-packaging python3-ply glslang bison flex \
    libdrm-devel expat-devel zlib-devel libzstd-devel \
    libX11-devel libxcb-devel libXext-devel libXrandr-devel libxshmfence-devel libXi-devel \
    wayland-devel wayland-protocols-devel libxkbcommon-devel libdisplay-info-devel \
    libclc libclc-devel spirv-tools-devel spirv-llvm-translator-devel \
    dbus-devel glfw-devel libglvnd-devel mesa-libGL-devel \
    nodejs nodejs-npm

KVER=$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -printf '%f\n')
[[ $(wc -w <<<"$KVER") == 1 ]] || { echo "expected one kernel, found: $KVER"; exit 1; }
[[ -f /usr/src/kernels/$KVER/Makefile ]] || { echo "kernel-devel for $KVER is missing in the base image"; exit 1; }
