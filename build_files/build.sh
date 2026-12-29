#!/usr/bin/bash
# Final stage: Bazzite Deck plus the Atlas 8 parts built in the other stages (mounted under /stage).
set -xeuo pipefail
# shellcheck source=/dev/null
source /ctx/stack.env

S=/stage
SHARE=/usr/share/acer-atlas
KVER=$(find /usr/lib/modules -mindepth 1 -maxdepth 1 -printf '%f\n')
[[ $(cat $S/kmods/KVER) == "$KVER" ]] || { echo "modules were built for another kernel"; exit 1; }

cp -avf /ctx/system_files/. /
mkdir -p $SHARE

# ---- kernel modules: updates/ comes before the kernel's own directory, so ours replace the stock ones
install -d /usr/lib/modules/"$KVER"/updates/acer-atlas
install -m 644 $S/kmods/*.ko /usr/lib/modules/"$KVER"/updates/acer-atlas/
depmod -a "$KVER"
for ko in $S/kmods/*.ko; do
    m=$(basename "$ko" .ko)
    modinfo -k "$KVER" -n "$m" | grep -q "/updates/acer-atlas/$m.ko" || { echo "$m does not resolve to our build"; exit 1; }
done

# ---- InputPlumber, PowerStation, steamos-manager (same paths as the packages, so their units stay)
install -m 755 $S/daemons/inputplumber /usr/bin/inputplumber
install -m 755 $S/daemons/powerstation /usr/bin/powerstation
install -m 755 $S/daemons/steamos-manager /usr/lib/steamos-manager
rm -rf /usr/share/powerstation/platform /usr/share/steamos-manager/devices
cp -r $S/daemons/powerstation-platform /usr/share/powerstation/platform
cp -r $S/daemons/steamos-manager-devices /usr/share/steamos-manager/devices

# ---- Steam's performance overlay
install -m 755 $S/mangoapp/mangoapp /usr/bin/mangoapp

# ---- Vulkan: Mesa main's Intel driver for 64-bit Vulkan; the system's Mesa stays for OpenGL, video
# and 32-bit, and its Vulkan driver file is kept for a game that wants it (VK_DRIVER_FILES=...)
cp -a $S/mesa/usr/lib64/acer-atlas /usr/lib64/
install -d $SHARE/vulkan
cp /usr/share/vulkan/icd.d/intel_icd.x86_64.json $SHARE/vulkan/intel_icd.stock.x86_64.json
install -m 644 $S/mesa/usr/share/acer-atlas/mesa-main/vulkan/icd.d/intel_icd.x86_64.json \
    /usr/share/vulkan/icd.d/intel_icd.x86_64.json
grep -q /usr/lib64/acer-atlas/mesa-main/libvulkan_intel.so /usr/share/vulkan/icd.d/intel_icd.x86_64.json

# ---- Decky Loader and plugins, set up for the user at boot (acer-atlas-decky.service)
install -d $SHARE/decky
cp -a $S/decky/PluginLoader $S/decky/VERSION $S/decky/plugins $SHARE/decky/

# ---- bazzite#6565: Bazzite's hardware setup treats the Atlas 8 as a handheld (PowerStation on,
# TuneD and thermald off). Version bumps as in the pull request, so the setup runs again after a
# switch to this image (and again after a switch back).
HW=/usr/libexec/hwsupport/powerstation-hardware
if ! grep -q 'Predator PA08-I51' $HW; then
    python3 - "$HW" <<'EOF'
import sys
p = sys.argv[1]
s = open(p).read()
anchor = 'board_vendor_lc="${BOARD_VENDOR,,}"\n'
assert s.count(anchor) == 1, "powerstation-hardware changed: update the bazzite#6565 step"
block = ('\n# Acer Predator Atlas 8\n'
         'if [[ "$sys_vendor_lc" == "acer" && "$PRODUCT_NAME" == "Predator PA08-I51" ]]; then\n'
         '\texit 0\nfi\n')
open(p, "w").write(s.replace(anchor, anchor + block))
EOF
    bash -n $HW
    sed -Ei 's/^HWS_VER=([0-9]+)$/echo "HWS_VER=$((\1 + 1))"/e' /usr/libexec/bazzite-hardware-setup
    sed -Ei 's/^USER_SETUP_VER=([0-9]+)$/echo "USER_SETUP_VER=$((\1 + 1))"/e' /usr/libexec/bazzite-user-setup
    grep -E '^(HWS_VER|USER_SETUP_VER)=' /usr/libexec/bazzite-hardware-setup /usr/libexec/bazzite-user-setup
fi

systemctl enable acer-atlas-boot.service acer-atlas-charging-log.service acer-atlas-decky.service

# every binary we ship must find its libraries in this image
for f in /usr/bin/inputplumber /usr/bin/powerstation /usr/lib/steamos-manager /usr/bin/mangoapp \
    /usr/lib64/acer-atlas/mesa-main/libvulkan_intel.so; do
    if ldd "$f" | grep 'not found'; then echo "$f: missing libraries"; exit 1; fi
done
# the stored Mesa build was linked against an earlier base: check its symbols too (if this fails,
# bump MESA_REBUILD in stack.env for a new build)
if ldd -r /usr/lib64/acer-atlas/mesa-main/libvulkan_intel.so 2>&1 | grep -E 'undefined symbol|not found'; then
    echo "the stored Mesa build does not fit this base image: bump MESA_REBUILD in stack.env"; exit 1
fi
[[ $(rpm -E %fedora) == "$(sed -n 's/^FEDORA_RELEASE=//p' /ctx/stack.env)" ]] ||
    { echo "the base image is Fedora $(rpm -E %fedora): update FEDORA_RELEASE in stack.env and the Containerfile"; exit 1; }

# ---- what this image is
{
    echo "image: Acer Atlas (Bazzite/SteamOS) $(date -u +%Y%m%d), on $(jq -r '."image-name" + ":" + ."image-branch" + " " + .version' /usr/share/ublue-os/image-info.json)"
    echo "kernel: $KVER"
    cat $S/kmods/modules.txt
    cat $S/daemons/sources.txt
    cat $S/mangoapp/sources.txt
    cat $S/mesa/sources.txt
    cat $S/decky/sources.txt
} >$SHARE/manifest.txt
cat $SHARE/manifest.txt

# ---- initramfs: ucsi_acpi is in it, so it is built again with our module (Bazzite's own command)
grep -q '^ucsi_acpi: built' $S/kmods/modules.txt && {
    OS_RELEASE=/usr/lib/os-release
    TMP_OS_RELEASE=$(mktemp)
    cp $OS_RELEASE "$TMP_OS_RELEASE"
    sed -Ei -e '/^((OSTREE_)?(IMAGE_)?VERSION|PRETTY_NAME|BUILD_ID|BOOTLOADER_NAME|IMAGE_ID)=/d' $OS_RELEASE
    DRACUT_NO_XATTR=1 /usr/bin/dracut --no-hostonly --kver "$KVER" --reproducible -v --add fido2 \
        -f "/usr/lib/modules/$KVER/initramfs.img"
    cp "$TMP_OS_RELEASE" $OS_RELEASE
    rm "$TMP_OS_RELEASE"
    chmod 0600 "/usr/lib/modules/$KVER/initramfs.img"
}
true
