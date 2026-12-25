//! Linux: UPower and BlueZ over D-Bus, plus the kernel's own files as a fallback.

use super::{address_key, find_address, Source};
use crate::model::{Charging, DeviceKind, Reading};
use std::{collections::HashMap, fs, path::PathBuf};
use zbus::{
    blocking::{Connection, Proxy},
    zvariant::{OwnedObjectPath, OwnedValue},
};

type Props = HashMap<String, OwnedValue>;

fn get<T: TryFrom<OwnedValue>>(props: &Props, name: &str) -> Option<T> {
    props.get(name)?.try_clone().ok()?.try_into().ok()
}

fn text(props: &Props, name: &str) -> String {
    get::<String>(props, name).unwrap_or_default().trim().to_owned()
}

/// UPower and sysfs describe the same hardware, so they must build the same key.
fn key(serial: &str, native: &str) -> String {
    let base = native.rsplit('/').next().unwrap_or(native);
    match find_address(serial).or_else(|| find_address(base)) {
        Some(a) => address_key(&a),
        None if !serial.is_empty() && !base.starts_with("BAT") => format!("serial:{serial}"),
        None => format!("native:{base}"),
    }
}

fn is_missing(e: &zbus::Error) -> bool {
    matches!(e, zbus::Error::MethodError(name, ..)
        if name.as_str().ends_with("ServiceUnknown") || name.as_str().ends_with("NameHasNoOwner"))
}

pub struct UPower;

impl Source for UPower {
    fn name(&self) -> &'static str {
        "UPower"
    }

    fn read(&self) -> Result<Vec<Reading>, String> {
        let bus = Connection::system().map_err(|e| e.to_string())?;
        let paths: Vec<OwnedObjectPath> = bus
            .call_method(
                Some("org.freedesktop.UPower"),
                "/org/freedesktop/UPower",
                Some("org.freedesktop.UPower"),
                "EnumerateDevices",
                &(),
            )
            .and_then(|m| m.body().deserialize())
            .map_err(|e| if is_missing(&e) { "UPower is not installed".into() } else { e.to_string() })?;
        let mut out = Vec::new();
        for path in paths {
            // A device can vanish between the two calls; skip it.
            let props = bus
                .call_method(
                    Some("org.freedesktop.UPower"),
                    &path,
                    Some("org.freedesktop.DBus.Properties"),
                    "GetAll",
                    &("org.freedesktop.UPower.Device",),
                )
                .and_then(|m| m.body().deserialize::<Props>());
            if let Ok(props) = props {
                out.extend(upower_reading(&props, self.name()));
            }
        }
        Ok(out)
    }
}

fn upower_reading(props: &Props, source: &'static str) -> Option<Reading> {
    let kind = get::<u32>(props, "Type")?;
    let own_battery = get::<bool>(props, "PowerSupply").unwrap_or(false);
    // 1 is mains power. 0 is unknown. A UPS (3) is not an accessory.
    if matches!(kind, 0 | 1 | 3) || !get::<bool>(props, "IsPresent").unwrap_or(true) {
        return None;
    }
    let native = text(props, "NativePath");
    let mut r = Reading::new(key(&text(props, "Serial"), &native), text(props, "Model"), source);
    r.kind = match kind {
        2 | 11 if own_battery => DeviceKind::Computer,
        5 | 14 => DeviceKind::Mouse,
        6 => DeviceKind::Keyboard,
        8 => DeviceKind::Phone,
        12 => DeviceKind::Controller,
        10 | 13 => DeviceKind::Pen,
        17 | 19 => DeviceKind::Headset,
        _ => r.kind,
    };
    if r.kind == DeviceKind::Computer {
        r.name = "This computer".into();
    } else if r.name.is_empty() {
        r.name = "Wireless device".into();
    }
    let percent = get::<f64>(props, "Percentage")?;
    r.level = Some(percent.clamp(0.0, 100.0).round() as u8);
    // BatteryLevel 1 means "none": the percentage is real, not a rough step.
    r.approximate = get::<u32>(props, "BatteryLevel").is_some_and(|l| l > 1);
    r.charging = match get::<u32>(props, "State").unwrap_or(0) {
        1 | 5 => Charging::Charging,
        2 | 3 | 6 => Charging::Discharging,
        4 => Charging::Full,
        _ => Charging::Unknown,
    };
    Some(r)
}

pub struct BlueZ;

