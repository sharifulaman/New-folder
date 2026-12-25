//! Opens HID devices that need a vendor protocol and hands them to the parsers.
#![cfg(any(windows, target_os = "macos"))]

use super::{address_key, find_address, hidpp, playstation, Source};
use crate::model::{DeviceKind, Reading};
use hidapi::{DeviceInfo, HidApi, HidDevice};
use std::{collections::HashSet, time::{Duration, Instant}};

const LOGITECH: u16 = 0x046d;
const REPLY_MS: i32 = 350;

pub struct VendorHid;

struct Hid<'a>(&'a HidDevice);

impl hidpp::Transport for Hid<'_> {
    fn write(&mut self, report: &[u8]) -> Result<(), String> {
        self.0.write(report).map(drop).map_err(|e| e.to_string())
    }
    fn read(&mut self) -> Result<Option<Vec<u8>>, String> {
        let mut buf = [0u8; 64];
        let n = self.0.read_timeout(&mut buf, REPLY_MS).map_err(|e| e.to_string())?;
        Ok((n > 0).then(|| buf[..n].to_vec()))
    }
}

impl Source for VendorHid {
    fn name(&self) -> &'static str {
        "Vendor protocols"
    }

    fn read(&self) -> Result<Vec<Reading>, String> {
        let api = HidApi::new().map_err(|e| e.to_string())?;
        let mut seen = HashSet::new();
        let mut out = Vec::new();
        for info in api.device_list() {
            let logitech = info.vendor_id() == LOGITECH
                && matches!((info.usage_page(), info.usage()), (0xff00, 0x0002) | (0xff43, 0x0202));
            let pad = playstation::identify(info.vendor_id(), info.product_id())
                .filter(|_| info.usage_page() == 1 && info.usage() == 5);
            if (!logitech && pad.is_none()) || !seen.insert(info.path().to_owned()) {
                continue;
            }
            // Another program may hold the device; the others still count.
            let Ok(device) = info.open_device(&api) else { continue };
            if logitech {
                self.logitech(info, &device, &mut out);
            } else if let Some((pad, name)) = pad {
                out.extend(self.pad(info, &device, pad, name));
            }
        }
        Ok(out)
    }
}

impl VendorHid {
    fn logitech(&self, info: &DeviceInfo, device: &HidDevice, out: &mut Vec<Reading>) {
        let mut io = Hid(device);
        let direct = match hidpp::read_device(&mut io, hidpp::DIRECT) {
            Ok(found) => found,
            Err(_) => return,
        };
        let is_direct = direct.is_some();
        let mut found: Vec<_> = direct.into_iter().map(|f| (0, f)).collect();
        if !is_direct {
            // A receiver has up to six paired devices.
            for slot in 1..=6 {
                match hidpp::read_device(&mut io, slot) {
                    Ok(Some(f)) => found.push((slot, f)),
                    Ok(None) => {}
                    Err(_) => break,
                }
            }
        }
        for (slot, f) in found {
            // Over Bluetooth the serial is the address, which joins this with the system's row.
            let address = info.serial_number().and_then(find_address).filter(|_| is_direct);
            let key = match (address, f.unit) {
                (Some(a), _) => address_key(&a),
                (None, Some(unit)) => format!("logitech:{unit}"),
                (None, None) => format!("logitech:{:04x}:{slot}:{}", info.product_id(), f.name),
            };
            let mut r = Reading::new(key, f.name, self.name());
            r.level = Some(f.battery.level);
            r.approximate = f.battery.approximate;
            r.charging = f.battery.charging;
            out.push(r);
        }
    }

    fn pad(&self, info: &DeviceInfo, device: &HidDevice, pad: playstation::Pad, name: &str) -> Option<Reading> {
        let until = Instant::now() + Duration::from_millis(400);
        let mut buf = [0u8; 128];
        while Instant::now() < until {
            let n = device.read_timeout(&mut buf, 100).ok()?;
            if let Some((level, charging)) = playstation::parse(pad, &buf[..n]) {
                let key = match info.serial_number().and_then(find_address) {
                    Some(a) => address_key(&a),
                    None => format!("sony:{:04x}", info.product_id()),
                };
                let mut r = Reading::new(key, name, self.name());
                r.kind = DeviceKind::Controller;
                // Ten steps, so within about 5%.
                (r.level, r.approximate, r.charging) = (Some(level), true, charging);
                return Some(r);
            }
        }
        None
    }
}
