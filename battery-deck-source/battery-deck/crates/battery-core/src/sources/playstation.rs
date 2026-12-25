//! PlayStation controllers. The battery byte sits in normal input reports, so
//! this only listens.

use crate::model::Charging;

pub const SONY: u16 = 0x054c;

#[derive(Debug, Clone, Copy, PartialEq)]
pub enum Pad {
    DualSense,
    DualShock4,
}

pub fn identify(vendor: u16, product: u16) -> Option<(Pad, &'static str)> {
    match (vendor, product) {
        (SONY, 0x0ce6) => Some((Pad::DualSense, "DualSense")),
        (SONY, 0x0df2) => Some((Pad::DualSense, "DualSense Edge")),
        (SONY, 0x05c4 | 0x09cc) => Some((Pad::DualShock4, "DualShock 4")),
        _ => None,
    }
}

/// Level and state, or `None` for report types without a battery value, such as
/// the short Bluetooth report.
pub fn parse(pad: Pad, report: &[u8]) -> Option<(u8, Charging)> {
    let id = *report.first()?;
    let offset = match (pad, id) {
        (Pad::DualSense, 0x01) if report.len() >= 64 => 53,
        (Pad::DualSense, 0x31) if report.len() >= 55 => 54,
        (Pad::DualShock4, 0x01) if report.len() >= 64 => 30,
        (Pad::DualShock4, 0x11) if report.len() >= 33 => 32,
        _ => return None,
    };
    let status = report[offset];
    let raw = status & 0x0f;
    let step = |raw: u8| if raw >= 10 { 100 } else { raw * 10 + 5 };
    match pad {
        Pad::DualSense => match status >> 4 {
            0 => Some((step(raw), Charging::Discharging)),
            1 => Some((step(raw), Charging::Charging)),
            2 => Some((100, Charging::Full)),
            _ => None,
        },
        Pad::DualShock4 => match (status & 0x10 != 0, raw) {
            (false, _) => Some((step(raw), Charging::Discharging)),
            (true, 0..=10) => Some((step(raw), Charging::Charging)),
            (true, 11) => Some((100, Charging::Full)),
            _ => None,
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn report(id: u8, len: usize, at: usize, value: u8) -> Vec<u8> {
        let mut r = vec![0; len];
        r[0] = id;
        r[at] = value;
        r
    }

    #[test]
    fn known_reports() {
        use Charging::{Charging as Plugged, Discharging, Full};
        assert_eq!(parse(Pad::DualSense, &report(1, 64, 53, 0x06)), Some((65, Discharging)));
        assert_eq!(parse(Pad::DualSense, &report(0x31, 78, 54, 0x1a)), Some((100, Plugged)));
        assert_eq!(parse(Pad::DualSense, &report(0x31, 78, 54, 0x20)), Some((100, Full)));
        assert_eq!(parse(Pad::DualSense, &report(0x31, 78, 54, 0xf0)), None);
        assert_eq!(parse(Pad::DualShock4, &report(1, 64, 30, 0x1b)), Some((100, Full)));
        assert_eq!(parse(Pad::DualShock4, &report(0x11, 78, 32, 0x03)), Some((35, Discharging)));
    }

    #[test]
    fn short_report_has_no_battery() {
        assert_eq!(parse(Pad::DualSense, &report(1, 10, 5, 0xff)), None);
        assert_eq!(parse(Pad::DualSense, &[]), None);
    }
}
