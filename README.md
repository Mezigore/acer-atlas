# Acer Atlas (Bazzite/SteamOS)

[Bazzite](https://bazzite.gg) Deck with support for the **Acer Predator Atlas 8** (PA08-I51)
built in. It boots into Steam's Game Mode, and the Atlas's controls, power settings, fans,
battery limit and overlay work through Steam's own menus, like a Steam Deck on SteamOS.

It is an unofficial image, not made or supported by Acer, Valve or Universal Blue. Everything
in it has been submitted upstream (Linux, InputPlumber, PowerStation, steamos-manager, Bazzite,
MangoHud). Each part leaves this image once Bazzite ships it; when nothing is left, switch back
to Bazzite.

> **Status (2026-12-29):** first builds. Every part is the version that runs on the author's
> Atlas 8 (BIOS V1.05, EC 1.3); the image as a whole has not yet been booted on a device.

## What it adds

| Area | What you get | From (upstream state) |
|---|---|---|
| Controls | Steam, Quick Access (top right) and the rear M1/M2 buttons as native Steam Deck buttons; the controller named "Atlas 8" | InputPlumber [#840](https://github.com/ShadowBlip/InputPlumber/pull/840) (open) |
| Handheld detection | Bazzite treats the Atlas as a handheld: PowerStation on, TuneD and thermald off | Bazzite [#6565](https://github.com/ublue-os/bazzite/pull/6565) (open) |
| TDP | Steam's TDP slider (10–35 W, boost 25 W); Acer's performance mode follows it | PowerStation [#71](https://github.com/ShadowBlip/PowerStation/pull/71) (open), steamos-manager [#19](https://github.com/OpenGamingCollective/steamos-manager/pull/19) (open) |
| Performance modes | Acer's EC modes (Quiet, Balanced, Turbo) as a standard platform profile | kernel driver `hid-acer-ec` (v3 sent to linux-input) |
| Fans and temperatures | CPU and board temperatures, both fan speeds, fan control (firmware curve by default) | kernel driver `acer-wmi` (v2 sent to platform-driver-x86) |
| Battery | 80 % charge limit in Steam's settings | `acer-wmi-battery` (merged for Linux 7.5), steamos-manager [#20](https://github.com/OpenGamingCollective/steamos-manager/pull/20) (open) |
| Power button | hold for Steam's power menu, a quick tap sleeps and wakes | `intel-hid` (v3 sent to platform-driver-x86) |
| USB-C | both ports work; no "bogus connector number" log flood | `ucsi_acpi` (v3 sent to linux-usb) |
| Overlay | Steam's performance overlay shows both fans, and no zeros for what an Intel iGPU cannot report | MangoHud [#2263](https://github.com/flightlessmango/MangoHud/pull/2263) (open), [#2170](https://github.com/flightlessmango/MangoHud/pull/2170) (open, not ours) |
| Vulkan driver | Mesa main's Intel driver (`c3d4571`) for 64-bit Vulkan: two Unreal Engine 4 games that hung the GPU on Mesa 26.3.3 run on it | Mesa main; OpenGL, video and 32-bit stay on the system's Mesa |
| Decky Loader | installed on first boot with three plugins: [Atlas 8](https://github.com/Mezigore/decky-atlas8) (fans, lighting, vibration), [decky-xess](https://github.com/Mezigore/decky-xess) (XeSS on the XMX units: one switch, "XMX for every game", downloads xess-xmx-linux, Intel's graphics compiler and the XeSS SDK, 138 MB, the first time), [AnyAspectRatio](https://github.com/TLin-Y/SteamAnyAspectRatioMods) (16:10 game fixes, with the Quick Access fixes of [#31](https://github.com/TLin-Y/SteamAnyAspectRatioMods/pull/31)) | Decky Loader 4.0.1-pre1 |
| Lights and tilt | stick rings and logo off after every boot (the Atlas 8 plugin turns them on); the controller's tilt-to-stick off (Windows' PredatorSense turns it on) | |
| Optional | Acer's battery calibration (read the warning below); a read-only charging log | |

Not included: Acer's sensor-hub firmware (the gyro needs it; it is not redistributable), and
signed kernel drivers (see Secure Boot).

## Install

Turn **Secure Boot off** in the firmware setup first (press F2 at power on). With Secure Boot on,
the kernel refuses this image's drivers: the Atlas still boots, but without the Atlas 8 drivers.

**From the ISO** (a new installation): the ISO is Bazzite's own installer with this image
inside, so the first boot already has everything. It is built by the "Build installer ISO"
workflow ([Actions](https://github.com/Mezigore/acer-atlas/actions/workflows/build-iso.yml)):
download `acer-atlas-stable-<date>-amd64.iso` from the latest run's artifacts (for now this
needs a GitHub login), write it to a USB stick (Fedora Media Writer, balenaEtcher or Ventoy),
start the Atlas from the stick through the firmware's boot menu, and install as with Bazzite.

**From Bazzite Deck** (already installed, "Handheld" edition from [bazzite.gg](https://bazzite.gg)):
in Desktop Mode, open Konsole and run (for Bazzite's testing channel, use `:testing`):

```sh
sudo rpm-ostree rebase ostree-unverified-registry:ghcr.io/mezigore/acer-atlas:stable
systemctl reboot
```

After the reboot, `ujust acer-atlas-status` shows what is active. Steam's Quick Access menu has
the TDP slider, Decky (the plug icon) has the Atlas 8 plugin, and Settings → System has the
charge limit.

Updates come like Bazzite's: the image is rebuilt every day on top of Bazzite's newest image of
the same channel.

## Back to Bazzite

```sh
sudo rpm-ostree rebase ostree-image-signed:docker://ghcr.io/ublue-os/bazzite-deck:stable
systemctl reboot
```

Or pick the previous entry in the boot menu. Decky Loader and its plugins are in your home
folder and stay; remove them with `ujust setup-decky uninstall` if you like.

## Optional features

- **Battery calibration:** `sudo atlas-calibrate-battery start` runs Acer's firmware
  calibration (a full discharge and charge, keep the charger in). **Warning:** on the author's
  Atlas, after a calibration ended the charger stayed unused until it was unplugged and plugged
  in again, and the Atlas ran down to 0 %. Watch the end of a run; `sudo atlas-calibrate-battery
  cancel` stops it.
- **Charging log:** `/var/log/atlas-charging/` (30 days), for chargers that are plugged in but
  not used.

## How it is built

`Containerfile` builds everything on top of `ghcr.io/ublue-os/bazzite-deck:<channel>`, in
builder stages that start from the same image (same kernel headers and libraries):

| Stage | Builds | From |
|---|---|---|
| `kmods` | `acer-wmi`, `acer-wmi-battery`, `hid-acer-ec`; `intel-hid` and `ucsi_acpi` rebuilt from the OGC source of the image's kernel with our patch | [`kernel/`](kernel/) |
| `daemons` | InputPlumber, PowerStation, steamos-manager | upstream commit + [`patches/`](patches/) |
| `mangoapp` | MangoHud's `mangoapp` | upstream commit + [`patches/mangohud/`](patches/mangohud/) |
| `mesa` | Mesa main, Intel Vulkan driver only | [`stack.env`](stack.env) |
| `decky` | Decky Loader and the plugin releases (sha256-checked); AnyAspectRatio's frontend from source | [`stack.env`](stack.env) |

The final stage ([`build_files/build.sh`](build_files/build.sh)) puts the modules in
`/usr/lib/modules/<kernel>/updates/acer-atlas/` (they take precedence over the kernel's own),
replaces the three daemons and `mangoapp` at their package paths, points the Intel Vulkan driver
file at Mesa main, adds bazzite#6565 to Bazzite's hardware setup, and rebuilds the initramfs.
[`system_files/`](system_files/) holds the `acer-atlas` command, the boot units, the udev rule
and the first-boot Decky setup.

A build stops if one of our own drivers does not build for a new Bazzite kernel: you keep the
last image that worked. `intel-hid` and `ucsi_acpi` are rebuilt only from the source of the
exact kernel; if our patch no longer fits, that image keeps the stock driver and says so in
`acer-atlas versions`.

GitHub Actions builds both channels every day ([`.github/workflows/build.yml`](.github/workflows/build.yml)),
starting from Universal Blue's [image-template](https://github.com/ublue-os/image-template). The
installer ISO ([`installer/`](installer/), [`build-iso.yml`](.github/workflows/build-iso.yml)) is
Bazzite's live installer with this image as the payload.

## How this code is written

The scripts and patches here were written with an LLM coding assistant. David Melikidze reviews
them and tests them on his own Atlas 8.

## Licences

The image's own files (`build_files/`, `system_files/`, `Containerfile`, `Justfile`): Apache-2.0
([`LICENSE`](LICENSE)). The kernel sources in `kernel/` are GPL-2.0-or-later (see their SPDX lines). The
patches in `patches/` are under their projects' licences (InputPlumber, PowerStation: GPL-3.0;
steamos-manager: MIT; MangoHud: MIT). Decky Loader (GPL-2.0), the Atlas 8 and decky-xess plugins
(BSD-3-Clause) and AnyAspectRatio (MIT, with its own third-party notices) are included unchanged
apart from AnyAspectRatio's rebuilt frontend.
