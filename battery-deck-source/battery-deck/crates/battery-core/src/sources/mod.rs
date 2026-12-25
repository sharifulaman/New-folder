//! One file per route to a battery level. Each turns whatever the route offers
//! into `Reading`s. Parsing lives in plain functions so it is tested everywhere.

use crate::model::{normalize_address, Reading, SourceStatus};
use std::{
    path::PathBuf,
    sync::{
        atomic::{AtomicBool, Ordering},
        mpsc, Arc,
    },
    thread,
    time::{Duration, Instant},
};

pub mod dropin;
#[cfg(any(target_os = "macos", test))]
pub mod macos;
#[cfg(feature = "vendor-hid")]
pub mod vendor_hid;

#[cfg(any(all(feature = "vendor-hid", any(windows, target_os = "macos")), test))]
#[allow(dead_code)]
pub(crate) mod hidpp;
#[cfg(any(all(feature = "vendor-hid", any(windows, target_os = "macos")), test))]
#[allow(dead_code)]
pub(crate) mod playstation;

#[cfg(target_os = "linux")]
pub mod linux;
#[cfg(windows)]
pub mod windows;

pub trait Source: Send + Sync {
    fn name(&self) -> &'static str;
    fn read(&self) -> Result<Vec<Reading>, String>;
}

/// Sources for this system, most trusted first.
pub fn all(drop_in_dir: PathBuf) -> Vec<Box<dyn Source>> {
    #[allow(unused_mut)]
    let mut list: Vec<Box<dyn Source>> = Vec::new();
    #[cfg(target_os = "linux")]
    {
        list.push(Box::new(linux::UPower));
        list.push(Box::new(linux::BlueZ));
        list.push(Box::new(linux::Sysfs::default()));
    }
    #[cfg(windows)]
    {
        list.push(Box::new(windows::BleBattery));
        list.push(Box::new(windows::PnpBattery));
        list.push(Box::new(windows::XInput));
        list.push(Box::new(windows::Computer));
    }
    #[cfg(target_os = "macos")]
    {
        list.push(Box::new(macos::IoRegistry));
        list.push(Box::new(macos::SystemProfiler));
        list.push(Box::new(macos::Computer));
    }
    // On Linux the kernel already speaks these protocols and holds the devices.
    #[cfg(all(feature = "vendor-hid", any(windows, target_os = "macos")))]
    list.push(Box::new(vendor_hid::VendorHid));
    list.push(Box::new(dropin::DropIn { dir: drop_in_dir }));
    list
}

struct Slot {
    source: Arc<dyn Source>,
    busy: Arc<AtomicBool>,
}

/// Runs every source at once and gives up on the slow ones.
pub struct Runner {
    slots: Vec<Slot>,
    timeout: Duration,
}

/// Clears the flag even if a source panics.
struct Busy(Arc<AtomicBool>);
impl Drop for Busy {
    fn drop(&mut self) {
        self.0.store(false, Ordering::Release);
    }
}

impl Runner {
    pub fn new(sources: Vec<Box<dyn Source>>, timeout: Duration) -> Self {
        let slots = sources
            .into_iter()
            .map(|s| Slot { source: Arc::from(s), busy: Arc::default() })
            .collect();
        Self { slots, timeout }
    }

    pub fn run(&self) -> (Vec<Reading>, Vec<SourceStatus>) {
        let deadline = Instant::now() + self.timeout;
        let started: Vec<_> = self
            .slots
            .iter()
            .map(|slot| {
                // Never stack a second thread on a source that is still stuck.
                if slot.busy.swap(true, Ordering::AcqRel) {
                    return None;
                }
                let guard = Busy(slot.busy.clone());
                let source = slot.source.clone();
                let (tx, rx) = mpsc::channel();
                thread::spawn(move || {
                    let _guard = guard;
                    let _ = tx.send(source.read());
                });
                Some(rx)
            })
            .collect();

        let mut readings = Vec::new();
        let mut statuses = Vec::new();
        for (slot, rx) in self.slots.iter().zip(started) {
            let result = match rx {
                None => Err("still busy with an earlier check".to_owned()),
                Some(rx) => rx
                    .recv_timeout(deadline.saturating_duration_since(Instant::now()))
                    .unwrap_or_else(|e| {
                        Err(match e {
                            mpsc::RecvTimeoutError::Timeout => "took too long".to_owned(),
                            mpsc::RecvTimeoutError::Disconnected => "stopped unexpectedly".to_owned(),
                        })
                    }),
            };
            let (found, error) = match result {
                Ok(found) => (found, None),
                Err(e) => (Vec::new(), Some(e)),
            };
            statuses.push(SourceStatus { name: slot.source.name(), devices: found.len(), error });
            readings.extend(found);
        }
        (readings, statuses)
    }
}

