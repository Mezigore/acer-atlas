# Installer ISO

Bazzite's own live installer (`installer/` of [ublue-os/bazzite](https://github.com/ublue-os/bazzite)
at `8fc6039`, 2026-12-27, Apache-2.0), built by Universal Blue's
[titanoboa](https://github.com/ublue-os/titanoboa) in
[`.github/workflows/build-iso.yml`](../.github/workflows/build-iso.yml). The live system is plain
Bazzite (KDE); Anaconda installs this repository's image, embedded in the ISO, and the installed
system then updates from `ghcr.io/mezigore/acer-atlas`.

Changed from Bazzite's copy:

- `titanoboa_hook_preinitramfs.sh`, `titanoboa_hook_postrootfs.sh`: the install payload is found
  as `acer-atlas*` instead of `bazzite*`.
- `titanoboa_hook_postrootfs.sh`: the live session's on-screen keyboard is on for this image too
  (Bazzite turns it on for `*-deck*` images; the Atlas has no keyboard).
- `iso.yaml`: the disc label `AcerAtlas-Live` and the boot menu entries.

Bazzite's installer also enrolls Universal Blue's Secure Boot key; this image's Atlas 8 drivers
are not signed with it, so Secure Boot still has to be off for them (see the main README).
