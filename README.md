<p align="center">
  <img src="docs/images/atlas-8-hero.jpg" alt="Acer Predator Atlas 8" width="100%">
</p>

<h1 align="center">Acer Atlas</h1>

<p align="center">
  <b>Bazzite(SteamOS) for the Acer Predator Atlas 8</b><br>
  Boots into Steam's Game Mode, with every control and setting where a Steam Deck has it.
</p>

<p align="center">
  <a href="https://github.com/Mezigore/acer-atlas/actions/workflows/build.yml"><img src="https://github.com/Mezigore/acer-atlas/actions/workflows/build.yml/badge.svg" alt="Build status"></a>
  <a href="https://bazzite.gg"><img src="https://img.shields.io/badge/based_on-Bazzite_Deck-6550B3" alt="Based on Bazzite Deck"></a>
  <img src="https://img.shields.io/badge/device-Predator_Atlas_8_(PA08--I51)-375C86" alt="Device: Predator Atlas 8 (PA08-I51)">
  <a href="LICENSE"><img src="https://img.shields.io/badge/license-Apache--2.0-4D5C70" alt="License: Apache-2.0"></a>
</p>

Acer Atlas is a [Bazzite](https://bazzite.gg) Deck image with full support for the Predator
Atlas 8 built in. The controls, TDP, fans, battery limit and performance overlay all work
through Steam's own menus, just like on a Steam Deck. It's rebuilt every day on top of
Bazzite's newest release.

## Features

| Feature | What you get |
|---|---|
| **Controls** | The Steam, Quick Access and rear M1/M2 buttons work as Steam Deck buttons, and Steam shows the controller as "Atlas 8". |
| **Handheld mode** | Bazzite recognises the Atlas as a handheld: PowerStation manages power, and TuneD and thermald stay off. |
| **TDP** | Steam's TDP slider from 10 to 35 W. Acer's performance modes (Quiet, Balanced, Turbo) follow it. |
| **Fans and temperatures** | Both fan speeds and the CPU and board temperatures, also in Steam's performance overlay. The firmware fan curve stays the default. |
| **Battery** | An 80 % charge limit in Steam's Settings → System. |
| **Power button** | Hold for Steam's power menu, tap to sleep and wake. |
| **Graphics** | The Intel Vulkan driver from Mesa's development branch, with our fix for a hang. It stays the same across daily updates, so games keep their shader caches. |
| **USB-C** | Both Thunderbolt ports work, without the kernel log flood. |
| **Decky Loader** | Installed on first boot with three plugins: [Atlas 8](https://github.com/Mezigore/decky-atlas8) (fans, lighting, vibration, Reboot to Windows in the power menu), [decky-xess](https://github.com/Mezigore/decky-xess) (XeSS on the Arc GPU's XMX units) and [AnyAspectRatio](https://github.com/TLin-Y/SteamAnyAspectRatioMods) (16:10 fixes for games). |
| **Quiet by default** | The stick rings and logo light stay off after boot (the Atlas 8 plugin turns them on), and so does the controller's tilt-to-stick. |

## Install

1. Turn **Secure Boot off** in the firmware setup (press F2 at power-on). This image's kernel
   drivers aren't signed.
2. Install Bazzite Deck, the "Handheld" edition from [bazzite.gg](https://bazzite.gg).
3. In Desktop Mode, open Konsole and run:

   ```sh
   sudo rpm-ostree rebase ostree-unverified-registry:ghcr.io/mezigore/acer-atlas:stable
   systemctl reboot
   ```

   To follow Bazzite's testing channel, use `:testing` instead of `:stable`.

After the reboot, `ujust acer-atlas-status` shows what's active. In Game Mode:

- **TDP:** the Performance tab of the Quick Access menu.
- **Atlas 8 plugin:** Decky, the plug icon in the Quick Access menu.
- **Charge limit:** Settings → System.

Updates arrive the same way as Bazzite's.

### Back to Bazzite

```sh
sudo rpm-ostree rebase ostree-image-signed:docker://ghcr.io/ublue-os/bazzite-deck:stable
systemctl reboot
```

Or pick the previous entry in the boot menu. Decky Loader and its plugins live in your home
folder and stay; `ujust setup-decky uninstall` removes them.

## Extras

**Battery calibration:** `sudo atlas-calibrate-battery start` runs Acer's firmware
calibration: a full discharge and recharge, with the charger connected the whole time.
`sudo atlas-calibrate-battery cancel` stops it.

> [!CAUTION]
> Once, after a calibration finished, the Atlas stopped drawing power from the connected
> charger and ran down to 0&nbsp;%. Unplugging and replugging the charger fixed it. Keep an eye
> on the end of a run.

**Charging log:** a read-only record in `/var/log/atlas-charging/` (30 days), for
chargers that are plugged in but not used.

The gyro needs Acer's sensor-hub firmware, which can't be redistributed, so it isn't part of
this image.

## Upstream first

Every change here is submitted to the project it belongs to. Each part leaves this image once
Bazzite ships it, and when nothing is left, Bazzite itself is the recommended system.

| Area | Upstream |
|:---|:---|
| Controls | InputPlumber [#840](https://github.com/ShadowBlip/InputPlumber/pull/840) |
| Handheld detection | Bazzite [#6565](https://github.com/ublue-os/bazzite/pull/6565) |
| TDP | PowerStation [#71](https://github.com/ShadowBlip/PowerStation/pull/71), steamos-manager [#19](https://github.com/OpenGamingCollective/steamos-manager/pull/19) |
| Charge limit | Linux `acer-wmi-battery` (in Linux 7.5), steamos-manager [#20](https://github.com/OpenGamingCollective/steamos-manager/pull/20) |
| Performance modes | Linux `hid-acer-ec` (linux-input) |
| Fans and temperatures | Linux `acer-wmi` (platform-driver-x86) |
| Power button | Linux `intel-hid` (platform-driver-x86) |
| USB-C | Linux `ucsi_acpi` (linux-usb) |
| Overlay | MangoHud [#2263](https://github.com/flightlessmango/MangoHud/pull/2263) |
| Vulkan driver | Mesa ([`patches/mesa/`](patches/mesa/)) |

## How it's built

The [`Containerfile`](Containerfile) builds on `ghcr.io/ublue-os/bazzite-deck:<channel>`, in
builder stages that start from that same image, so kernel headers and libraries match.

| Stage | Builds | Source |
|:---|:---|:---|
| `kmods` | `acer-wmi`, `acer-wmi-battery`, `hid-acer-ec`, plus `intel-hid` and `ucsi_acpi` with our patch | [`kernel/`](kernel/) |
| `daemons` | InputPlumber, PowerStation, steamos-manager | upstream commit + [`patches/`](patches/) |
| `mangoapp` | MangoHud's `mangoapp` | upstream commit + [`patches/mangohud/`](patches/mangohud/) |
| `mesa` | Mesa's Intel Vulkan driver, built once per version (`ghcr.io/mezigore/acer-atlas-mesa`) | [`stack.env`](stack.env), [`patches/mesa/`](patches/mesa/) |
| `decky` | Decky Loader and the plugin releases (sha256-checked) | [`stack.env`](stack.env) |

The final stage ([`build_files/build.sh`](build_files/build.sh)) installs the modules and
daemons, points the Vulkan driver at the new Mesa, adds Bazzite #6565 to Bazzite's hardware
setup, and rebuilds the initramfs.
[`system_files/`](system_files/) holds the `acer-atlas` command, the boot units and the
first-boot Decky setup. If one of our drivers doesn't build for a new Bazzite kernel, that
day's build stops, and you keep the last image that worked.

GitHub Actions builds both channels every day
([`build.yml`](.github/workflows/build.yml)), starting from Universal Blue's
[image-template](https://github.com/ublue-os/image-template).

## Licence

The image's own files (`build_files/`, `system_files/`, `Containerfile`, `Justfile`) are
Apache-2.0 ([`LICENSE`](LICENSE)). The kernel sources in `kernel/` are GPL-2.0-or-later. The
patches in `patches/` are under their projects' licences: GPL-3.0 for InputPlumber and
PowerStation, MIT for steamos-manager, MangoHud and Mesa. Decky Loader (GPL-2.0), the
Atlas 8 and decky-xess plugins (BSD-3-Clause) and AnyAspectRatio (MIT, with its own
third-party notices) are included unchanged.

---

<sub>Acer Atlas is an independent project, not affiliated with or endorsed by Acer, Valve or Universal Blue.\
Acer, Predator and Atlas are trademarks of Acer Inc. Product images © Acer Inc., from Acer's [press release](https://news.acer.com/acer-expands-gaming-portfolio-with-predator-atlas-8-handheld-powered-by-intel).\
Written with an LLM coding assistant, then reviewed and tested on an Atlas 8 by David Melikidze.</sub>
