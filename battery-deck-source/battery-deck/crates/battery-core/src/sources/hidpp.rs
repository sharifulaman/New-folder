//! Logitech HID++ 2.0, queries only. Works on a transport trait so the protocol
//! can be tested without a device.
//!
//! Message layout: report id, device index, feature index, function and
//! software id, then parameters. Long messages are 20 bytes.

use crate::model::Charging;

pub const LONG: u8 = 0x11;
/// The device itself, when it is not behind a receiver.
pub const DIRECT: u8 = 0xff;
/// Marks replies as ours when other Logitech software is running too.
const SOFTWARE_ID: u8 = 0x0b;

const ROOT: u8 = 0x00;
const DEVICE_INFO: u16 = 0x0003;
const DEVICE_NAME: u16 = 0x0005;
const BATTERY_STATUS: u16 = 0x1000;
const BATTERY_VOLTAGE: u16 = 0x1001;
const UNIFIED_BATTERY: u16 = 0x1004;

pub trait Transport {
    fn write(&mut self, report: &[u8]) -> Result<(), String>;
    /// Next input report, or `None` when nothing arrived in time.
    fn read(&mut self) -> Result<Option<Vec<u8>>, String>;
}

#[derive(Debug, PartialEq)]
pub struct Battery {
    pub level: u8,
    pub approximate: bool,
    pub charging: Charging,
}

#[derive(Debug, PartialEq)]
pub struct Found {
    pub name: String,
    /// Factory unit id; the same over cable, receiver and Bluetooth.
    pub unit: Option<String>,
    pub battery: Battery,
}

fn request(io: &mut dyn Transport, index: u8, feature: u8, function: u8, params: &[u8]) -> Result<Option<[u8; 16]>, String> {
    let call = (function << 4) | SOFTWARE_ID;
    let mut msg = [0u8; 20];
    msg[..4].copy_from_slice(&[LONG, index, feature, call]);
    msg[4..4 + params.len()].copy_from_slice(params);
    io.write(&msg)?;
    // Skip a limited number of unrelated reports, such as movement.
    for _ in 0..24 {
        let Some(r) = io.read()? else { return Ok(None) };
        if r.len() < 6 || r[1] != index {
            continue;
        }
        // 0x8f is the older error form, 0xff the newer one.
        if matches!(r[2], 0x8f | 0xff) && r[3] == feature && r[4] == call {
            return Ok(None);
        }
        if r[0] == LONG && r[2] == feature && r[3] == call && r.len() >= 20 {
            let mut out = [0u8; 16];
            out.copy_from_slice(&r[4..20]);
            return Ok(Some(out));
        }
    }
    Ok(None)
}

fn feature_index(io: &mut dyn Transport, index: u8, feature: u16) -> Result<Option<u8>, String> {
    let reply = request(io, index, ROOT, 0, &feature.to_be_bytes())?;
    Ok(reply.map(|p| p[0]).filter(|i| *i != 0))
}

/// Reads one device, or `None` if nothing answers there or it has no battery.
pub fn read_device(io: &mut dyn Transport, index: u8) -> Result<Option<Found>, String> {
    // An empty slot fails here, after a single timeout.
    if request(io, index, ROOT, 1, &[0, 0, 0x5a])?.is_none() {
        return Ok(None);
    }
    let Some(battery) = battery(io, index)? else { return Ok(None) };
    let unit = match feature_index(io, index, DEVICE_INFO)? {
        Some(f) => request(io, index, f, 0, &[])?
            .map(|p| p[1..5].iter().map(|b| format!("{b:02x}")).collect::<String>())
            .filter(|u| u != "00000000"),
        None => None,
    };
    let name = name(io, index)?.unwrap_or_else(|| "Logitech device".into());
    Ok(Some(Found { name, unit, battery }))
}

fn name(io: &mut dyn Transport, index: u8) -> Result<Option<String>, String> {
    let Some(f) = feature_index(io, index, DEVICE_NAME)? else { return Ok(None) };
    let Some(len) = request(io, index, f, 0, &[])?.map(|p| usize::from(p[0]).min(64)) else { return Ok(None) };
    let mut bytes = Vec::new();
    while bytes.len() < len {
        let Some(chunk) = request(io, index, f, 1, &[bytes.len() as u8])? else { break };
        bytes.extend_from_slice(&chunk);
    }
    bytes.truncate(len);
    let name = String::from_utf8_lossy(&bytes).trim_matches(['\0', ' ']).to_owned();
    Ok(Some(name).filter(|n| !n.is_empty()))
}

fn battery(io: &mut dyn Transport, index: u8) -> Result<Option<Battery>, String> {
    if let Some(f) = feature_index(io, index, UNIFIED_BATTERY)? {
        let caps = request(io, index, f, 0, &[])?;
        let status = request(io, index, f, 1, &[])?;
        if let (Some(caps), Some(status)) = (caps, status) {
            return Ok(unified(caps[1] & 0x02 != 0, &status));
        }
    }
    if let Some(f) = feature_index(io, index, BATTERY_STATUS)? {
        if let Some(p) = request(io, index, f, 0, &[])? {
            return Ok(status(&p));
        }
    }
    if let Some(f) = feature_index(io, index, BATTERY_VOLTAGE)? {
        if let Some(p) = request(io, index, f, 0, &[])? {
            return Ok(voltage(&p));
        }
    }
    Ok(None)
}

