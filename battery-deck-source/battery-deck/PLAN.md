# Battery Deck: product and technical plan

"Battery Deck" is a working name. It is a desktop app that shows the battery level of your wireless accessories, warns you before one dies, and tells you roughly how long each has left. It is built with Rust (Tauri 2) and React.

It is inspired by [cngksy/wireless-battery](https://github.com/cngksy/wireless-battery) but shares no code with it.

## 1. What "works on every device" means here

We read this as: as many accessories as possible, on Windows, macOS and Linux desktops. Two limits are real and cannot be designed away.

- **No app can support every accessory.** Many 2.4 GHz USB-dongle devices (Razer, Corsair, SteelSeries, HyperX and others) use private protocols. Each family needs its own driver and a real device to test with.
- **Some devices never report a level.** If the hardware does not send it, no software can show it.

Phones are out of scope for version 1. iOS does not let an app read other accessories' batteries in general, and a phone app would be a separate product.

### Coverage

| Route | Covers | Windows | macOS | Linux |
|---|---|---|---|---|
| Battery levels the OS already knows | Most Bluetooth mice, keyboards, headsets | Built | Built | Built |
| Bluetooth LE Battery Service, read directly | Standard BLE accessories | Built | Through macOS | Through BlueZ |
| Xbox-type controllers (XInput) | Controllers; coarse level only | Built | Not available | Through the kernel, where supported |
| Logitech HID++ 2.0 | Many Logitech mice, keyboards, headsets on receiver, cable or Bluetooth | Built | Built | Through the kernel |
| PlayStation DualSense and DualShock 4 | USB; Bluetooth only in full-report mode, see below | Built | Built | Through the kernel |
| The computer's own battery | Laptops | Built | Built | Built |
| JSON drop-in folder | Anything a script can read | Built | Built | Built |
| Razer, Corsair, SteelSeries, HyperX dongles | Vendor protocols | Planned | Planned | Planned |

"Built" means the code exists. It does **not** mean tested on real hardware. See section 6 for what has been checked.

PlayStation over Bluetooth: the controller starts in a short report mode with no battery value. Switching it can break older games, so the app only listens and never switches it.

## 2. Features

| Feature | Original app | Battery Deck 0.1 |
|---|---|---|
| Battery levels at a glance | Windows taskbar | A row of icons with percentages on the Windows taskbar, or tray icons; main window, always-on-top mini window |
| Windows / macOS / Linux | Windows only | All three in code |
| History chart | Yes | Yes, 24 hours, 7 days, 30 days |
| Low-battery alerts | Yes | Two levels, plus a separate limit per device |
| Time left | Not checked | Yes, from measured drain |
| "Stop charging" alert | Not checked | Yes, at a level you pick |
| Quiet hours | Not checked | Yes; alerts wait until quiet hours end |
| Rename, hide or mute a device | Not checked | Yes |
| Export | Not checked | CSV |
| Add an unsupported device yourself | Needs a code change | JSON drop-in folder |
| Diagnostics report | Not checked | Yes, without device addresses |

Statements about the original come from reading its code, not from running it.

## 3. Architecture

```
React window and mini window
        | Tauri commands and one "snapshot" event
src-tauri: window, tray, notifications, autostart, polling loop
        |
crates/taskbar-row: draws the row on the Windows taskbar
        |
crates/battery-core (no UI code)
  sources/    one file per route, all run in parallel with a time limit
  merge       one device seen by several routes becomes one row
  history     local log, 30 days
  estimate    time left or time to full
  alerts      decides what to notify, once per drop
```

Design rules:

1. A source that fails or hangs never blocks the others. Its error is shown in Diagnostics.
2. Parsing is separate from I/O, so it can be tested without hardware.
3. Accessories are only read. The app never changes a device setting.
4. No network access, account or telemetry. Data stays in the user's app-data folder.
5. Bluetooth addresses are hashed before being stored or shown.
6. A level the device only reports roughly (such as "medium") is marked as approximate.

The taskbar row is an ordinary window kept above the taskbar, left of the hidden-icons arrow. Windows 11 has no official way to add content to the taskbar, so a Windows update could break it. If the row cannot be shown, the app uses tray icons instead.

## 4. Drop-in devices

Any script can add a device by writing a `.json` file to the folder shown in Settings:

```json
{ "name": "Studio headset", "kind": "headset", "level": 64, "charging": false }
```

`kind` is one of mouse, keyboard, headset, earbuds, controller, pen, phone, computer, other. A file not updated for 15 minutes is shown as offline. Files are read as data and never run.

## 5. Roadmap

1. **0.1, this version.** Everything marked Built.
2. **0.2, hardware testing.** Test on real devices for all three systems, then fix what breaks. Start with the devices you own.
3. **0.3, vendor dongles.** One driver at a time, ordered by what users own.
4. **1.0, release.** Signed installers for Windows, notarized for macOS, automatic updates.

## 6. What has been verified

See `docs/VERIFICATION.md`. It lists what was run and what was not.

## 7. Decisions still open

- **License.** Not chosen, so no license is granted yet. The code was written without copying the GPL original, which keeps both open-source and closed options available. If you later copy its drivers, a distributed app must follow the GPL. The final choice needs review by the relevant internal owner or legal advisor.
- **Name.** "Battery Deck" has not been checked for trademarks.
- **Code signing.** Unsigned Windows apps trigger SmartScreen warnings, and antivirus tools flag them more often. Signing needs a paid certificate in your or the company's name.
- **Where the code lives.** No repository has been set up.