/// Key shared by all sources that can see a Bluetooth address.
pub(crate) fn address_key(address: &str) -> String {
    format!("bt:{address}")
}

/// Finds a Bluetooth address inside a longer id, such as a device path.
pub(crate) fn find_address(text: &str) -> Option<String> {
    // Windows ids carry service GUIDs in braces, whose tail looks like an address.
    if let (Some(open), Some(close)) = (text.find('{'), text.find('}')) {
        if open < close {
            return find_address(&text[close + 1..]).or_else(|| find_address(&text[..open]));
        }
    }
    let is_hex = |c: &u8| c.is_ascii_hexdigit();
    let bytes = text.as_bytes();
    let edge = |i: usize| i >= bytes.len() || !bytes[i].is_ascii_hexdigit();
    for start in 0..bytes.len() {
        if start > 0 && is_hex(&bytes[start - 1]) {
            continue;
        }
        for len in [12, 17] {
            let Some(part) = text.get(start..start + len) else { continue };
            let separated = part.bytes().enumerate().all(|(i, b)| {
                if len == 17 && i % 3 == 2 { matches!(b, b':' | b'_' | b'-') } else { is_hex(&b) }
            });
            if separated && edge(start + len) {
                if let Some(a) = normalize_address(part) {
                    return Some(a);
                }
            }
        }
    }
    None
}

/// Runs a system tool and returns its output.
#[cfg(target_os = "macos")]
pub(crate) fn output(program: &str, args: &[&str]) -> Result<Vec<u8>, String> {
    let out = std::process::Command::new(program)
        .args(args)
        .output()
        .map_err(|e| format!("{program}: {e}"))?;
    if out.status.success() {
        Ok(out.stdout)
    } else {
        Err(format!("{program} ended with {}", out.status))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    struct Fake(&'static str, fn() -> Result<Vec<Reading>, String>);
    impl Source for Fake {
        fn name(&self) -> &'static str {
            self.0
        }
        fn read(&self) -> Result<Vec<Reading>, String> {
            (self.1)()
        }
    }

    #[test]
    fn one_bad_source_does_not_stop_the_rest() {
        let runner = Runner::new(
            vec![
                Box::new(Fake("slow", || {
                    thread::sleep(Duration::from_secs(2));
                    Ok(vec![])
                })),
                Box::new(Fake("panics", || panic!("on purpose"))),
                Box::new(Fake("fails", || Err("no".into()))),
                Box::new(Fake("works", || Ok(vec![Reading::new("a", "A", "works")]))),
            ],
            Duration::from_millis(300),
        );
        let (readings, statuses) = runner.run();
        assert_eq!(readings.len(), 1);
        let errors: Vec<_> = statuses.iter().map(|s| s.error.as_deref()).collect();
        assert_eq!(errors, [Some("took too long"), Some("stopped unexpectedly"), Some("no"), None]);
        let (_, statuses) = runner.run();
        assert_eq!(statuses[0].error.as_deref(), Some("still busy with an earlier check"));
        assert_eq!(statuses[1].error.as_deref(), Some("stopped unexpectedly"));
    }

    #[test]
    fn addresses_in_paths() {
        let want = Some("aabbcc112233".to_owned());
        for text in [
            "/org/bluez/hci0/dev_AA_BB_CC_11_22_33",
            "hid-aa:bb:cc:11:22:33-battery",
            r"BTHENUM\{0000111E-0000-1000-8000-00805F9B34FB}_VID&0002054C_PID&0CD3\7&1A&0&AABBCC112233_C00000000",
            r"BTHLE\DEV_AABBCC112233\8&2C&0&AABBCC112233",
        ] {
            assert_eq!(find_address(text), want, "{text}");
        }
        assert_eq!(find_address("hidpp_battery_0"), None);
    }
}