impl Source for BlueZ {
    fn name(&self) -> &'static str {
        "Bluetooth"
    }

    fn read(&self) -> Result<Vec<Reading>, String> {
        let bus = Connection::system().map_err(|e| e.to_string())?;
        let proxy = Proxy::new(&bus, "org.bluez", "/", "org.freedesktop.DBus.ObjectManager")
            .map_err(|e| e.to_string())?;
        let objects: HashMap<OwnedObjectPath, HashMap<String, Props>> = proxy
            .call("GetManagedObjects", &())
            .map_err(|e| if is_missing(&e) { "Bluetooth service is not running".into() } else { e.to_string() })?;
        let source = self.name();
        Ok(objects
            .values()
            .filter_map(|ifaces| {
                let dev = ifaces.get("org.bluez.Device1")?;
                let address = find_address(&text(dev, "Address"))?;
                let mut r = Reading::new(address_key(&address), text(dev, "Alias"), source);
                r.level = ifaces.get("org.bluez.Battery1").and_then(|b| get::<u8>(b, "Percentage")).filter(|l| *l <= 100);
                r.connected = get::<bool>(dev, "Connected").unwrap_or(false);
                r.kind = match text(dev, "Icon").as_str() {
                    "input-mouse" => DeviceKind::Mouse,
                    "input-keyboard" => DeviceKind::Keyboard,
                    "input-gaming" => DeviceKind::Controller,
                    "input-tablet" => DeviceKind::Pen,
                    "phone" => DeviceKind::Phone,
                    "audio-headset" | "audio-headphones" if r.kind != DeviceKind::Earbuds => DeviceKind::Headset,
                    _ => r.kind,
                };
                Some(r)
            })
            .collect())
    }
}

pub struct Sysfs {
    pub root: PathBuf,
}

impl Default for Sysfs {
    fn default() -> Self {
        Self { root: "/sys/class/power_supply".into() }
    }
}

impl Source for Sysfs {
    fn name(&self) -> &'static str {
        "Kernel"
    }

    fn read(&self) -> Result<Vec<Reading>, String> {
        let Ok(entries) = fs::read_dir(&self.root) else { return Ok(vec![]) };
        let source = self.name();
        Ok(entries
            .flatten()
            .filter_map(|entry| {
                let file = |n: &str| fs::read_to_string(entry.path().join(n)).ok().map(|s| s.trim().to_owned());
                if file("type")? != "Battery" || file("present").as_deref() == Some("0") {
                    return None;
                }
                let native = entry.file_name().to_string_lossy().into_owned();
                let name = file("model_name").unwrap_or_default();
                let mut r = Reading::new(key(&file("serial_number").unwrap_or_default(), &native), name, source);
                if file("scope").as_deref() != Some("Device") {
                    r.kind = DeviceKind::Computer;
                    r.name = "This computer".into();
                } else if r.name.is_empty() {
                    r.name = "Wireless device".into();
                }
                r.level = file("capacity").and_then(|c| c.parse().ok()).filter(|l: &u8| *l <= 100);
                if r.level.is_none() {
                    r.approximate = true;
                    r.level = match file("capacity_level").as_deref() {
                        Some("Critical") => Some(5),
                        Some("Low") => Some(15),
                        Some("Normal") => Some(55),
                        Some("High") => Some(80),
                        Some("Full") => Some(100),
                        _ => None,
                    };
                }
                r.charging = match file("status").as_deref() {
                    Some("Charging") => Charging::Charging,
                    Some("Discharging") => Charging::Discharging,
                    Some("Full") => Charging::Full,
                    _ => Charging::Unknown,
                };
                r.connected = file("online").as_deref() != Some("0");
                Some(r)
            })
            .collect())
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn kernel_files() {
        let dir = tempfile::tempdir().unwrap();
        let add = |name: &str, files: &[(&str, &str)]| {
            let d = dir.path().join(name);
            fs::create_dir(&d).unwrap();
            for (f, v) in files {
                fs::write(d.join(f), format!("{v}\n")).unwrap();
            }
        };
        add("AC", &[("type", "Mains")]);
        add("BAT0", &[("type", "Battery"), ("capacity", "77"), ("status", "Charging"), ("serial_number", "12")]);
        add("hidpp_battery_0", &[
            ("type", "Battery"), ("scope", "Device"), ("model_name", "Wireless Mouse M720"),
            ("serial_number", "405e-aa-bb"), ("capacity_level", "Normal"), ("status", "Discharging"), ("online", "1"),
        ]);
        add("hid-aa:bb:cc:11:22:33-battery", &[("type", "Battery"), ("scope", "Device"), ("capacity", "40")]);
        let mut got = Sysfs { root: dir.path().into() }.read().unwrap();
        got.sort_by(|a, b| a.key.cmp(&b.key));
        let view: Vec<_> = got.iter().map(|r| (r.key.as_str(), r.level, r.approximate, r.kind)).collect();
        assert_eq!(view, [
            ("bt:aabbcc112233", Some(40), false, DeviceKind::Other),
            ("native:BAT0", Some(77), false, DeviceKind::Computer),
            ("serial:405e-aa-bb", Some(55), true, DeviceKind::Mouse),
        ]);
    }
}
