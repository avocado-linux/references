---
language: Shell
targets:
  - raspberrypi0-2w
  - raspberrypi4
  - raspberrypi5
topics:
  - wifi
  - networking
  - systemd-networkd
---

# Pi Wi-Fi

A reference runtime that brings up the onboard Wi-Fi of a Raspberry Pi 4, Pi 5 or Pi Zero 2 W under systemd-networkd. You give the device its credentials over SSH, or in the extension overlay before you build.

The two methods:

1. **Over SSH (recommended).** `scripts/provision-wifi.sh` derives the WPA key on your machine and writes it to `/var` on the device. The credentials are not in the image or in git, and the passphrase never reaches the device. This needs a network link for SSH, such as Ethernet on a Pi 4 or Pi 5.
2. **In the overlay.** You replace the placeholder values in the extension's config file before you build. Use this when the device has no network for SSH, for example a new Pi Zero 2 W with no Ethernet port. The credentials are then built into the extension image.

When both exist, the `/var` config wins.

- Ship `wpa_supplicant`, a start script and a placeholder config in a `wifi-station` extension; the radio's drivers and firmware come from the `avocado-bsp` extension
- Add the regulatory database, which the Pi Zero 2 W BSP extension does not include
- Skip the unit, with a message that lists what is missing, until there are credentials in `/var` or the overlay
- Ask networkd to re-read its configuration after the extension merge, so `wlan0` is managed on a cold boot

The Pi 4 and Pi 5 use the 2026 release. The Pi Zero 2 W uses 2024 and its radio is 2.4 GHz only.
