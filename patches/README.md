# Patches

Each folder is a `git format-patch` series applied to the upstream commit pinned in
[`stack.env`](../stack.env), exactly the commits that run on the author's Atlas 8.

| Folder | Upstream commit | Commits | Pull request (2026-12-29) |
|---|---|---|---|
| `inputplumber/` | ShadowBlip/InputPlumber `0b3e1f2` | 4 | [#840](https://github.com/ShadowBlip/InputPlumber/pull/840) (open), rebased |
| `powerstation/` | ShadowBlip/PowerStation `640b8b8` | 2 | [#71](https://github.com/ShadowBlip/PowerStation/pull/71) (open) |
| `steamos-manager/` | OpenGamingCollective/steamos-manager `051c074` | 3 | [#20](https://github.com/OpenGamingCollective/steamos-manager/pull/20) (0001), [#19](https://github.com/OpenGamingCollective/steamos-manager/pull/19) (0002), the Atlas charge-limit entry (0003, not submitted) |
| `mangohud/` | flightlessmango/MangoHud `86674f3` | 5 | [#2263](https://github.com/flightlessmango/MangoHud/pull/2263) (open); 0003 is [#2170](https://github.com/flightlessmango/MangoHud/pull/2170) by silentsudin (open) |
| `mesa/` | Mesa `c3d4571` | 1 | not submitted yet: ANV's descriptor-set-layout hash loops forever on a layout with binding 65535 (hung Bloodborne's bbport before its first frame) |

When a pull request is merged and Bazzite ships it, its patches leave this folder.
