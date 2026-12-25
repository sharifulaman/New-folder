use crate::{show_main, state::App};
use battery_core::{Charging, Device, DeviceKind, Settings, Snapshot, TaskbarStyle};
use std::sync::Arc;
use tauri::{
    image::Image,
    menu::{Menu, MenuItem, PredefinedMenuItem},
    tray::{MouseButton, MouseButtonState, TrayIcon, TrayIconBuilder, TrayIconEvent},
    AppHandle, Manager, Wry,
};

/// Icon places beside the clock. Windows remembers "always show" for each place
/// by creation order, so a place is reused for another device, never renumbered.
const MAX_ICONS: usize = 4;
const SIZE: usize = 32;

fn id(place: usize) -> String {
    format!("battery-deck-{place}")
}

pub fn create(app: &AppHandle) -> tauri::Result<()> {
    #[cfg(windows)]
    {
        let handle = app.clone();
        app.manage(taskbar_row::Row::start(move || {
            let app = handle.clone();
            let _ = handle.run_on_main_thread(move || show_main(&app));
        }));
    }
    add(app, 0).map(drop)
}

fn add(app: &AppHandle, place: usize) -> tauri::Result<TrayIcon> {
    TrayIconBuilder::with_id(id(place))
        .icon(icon(None, false))
        .tooltip("Battery Deck")
        .menu(&menu(app, &[])?)
        .show_menu_on_left_click(false)
        .on_tray_icon_event(|tray, event| {
            if let TrayIconEvent::Click { button: MouseButton::Left, button_state: MouseButtonState::Up, .. } = event {
                show_main(tray.app_handle());
            }
        })
        .build(app)
}

/// Handles the menu of all icons. Registered once, on the app.
pub fn on_menu(app: &AppHandle, item: &str) {
    match item {
        "refresh" => app.state::<Arc<App>>().wake(),
        "mini" => {
            if let Some(w) = app.get_webview_window("mini") {
                let _ = if w.is_visible().unwrap_or(false) { w.hide() } else { w.show() };
            }
        }
        "quit" => app.exit(0),
        _ => show_main(app),
    }
}

pub fn update(app: &AppHandle, snapshot: &Snapshot, settings: &Settings) {
    let visible: Vec<Device> = snapshot.devices.iter().filter(|d| d.connected && !d.hidden).cloned().collect();
    // With the row in place one icon stays, for the menu.
    let row = row(app, &visible, settings);
    let each = settings.taskbar == TaskbarStyle::Icons || (settings.taskbar == TaskbarStyle::Row && !row);
    let handle = app.clone();
    // Tray and menu calls must happen on the main thread.
    let _ = app.run_on_main_thread(move || {
        if let Err(e) = refresh(&handle, &visible, each) {
            eprintln!("tray update failed: {e}");
        }
    });
}

/// Updates the row on the taskbar. False when this system cannot show one.
#[cfg(windows)]
fn row(app: &AppHandle, visible: &[Device], settings: &Settings) -> bool {
    use taskbar_row::{Icon, Item, Row};
    const MAX_ITEMS: usize = 6;
    let row = app.state::<Row>();
    let mut items = Vec::new();
    if settings.taskbar == TaskbarStyle::Row {
        for d in accessories(visible).take(MAX_ITEMS) {
            let Some(level) = d.level else { continue };
            let powered = matches!(d.charging, Charging::Charging | Charging::Full);
            items.push(Item {
                icon: match d.kind {
                    DeviceKind::Mouse => Icon::Mouse,
                    DeviceKind::Keyboard => Icon::Keyboard,
                    DeviceKind::Headset => Icon::Headset,
                    DeviceKind::Earbuds => Icon::Earbuds,
                    DeviceKind::Controller => Icon::Controller,
                    DeviceKind::Pen => Icon::Pen,
                    DeviceKind::Phone => Icon::Phone,
                    DeviceKind::Computer | DeviceKind::Other => Icon::Other,
                },
                text: format!("{}{level}%", if d.approximate { "~" } else { "" }),
                low: level <= d.low_at && !powered,
            });
        }
    }
    row.set(items, settings.taskbar_gap.into());
    row.works()
}

#[cfg(not(windows))]
fn row(_: &AppHandle, _: &[Device], _: &Settings) -> bool {
    false
}

/// The system already shows the computer's own battery in the same spot.
fn accessories(visible: &[Device]) -> impl Iterator<Item = &Device> {
    visible.iter().filter(|d| d.kind != DeviceKind::Computer)
}

fn refresh(app: &AppHandle, visible: &[Device], each: bool) -> tauri::Result<()> {
    let shown = places(visible, each);
    let menu = menu(app, visible)?;
    for place in 0..MAX_ICONS {
        let tray = app.tray_by_id(&id(place));
        let Some(device) = shown.get(place) else {
            if let Some(tray) = tray {
                tray.set_visible(false)?;
            }
            continue;
        };
        let tray = match tray {
            Some(tray) => tray,
            None => add(app, place)?,
        };
        tray.set_icon(Some(icon(*device, each)))?;
        tray.set_tooltip(Some(tooltip(*device, visible, each)))?;
        tray.set_menu(Some(menu.clone()))?;
        tray.set_visible(true)?;
    }
    Ok(())
}

