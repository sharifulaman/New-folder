//! macOS: the I/O registry and System Information, read with Apple's own tools.

use super::{address_key, find_address};
use crate::model::{Charging, DeviceKind, Part, Reading};
use plist::Value;

#[cfg(target_os = "macos")]
mod live {
    use super::*;
    use crate::sources::{output, Source};

    /// Apple and other HID accessories that publish `BatteryPercent`.
    pub struct IoRegistry;
    impl Source for IoRegistry {
        fn name(&self) -> &'static str {
            "I/O Registry"
        }
        fn read(&self) -> Result<Vec<Reading>, String> {
            let xml = output("/usr/sbin/ioreg", &["-r", "-k", "BatteryPercent", "-a"])?;
            parse_ioreg(&xml, self.name())
        }
    }

    /// Everything Bluetooth, including each earbud and its case.
    pub struct SystemProfiler;
    impl Source for SystemProfiler {
        fn name(&self) -> &'static str {
            "Bluetooth"
        }
        fn read(&self) -> Result<Vec<Reading>, String> {
            let json = output("/usr/sbin/system_profiler", &["SPBluetoothDataType", "-json"])?;
            parse_profiler(&json, self.name())
        }
    }

    pub struct Computer;
    impl Source for Computer {
        fn name(&self) -> &'static str {
            "This computer"
        }
        fn read(&self) -> Result<Vec<Reading>, String> {
            let text = output("/usr/bin/pmset", &["-g", "batt"])?;
            Ok(parse_pmset(&String::from_utf8_lossy(&text), self.name()).into_iter().collect())
        }
    }
}
#[cfg(target_os = "macos")]
pub use live::*;

fn percent(raw: &str) -> Option<u8> {
    raw.trim().trim_end_matches('%').trim().parse().ok().filter(|l| *l <= 100)
}

pub fn parse_ioreg(xml: &[u8], source: &'static str) -> Result<Vec<Reading>, String> {
    // ioreg prints nothing at all when no device matches.
    if xml.iter().all(u8::is_ascii_whitespace) {
        return Ok(vec![]);
    }
    let root: Value = plist::from_bytes(xml).map_err(|e| e.to_string())?;
    let items = root.as_array().ok_or("unexpected ioreg output")?;
    Ok(items
        .iter()
        .filter_map(Value::as_dictionary)
        .filter_map(|d| {
            let text = |k: &str| d.get(k).and_then(Value::as_string).unwrap_or_default().trim();
            let level = d.get("BatteryPercent")?.as_unsigned_integer().filter(|l| *l <= 100)? as u8;
            let name = Some(text("Product")).filter(|n| !n.is_empty()).unwrap_or("Wireless device");
            let key = match find_address(text("DeviceAddress")).or_else(|| find_address(text("SerialNumber"))) {
                Some(a) => address_key(&a),
                None => format!("ioreg:{name}:{}", text("SerialNumber")),
            };
            Some(Reading { level: Some(level), ..Reading::new(key, name, source) })
        })
        .collect())
}

pub fn parse_profiler(json: &[u8], source: &'static str) -> Result<Vec<Reading>, String> {
    let root: serde_json::Value = serde_json::from_slice(json).map_err(|e| e.to_string())?;
    let mut out = Vec::new();
    for controller in root["SPBluetoothDataType"].as_array().into_iter().flatten() {
        for (list, connected) in [("device_connected", true), ("device_not_connected", false)] {
            for device in controller[list].as_array().into_iter().flatten().filter_map(|d| d.as_object()) {
                for (name, info) in device {
                    let Some(address) = info["device_address"].as_str().and_then(find_address) else { continue };
                    let level = |k: &str| info[k].as_str().and_then(percent);
                    let mut r = Reading::new(address_key(&address), name, source);
                    for (label, k) in [
                        ("Left", "device_batteryLevelLeft"),
                        ("Right", "device_batteryLevelRight"),
                        ("Case", "device_batteryLevelCase"),
                    ] {
                        if let Some(level) = level(k) {
                            r.parts.push(Part { label: label.into(), level });
                        }
                    }
                    // For earbuds the weaker bud decides; the case is not in use.
                    let buds = r.parts.iter().filter(|p| p.label != "Case").map(|p| p.level).min();
                    r.level = level("device_batteryLevelMain").or(buds).or(level("device_batteryLevel"));
                    r.connected = connected;
                    r.kind = match info["device_minorType"].as_str().unwrap_or_default() {
                        "Mouse" | "Trackpad" => DeviceKind::Mouse,
                        "Keyboard" => DeviceKind::Keyboard,
                        "Headset" | "Headphones" if r.parts.is_empty() => DeviceKind::Headset,
                        "Headset" | "Headphones" => DeviceKind::Earbuds,
                        "Gamepad" => DeviceKind::Controller,
                        _ => r.kind,
                    };
                    out.push(r);
                }
            }
        }
    }
    Ok(out)
}

pub fn parse_pmset(text: &str, source: &'static str) -> Option<Reading> {
    let line = text.lines().find(|l| l.contains("InternalBattery"))?;
    let end = line.find('%')?;
    let start = line[..end].rfind(|c: char| !c.is_ascii_digit()).map_or(0, |i| i + 1);
    let mut r = Reading::new("computer", "This computer", source);
    r.kind = DeviceKind::Computer;
    r.level = percent(&line[start..end]);
    let state = &line[end..];
    r.charging = if state.contains("discharging") {
        Charging::Discharging
    } else if state.contains("charged") {
        Charging::Full
    } else if state.contains("charging") && !state.contains("not charging") {
        Charging::Charging
    } else {
        Charging::Unknown
    };
    Some(r)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn ioreg() {
        assert!(parse_ioreg(b"\n", "t").unwrap().is_empty());
        let xml = br#"<?xml version="1.0" encoding="UTF-8"?><plist version="1.0"><array><dict>
            <key>Product</key><string>Magic Mouse</string><key>BatteryPercent</key><integer>83</integer>
            <key>DeviceAddress</key><string>aa-bb-cc-11-22-33</string></dict><dict/></array></plist>"#;
        let got = parse_ioreg(xml, "t").unwrap();
        assert_eq!(got.len(), 1);
        assert_eq!((got[0].key.as_str(), got[0].level, got[0].kind), ("bt:aabbcc112233", Some(83), DeviceKind::Mouse));
    }

    #[test]
    fn profiler() {
        let json = br#"{"SPBluetoothDataType":[{"device_connected":[{"My AirPods":{
            "device_address":"AA:BB:CC:11:22:33","device_batteryLevelCase":"20%","device_batteryLevelLeft":"70%",
            "device_batteryLevelRight":"65%","device_minorType":"Headphones"}}],
            "device_not_connected":[{"Old mouse":{"device_address":"AA:BB:CC:11:22:44"}}]}]}"#;
        let got = parse_profiler(json, "t").unwrap();
        assert_eq!((got[0].level, got[0].parts.len(), got[0].kind), (Some(65), 3, DeviceKind::Earbuds));
        assert_eq!((got[1].level, got[1].connected), (None, false));
    }

    #[test]
    fn pmset() {
        let t = "Now drawing from 'Battery Power'\n -InternalBattery-0 (id=1)\t85%; discharging; 4:10 remaining";
        let r = parse_pmset(t, "t").unwrap();
        assert_eq!((r.level, r.charging), (Some(85), Charging::Discharging));
        assert!(parse_pmset("Now drawing from 'AC Power'", "t").is_none());
    }
}
