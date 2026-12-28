---
language: C++
targets:
  - raspberrypi5
topics:
  - ros2
  - robotics
  - feeds
---

# ROS 2 Jazzy Add-on

A reference runtime that runs ROS 2 Jazzy on a Raspberry Pi 5 from the published `ros2-jazzy` add-on, with no ROS build. The add-on is a package repository that the Avocado distro feed publishes for the target. You turn it on with one `feeds` entry in `avocado.yaml`, then install ROS packages by name like any other package.

- Enable the add-on with `distro.feeds: [ros2-jazzy]` on the 2026 release, `edge` channel
- Install `demo-nodes-cpp` and `rmw-fastrtps-cpp` from the add-on into a `ros2-demo` extension
- Start the demo `talker` node at boot with a systemd unit, so it publishes on `/chatter`

The add-on is published for `raspberrypi5` on the `edge` channel only. On 2026-12-02 no Jetson target publishes `ros2-jazzy` in any channel, so this reference does not support them. For a target without the add-on, start from the [ROS 2 on Avocado guide](https://docs.peridio.com/field-notes/2026/09/10/native-ros2-humble-avocado).

This reference has been built but not yet booted on a device.