/// What each place shows. The first is always there, so the app can be reached.
fn places(visible: &[Device], each: bool) -> Vec<Option<&Device>> {
    let found: Vec<_> = accessories(visible).filter(|_| each).take(MAX_ICONS).map(Some).collect();
    if found.is_empty() {
        vec![lowest(visible)]
    } else {
        found
    }
}

fn tooltip(device: Option<&Device>, visible: &[Device], each: bool) -> String {
    let text = match device {
        None => "Battery Deck: no devices connected".into(),
        Some(d) if each => line(d),
        Some(_) => visible.iter().take(4).map(line).collect::<Vec<_>>().join("\n"),
    };
    // Windows cuts tooltips at 127 characters.
    text.chars().take(127).collect()
}

/// The device closest to running out; ones on power do not count unless all are.
fn lowest(devices: &[Device]) -> Option<&Device> {
    let powered = |d: &&Device| matches!(d.charging, Charging::Charging | Charging::Full);
    devices.iter().min_by_key(|d| (powered(d), d.level))
}

fn line(d: &Device) -> String {
    let level = d.level.unwrap_or(0);
    let about = if d.approximate { "about " } else { "" };
    let plug = if d.charging == Charging::Charging { ", charging" } else { "" };
    format!("{}: {about}{level}%{plug}", d.name)
}

fn menu(app: &AppHandle, devices: &[Device]) -> tauri::Result<Menu<Wry>> {
    let menu = Menu::new(app)?;
    for d in devices.iter().take(12) {
        // "&" would be read as a keyboard shortcut mark.
        let label = line(d).replace('&', "&&");
        menu.append(&MenuItem::with_id(app, format!("device:{}", d.id), label, true, None::<&str>)?)?;
    }
    if !devices.is_empty() {
        menu.append(&PredefinedMenuItem::separator(app)?)?;
    }
    for (id, label) in
        [("open", "Open Battery Deck"), ("mini", "Show or hide mini window"), ("refresh", "Check now"), ("quit", "Quit")]
    {
        menu.append(&MenuItem::with_id(app, id, label, true, None::<&str>)?)?;
    }
    Ok(menu)
}

/// Digits as 3x5 bitmaps, one row per item.
const DIGITS: [[u8; 5]; 10] = [
    [7, 5, 5, 5, 7], [2, 6, 2, 2, 7], [7, 1, 7, 4, 7], [7, 1, 7, 1, 7], [5, 5, 7, 1, 1],
    [7, 4, 7, 1, 7], [7, 4, 7, 5, 7], [7, 1, 1, 1, 1], [7, 5, 7, 5, 7], [7, 5, 7, 1, 7],
];

/// Small device pictures, 14x9, one bit per pixel, so icons can be told apart.
const fn picture(kind: DeviceKind) -> [u16; 9] {
    match kind {
        DeviceKind::Mouse => [
            0b00000111100000, 0b00001101110000, 0b00011101111000, 0b00011101111000, 0b00011111111000,
            0b00011111111000, 0b00011111111000, 0b00001111110000, 0b00000111100000,
        ],
        DeviceKind::Keyboard => [
            0, 0b11111111111111, 0b10101010101011, 0b11111111111111, 0b11010101010101, 0b11111111111111,
            0b11100000000111, 0b11111111111111, 0,
        ],
        DeviceKind::Headset | DeviceKind::Earbuds => [
            0b00011111111000, 0b00110000001100, 0b01100000000110, 0b01000000000010, 0b11100000000111,
            0b11110000001111, 0b11110000001111, 0b11110000001111, 0b01100000000110,
        ],
        DeviceKind::Controller => [
            0, 0b00111111111100, 0b01111111111110, 0b01101111101010, 0b11000111111111, 0b11101111101011,
            0b11111111111111, 0b11110000001111, 0b01100000000110,
        ],
        DeviceKind::Computer => [
            0b00111111111100, 0b00100000000100, 0b00100000000100, 0b00100000000100, 0b00100000000100,
            0b00111111111100, 0, 0b11111111111111, 0b11111111111111,
        ],
        DeviceKind::Phone => [
            0b00001111110000, 0b00001000010000, 0b00001000010000, 0b00001000010000, 0b00001000010000,
            0b00001000010000, 0b00001111110000, 0b00001100110000, 0b00001111110000,
        ],
        DeviceKind::Pen => [
            0b00000000011100, 0b00000000111110, 0b00000001111100, 0b00000011111000, 0b00000111110000,
            0b00001111100000, 0b00011111000000, 0b00011100000000, 0b00010000000000,
        ],
        DeviceKind::Other => [
            0b00001111110000, 0b00110000001100, 0b11000000000011, 0b00001111110000, 0b00110000001100, 0,
            0b00000111100000, 0b00000111100000, 0,
        ],
    }
}

