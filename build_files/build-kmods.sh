#!/usr/bin/bash
# Stage "kmods": builds the Atlas 8 kernel modules for the base image's kernel into /out.
#
# Our own drivers (complete sources in kernel/) must build: a failure stops the image build, and
# users stay on the last image that worked. The in-tree drivers with our patch (intel-hid,
# ucsi_acpi) are rebuilt from the OGC source of this exact kernel; if that source or the patch does
# not fit, the image keeps the stock driver for that one and says so in /out/modules.txt (a copy
# taken from another kernel could disagree with this kernel's headers).
set -euo pipefail
# shellcheck source=/dev/null
source /ctx/stack.env

KVER=$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -printf '%f\n')
KDIR=/usr/src/kernels/$KVER
OUT=/out
W=/tmp/kmods
rm -rf "$W" "$OUT" && mkdir -p "$W" "$OUT"

note() { echo "$*" | tee -a "$OUT/modules.txt"; }

build() { # module: kernel/<module> copied to $W/<module>, which builds <module>.ko
    local m=$1
    if make -C "$KDIR" M="$W/$m" modules >"$W/$m.log" 2>&1; then
        install -m 644 "$W/$m/$m.ko" "$OUT/"
        note "$m: built for $KVER"
    else
        cat "$W/$m.log" >&2
        return 1
    fi
}

for m in acer-wmi acer-wmi-battery hid-acer-ec; do
    cp -r "/ctx/kernel/$m" "$W/"
    build "$m"
done

# 7.3.9-ogc2.1.fc45.x86_64 -> v7.3.9-ogc2
TAG=$(sed -nE 's/^([0-9]+\.[0-9]+\.[0-9]+)-(ogc[0-9]+)\..*$/v\1-\2/p' <<<"$KVER")
RAW=$OGC_RAW/$TAG/drivers

prepare_intel-hid() {
    local d=$W/intel-hid
    mkdir -p "$d" &&
        curl -fsSL -o "$d/hid.c" "$RAW/platform/x86/intel/hid.c" &&
        curl -fsSL -o "$d/dual_accel_detect.h" "$RAW/platform/x86/dual_accel_detect.h" &&
        (cd "$d" && GIT_CEILING_DIRECTORIES=$W git apply -p5 /ctx/kernel/intel-hid/ogc-7.3.9.diff &&
            GIT_CEILING_DIRECTORIES=$W git apply -p5 /ctx/kernel/intel-hid/ogc-7.3.9-2-tap.diff) &&
        sed -i 's|#include "../dual_accel_detect.h"|#include "dual_accel_detect.h"|' "$d/hid.c" &&
        grep -q power_button_tap_table "$d/hid.c" &&
        printf 'obj-m += intel-hid.o\nintel-hid-y := hid.o\n' >"$d/Makefile"
}

prepare_ucsi_acpi() {
    local d=$W/ucsi_acpi
    mkdir -p "$d" &&
        curl -fsSL -o "$d/ucsi_acpi.c" "$RAW/usb/typec/ucsi/ucsi_acpi.c" &&
        curl -fsSL -o "$d/ucsi.h" "$RAW/usb/typec/ucsi/ucsi.h" &&
        (cd "$d" && GIT_CEILING_DIRECTORIES=$W git apply -p5 /ctx/kernel/ucsi_acpi/usb-next.diff) &&
        grep -q ucsi_acer_atlas_ops "$d/ucsi_acpi.c" &&
        echo 'obj-m += ucsi_acpi.o' >"$d/Makefile"
}

for m in intel-hid ucsi_acpi; do
    if [[ -z $TAG ]]; then
        note "$m: skipped, stock driver stays (kernel $KVER is not an OGC kernel)"
    elif ! "prepare_$m"; then
        note "$m: skipped, stock driver stays (no OGC source $TAG, or the patch does not apply to it)"
    elif ! build "$m"; then
        note "$m: skipped, stock driver stays (does not build against $KVER)"
    fi
done
grep -q skipped "$OUT/modules.txt" && echo "::warning::$(grep skipped "$OUT/modules.txt" | tr '\n' ' ')"
echo "$KVER" >"$OUT/KVER"
