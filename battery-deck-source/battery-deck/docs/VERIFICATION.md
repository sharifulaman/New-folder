# What has been checked

Date: 25 December 2026, version 0.1.2. No real accessory has been tested on any system.

## Checked

- 35 engine tests pass on Linux: device parsing, merging, history, time-left estimates, alerts, settings, slow or crashing sources.
- 9 screen tests and 2 tray icon tests pass.
- On Linux with a stand-in tray, the app created four icons for simulated devices, each with its device type and level.
- The release build was run on Ubuntu 24.04 with a **simulated** UPower and Bluetooth service. It listed six devices, joined one device seen by two services into one row, sent two low-battery notifications, saved a setting, exported a CSV, opened the mini window, and refused to start a second copy.
- The taskbar row was run as a Windows program under Wine, against a stand-in taskbar. It appeared left of the tray area, reacted to a click, followed the taskbar when it moved, and came back after the taskbar was recreated.
- The Windows build of the engine passes its 34 tests under Wine. The device search runs there and finds nothing, as expected. Two of its six routes, Bluetooth LE and vendor protocols, end with an error under Wine.
- An installer for Linux (.deb) and one for Windows (.exe) were built.

## Only compiled, never run

- **The whole Windows app**, including its installer, window, tray icon and notifications. It was cross-compiled on Linux. Only the parts listed above ran, and under Wine, not real Windows.
- **macOS engine code**, except the Logitech and PlayStation part. The macOS window app was not compiled.
- **Logitech and PlayStation support.** The parsing is tested against made-up messages, not a real device.

## Not checked

- The taskbar row on real Windows 10 or 11: transparency, position next to the arrow, and full-screen apps.
- The tray icons on a real desktop, including whether Windows keeps them visible after a restart.
- Start at sign-in, and time left measured over days of real use.
- The GitHub build file, `.github/workflows/build.yml`.

## Assumptions to confirm on real hardware

- Windows stores Bluetooth battery levels and connection state under two property keys that Microsoft does not document. The battery key is in wide use. The connection key was not confirmed from a source.
- The field names in macOS `system_profiler` and `ioreg` output come from general knowledge, not a Mac.
- PlayStation byte positions and the older Logitech battery messages come from general protocol knowledge.
- The voltage-to-percent curve for some Logitech devices is an estimate, and shown as approximate.