/// A coloured tile with a level on it. With `pictured`, the device type is above
/// the number; otherwise the number fills the tile.
fn icon(device: Option<&Device>, pictured: bool) -> Image<'static> {
    let level = device.and_then(|d| d.level);
    let background = match device {
        Some(d) if matches!(d.charging, Charging::Charging | Charging::Full) => [0x2c, 0x55, 0x80],
        Some(d) if level.is_some_and(|l| l <= d.low_at) => [0xb0, 0x32, 0x22],
        Some(_) => [0x1f, 0x6f, 0x63],
        None => [0x5b, 0x68, 0x64],
    };
    let mut rgba = vec![0u8; SIZE * SIZE * 4];
    let mut fill = |x0: usize, y0: usize, w: usize, h: usize, c: [u8; 3]| {
        for y in y0..(y0 + h).min(SIZE) {
            for x in x0..(x0 + w).min(SIZE) {
                rgba[(y * SIZE + x) * 4..][..4].copy_from_slice(&[c[0], c[1], c[2], 255]);
            }
        }
    };
    let white = [255; 3];
    fill(2, 0, 28, 32, background);
    fill(0, 2, 32, 28, background);
    match (device, level) {
        (Some(d), Some(level)) => {
            let digits: Vec<usize> = level.min(100).to_string().bytes().map(|b| usize::from(b - b'0')).collect();
            let (scale, gap) = match (digits.len(), pictured) {
                (3, _) => (3, 1),
                (_, true) => (4, 3),
                _ => (4, 4),
            };
            let high = 5 * scale;
            let top = if pictured { SIZE - high - 1 } else { (SIZE - high) / 2 };
            let wide = digits.len() * (3 * scale + gap) - gap;
            let left = (SIZE - wide) / 2;
            for (i, digit) in digits.iter().enumerate() {
                for (row, bits) in DIGITS[*digit].iter().enumerate() {
                    for col in 0..3 {
                        if bits & (4 >> col) != 0 {
                            fill(left + i * (3 * scale + gap) + col * scale, top + row * scale, scale, scale, white);
                        }
                    }
                }
            }
            if pictured {
                for (row, bits) in picture(d.kind).iter().enumerate() {
                    for col in 0..14 {
                        if bits & (1 << (13 - col)) != 0 {
                            fill(9 + col, 1 + row, 1, 1, white);
                        }
                    }
                }
            }
        }
        _ => fill(9, 14, 14, 4, white),
    }
    Image::new_owned(rgba, SIZE as u32, SIZE as u32)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn device(name: &str, kind: DeviceKind, level: u8, charging: Charging) -> Device {
        Device {
            id: name.into(), name: name.into(), reported_name: name.into(), kind, level: Some(level),
            approximate: false, charging, connected: true, parts: vec![], sources: vec![], last_seen: 0,
            minutes_left: None, low_at: 20, hidden: false, muted: false,
        }
    }

    #[test]
    fn one_place_per_device_up_to_the_limit() {
        let all: Vec<_> =
            (0..6).map(|i| device(&i.to_string(), DeviceKind::Mouse, 50 - i, Charging::Discharging)).collect();
        assert_eq!(places(&all, true).len(), MAX_ICONS);
        assert_eq!(places(&all[..2], true).len(), 2);
        assert_eq!(places(&all, false)[0].unwrap().name, "5");
        let laptop = device("pc", DeviceKind::Computer, 5, Charging::Discharging);
        assert_eq!(places(&[laptop.clone(), all[0].clone()], true)[0].unwrap().name, "0");
        assert_eq!(places(&[laptop], true).len(), 1);
        assert_eq!(places(&[], true), [None], "the app can always be reached");
    }

    /// Set ICON_PREVIEW to a folder to look at the icons as raw RGBA.
    #[test]
    fn every_icon_draws() {
        use DeviceKind::*;
        let kinds = [Mouse, Keyboard, Headset, Earbuds, Controller, Pen, Phone, Computer, Other];
        for (i, kind) in kinds.into_iter().enumerate() {
            for (level, charging) in [(9, Charging::Discharging), (64, Charging::Discharging), (100, Charging::Full)] {
                for pictured in [true, false] {
                    let image = icon(Some(&device("x", kind, level, charging)), pictured);
                    assert_eq!(image.rgba().len(), SIZE * SIZE * 4);
                    if let Ok(dir) = std::env::var("ICON_PREVIEW") {
                        std::fs::write(format!("{dir}/{pictured}-{level:03}-{i}.rgba"), image.rgba()).unwrap();
                    }
                }
            }
        }
    }
}
