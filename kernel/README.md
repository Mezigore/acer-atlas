# Kernel modules

Built for the image's kernel by [`build_files/build-kmods.sh`](../build_files/build-kmods.sh) and
installed to `/usr/lib/modules/<kernel>/updates/acer-atlas/`, where they take precedence over the
kernel's own drivers. GPL-2.0-or-later. Unsigned: they load only with Secure Boot off.

| Module | Source here | Gives | Upstream (2026-12-29) |
|---|---|---|---|
| `acer-wmi` | `acer-wmi/acer-wmi.c`: the whole driver from platform-drivers-x86 with the Atlas 8 hwmon and fan-control patches | CPU and board temperatures, fan speeds, fan control (`pwm`, firmware curve by default) | v2 sent 2026-12-26 to platform-driver-x86 |
| `acer-wmi-battery` | `acer-wmi-battery/acer-wmi-battery.c`: the driver as merged for Linux 7.5 (Atlas 8 health mode) plus a calibration patch that is on hold | 80 % charge limit (`charge_types`); `charge_behaviour` `force-discharge` starts Acer's calibration | health mode merged for 7.5; calibration not sent (on hold: see the README's warning) |
| `hid-acer-ec` | `hid-acer-ec/`: a new driver | Acer's EC performance modes as the `acer-ec` platform profile | v3 sent 2026-12-19 to linux-input |
| `intel-hid` | `intel-hid/*.diff`, applied to `drivers/platform/x86/intel/hid.c` of the image's OGC kernel | hold the power button for Steam's power menu; a quick tap sleeps and wakes | v3 sent 2026-12-22 to platform-driver-x86 |
| `ucsi_acpi` | `ucsi_acpi/usb-next.diff`, applied to `drivers/usb/typec/ucsi/ucsi_acpi.c` of the image's OGC kernel | the connector count corrected to 2: both USB-C ports, no "bogus connector number" flood | v3 sent 2026-12-22 to linux-usb |

`intel-hid` and `ucsi_acpi` are rebuilt from the OGC tag that matches the kernel
(`7.3.9-ogc2.1.fc45` → `v7.3.9-ogc2`), never copied from another kernel. If the tag is missing or
the patch does not apply, that image keeps the stock driver and `acer-atlas versions` says so.
