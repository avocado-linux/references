# Getting Started with ROS 2 Jazzy Add-on

This guide builds a runtime for a Raspberry Pi 5 that runs the ROS 2 Jazzy `talker` demo node at boot. The ROS packages come from the published `ros2-jazzy` add-on, so nothing here compiles ROS.

> **Not run on a device yet.** This reference is built but has not been booted. The Verify section describes the output you should see; it does not quote output from a real run.

## Prerequisites

- macOS or Linux. On macOS, the Avocado CLI starts its own helper VM (avocado-vm) for the SDK. On Linux, Docker must be installed and running.
- Avocado CLI 1.2.0 or later. See the [Avocado CLI](https://docs.peridio.com/developer-reference/avocado-cli/overview) docs.
- A Raspberry Pi 5, a microSD card (8 GB or larger) and an SD card reader
- A network link for the device, such as Ethernet, to reach it over SSH
- The 2026 release on the `edge` channel. The add-on repository for `raspberrypi5` is published there only, and `avocado.yaml` already selects it with `distro.release: 2026` and `distro.channel: edge`.
- Only `raspberrypi5` supports this reference. As of 2026-12-02 no Jetson target publishes `ros2-jazzy`; for those targets follow the [ROS 2 on Avocado guide](https://docs.peridio.com/field-notes/2026/09/10/native-ros2-humble-avocado).

## Initialize

```bash
avocado init --reference ros2-jazzy-addon --target raspberrypi5 ros2-jazzy-addon
cd ros2-jazzy-addon
```

## Install

```bash
avocado install -f
```

The `feeds: [ros2-jazzy]` entry makes the install read the add-on repository `target/raspberrypi5-ros2-jazzy`, and the SDK repository `sdk/raspberrypi5-ros2-jazzy`, along with the main feed. If the install cannot find `demo-nodes-cpp`, check that `distro.channel` is `edge`.

## Build

```bash
avocado build
```

The build assembles the `ros2-demo` extension. It takes `demo-nodes-cpp` and `rmw-fastrtps-cpp` from the add-on, adds `ros2-talker.service` from the overlay, and enables the unit. The `dev` runtime also gets the BSP, `avocado-ext-dev` and an SSH server.

## Deploy

```bash
avocado provision -r dev --profile sd
```

This erases the card. Put the card in the board, connect Ethernet and apply power.

To update a device that already runs Avocado OS, use `avocado deploy --device root@<device-ip> dev` instead.

## Verify

Find the device's address in your router's DHCP client list. The `dev` profile gives `root` an empty password, so use it only on a network you trust. Then read the talker's output from the journal:

```bash
ssh root@<device-ip> 'systemctl status ros2-talker.service --no-pager; journalctl -u ros2-talker.service -b --no-pager'
```

Expect the unit to be `active (running)`, running `/opt/ros/jazzy/lib/demo_nodes_cpp/talker`. The journal should hold one `Publishing: 'Hello World: <n>'` line per second, with `<n>` counting up from 1. This is what the demo node prints, and it has not been confirmed on a device yet. If the unit failed, `journalctl -u ros2-talker.service -b` shows the reason.

## Customize

### Change the ROS settings

Edit `overlay/usr/lib/systemd/system/ros2-talker.service`. It sets `ROS_DOMAIN_ID=0` and `RMW_IMPLEMENTATION=rmw_fastrtps_cpp`.

### Add more ROS packages

Add the package name under `extensions.ros2-demo.packages` in `avocado.yaml`, then run `avocado install` and `avocado build` again.