fn unified(has_percentage: bool, p: &[u8; 16]) -> Option<Battery> {
    let charging = match p[2] {
        0 => Charging::Discharging,
        1 | 2 => Charging::Charging,
        3 => Charging::Full,
        _ => Charging::Unknown,
    };
    let level = if has_percentage {
        p[0]
    } else {
        match p[1] {
            l if l & 8 != 0 => 90,
            l if l & 4 != 0 => 55,
            l if l & 2 != 0 => 15,
            l if l & 1 != 0 => 5,
            _ => return None,
        }
    };
    (level <= 100).then_some(Battery { level, approximate: !has_percentage, charging })
}

fn status(p: &[u8; 16]) -> Option<Battery> {
    let charging = match p[2] {
        0 => Charging::Discharging,
        1 | 2 | 4 => Charging::Charging,
        3 => Charging::Full,
        _ => Charging::Unknown,
    };
    let level = match (p[0], charging) {
        // Many of these devices send 0 while charging, meaning "not known".
        (0, Charging::Full) => 100,
        (0, Charging::Charging | Charging::Unknown) => return None,
        (l, _) => l,
    };
    // This feature moves in a few fixed steps, so it is never exact.
    (level <= 100).then_some(Battery { level, approximate: true, charging })
}

/// Typical single-cell lithium curve. An estimate, and marked as one.
fn voltage(p: &[u8; 16]) -> Option<Battery> {
    const CURVE: [(u16, u8); 8] =
        [(3500, 0), (3600, 5), (3700, 20), (3760, 40), (3830, 55), (3930, 70), (4050, 85), (4180, 100)];
    let mv = u16::from_be_bytes([p[0], p[1]]);
    if !(2500..=5000).contains(&mv) {
        return None;
    }
    let charging = match (p[2] & 0x80 != 0, p[2] & 0x07) {
        (false, _) => Charging::Discharging,
        (true, 1) => Charging::Full,
        (true, 0) => Charging::Charging,
        _ => Charging::Unknown,
    };
    let level = match CURVE.iter().position(|(v, _)| *v >= mv) {
        Some(0) => 0,
        None => 100,
        Some(i) => {
            let ((v0, l0), (v1, l1)) = (CURVE[i - 1], CURVE[i]);
            l0 + (u32::from(mv - v0) * u32::from(l1 - l0) / u32::from(v1 - v0)) as u8
        }
    };
    Some(Battery { level, approximate: true, charging })
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::collections::VecDeque;

    /// A pretend receiver with one device in slot 2.
    struct Fake {
        replies: VecDeque<Vec<u8>>,
        battery_feature: u16,
    }

    impl Transport for Fake {
        fn write(&mut self, m: &[u8]) -> Result<(), String> {
            assert_eq!(m.len(), 20);
            if m[1] != 2 {
                return Ok(()); // empty slot: silence
            }
            // Unrelated traffic arrives first.
            self.replies.push_back(vec![0x11, 2, 9, 0, 1, 2, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
            let mut r = vec![0u8; 20];
            r[..4].copy_from_slice(&m[..4]);
            let asked = u16::from_be_bytes([m[4], m[5]]);
            let payload: &[u8] = match (m[2], m[3] >> 4) {
                (0, 1) => &[4, 5, 0x5a],
                (0, 0) if asked == self.battery_feature => &[7],
                (0, 0) if asked == DEVICE_NAME => &[3],
                (0, 0) if asked == DEVICE_INFO => &[4],
                (0, 0) => &[0],
                (3, 0) => &[18],
                (3, 1) if m[4] == 0 => b"MX Master 3S Spec",
                (3, 1) => b"l",
                (4, 0) => &[1, 0xde, 0xad, 0xbe, 0xef],
                (7, 0) if self.battery_feature == UNIFIED_BATTERY => &[0x0f, 0x03],
                (7, 0) => &[50, 20, 0],
                (7, 1) => &[62, 4, 1],
                _ => &[],
            };
            let n = payload.len().min(16);
            r[4..4 + n].copy_from_slice(&payload[..n]);
            self.replies.push_back(r);
            Ok(())
        }
        fn read(&mut self) -> Result<Option<Vec<u8>>, String> {
            Ok(self.replies.pop_front())
        }
    }

    fn fake(battery_feature: u16) -> Fake {
        Fake { replies: VecDeque::new(), battery_feature }
    }

    #[test]
    fn reads_a_device_behind_a_receiver() {
        let mut io = fake(UNIFIED_BATTERY);
        assert_eq!(read_device(&mut io, 1).unwrap(), None);
        let found = read_device(&mut io, 2).unwrap().unwrap();
        assert_eq!(found.unit.as_deref(), Some("deadbeef"));
        assert!(found.name.starts_with("MX Master 3S"));
        assert_eq!(found.battery, Battery { level: 62, approximate: false, charging: Charging::Charging });
    }

    #[test]
    fn falls_back_to_the_older_feature() {
        let found = read_device(&mut fake(BATTERY_STATUS), 2).unwrap().unwrap();
        assert_eq!(found.battery, Battery { level: 50, approximate: true, charging: Charging::Discharging });
    }

    #[test]
    fn device_without_a_battery() {
        assert_eq!(read_device(&mut fake(0xffff), 2).unwrap(), None);
    }

    #[test]
    fn voltage_curve() {
        let at = |mv: u16| {
            let mut p = [0u8; 16];
            p[..2].copy_from_slice(&mv.to_be_bytes());
            voltage(&p).map(|b| b.level)
        };
        assert_eq!((at(3400), at(3760), at(4300), at(0)), (Some(0), Some(40), Some(100), None));
        assert!((3500..4200).all(|mv| at(mv) <= at(mv + 1)));
    }
}
