use crate::{
    alerts::{Alert, Alerts},
    estimate,
    history::{History, Point},
    merge::{merge, Merged},
    model::*,
    settings::{DevicePrefs, Settings},
    sources::{self, Runner},
    storage::{load_json, save_json},
};
use chrono::Timelike;
use std::{
    collections::BTreeMap,
    io,
    path::{Path, PathBuf},
    time::Duration,
};

const SOURCE_TIMEOUT: Duration = Duration::from_secs(12);

pub struct ScanOutcome {
    pub snapshot: Snapshot,
    pub alerts: Vec<Alert>,
}

/// Holds all state. The app keeps one behind a lock; reading devices happens
/// outside it, through `runner()`, so the window never waits for hardware.
pub struct Engine {
    dir: PathBuf,
    settings: Settings,
    history: History,
    alerts: Alerts,
    known: BTreeMap<String, Device>,
    statuses: Vec<SourceStatus>,
    taken_at: i64,
}

impl Engine {
    pub fn open(dir: impl Into<PathBuf>, now: i64) -> Self {
        let dir = dir.into();
        let mut known: BTreeMap<String, Device> = load_json(&dir.join("devices.json"));
        for d in known.values_mut() {
            d.connected = false;
        }
        Self {
            settings: load_json::<Settings>(&dir.join("settings.json")).sanitized(),
            history: History::open(dir.join("history.jsonl"), now),
            alerts: Alerts::default(),
            known,
            statuses: Vec::new(),
            taken_at: 0,
            dir,
        }
    }

    pub fn runner(dir: &Path) -> Runner {
        Runner::new(sources::all(dir.join("devices.d")), SOURCE_TIMEOUT)
    }

    pub fn drop_in_dir(&self) -> PathBuf {
        self.dir.join("devices.d")
    }

    /// Takes in one round of readings and returns what changed for the user.
    pub fn apply(&mut self, readings: Vec<Reading>, statuses: Vec<SourceStatus>, now: i64) -> ScanOutcome {
        for d in self.known.values_mut() {
            d.connected = false;
        }
        for Merged { reading: r, sources } in merge(readings) {
            let id = device_id(&r.key);
            let old = self.known.get(&id);
            // A paired but switched-off device we never had a level for is just clutter.
            if r.level.is_none() && old.is_none() {
                continue;
            }
            if let (Some(level), true) = (r.level, r.connected) {
                // A full disk must not stop live readings.
                let _ = self.history.record(&id, Point { t: now, level, charging: r.charging });
            }
            let device = Device {
                id: id.clone(),
                name: r.name.clone(),
                reported_name: r.name,
                kind: r.kind,
                level: r.level.or(old.and_then(|d| d.level)),
                approximate: r.approximate,
                charging: r.charging,
                connected: r.connected && r.level.is_some(),
                parts: r.parts,
                sources,
                last_seen: if r.connected && r.level.is_some() { now } else { old.map_or(now, |d| d.last_seen) },
                minutes_left: None,
                low_at: self.settings.low_at,
                hidden: false,
                muted: false,
            };
            self.known.insert(id, device);
        }
        self.statuses = statuses;
        self.taken_at = now;
        let _ = save_json(&self.dir.join("devices.json"), &self.known);

        let snapshot = self.snapshot();
        let local = chrono::Local::now();
        let minute = (local.hour() * 60 + local.minute()) as u16;
        let alerts = self.alerts.check(&snapshot.devices, &self.settings, minute);
        ScanOutcome { snapshot, alerts }
    }

    /// Devices with the user's preferences applied, most urgent first.
    pub fn snapshot(&self) -> Snapshot {
        let mut devices: Vec<Device> = self.known.values().map(|d| self.decorate(d.clone())).collect();
        devices.sort_by_key(|d| {
            let powered = matches!(d.charging, Charging::Charging | Charging::Full);
            (!d.connected, powered, d.level, d.name.to_lowercase())
        });
        Snapshot { taken_at: self.taken_at, devices, sources: self.statuses.clone() }
    }

    fn decorate(&self, mut d: Device) -> Device {
        let default = DevicePrefs::default();
        let prefs = self.settings.devices.get(&d.id).unwrap_or(&default);
        d.name = prefs.name.clone().unwrap_or_else(|| d.reported_name.clone());
        d.kind = prefs.kind.unwrap_or(d.kind);
        d.low_at = prefs.low_at.unwrap_or(self.settings.low_at);
        d.hidden = prefs.hidden;
        d.muted = prefs.muted;
        d.minutes_left =
            d.connected.then(|| estimate::minutes_left(self.history.points(&d.id, 0), d.approximate)).flatten();
        d
    }

    pub fn settings(&self) -> &Settings {
        &self.settings
    }

    /// Saves general settings. Device preferences are kept as they are, because
    /// they have their own call and the caller's copy may be out of date.
    pub fn set_settings(&mut self, new: Settings) -> io::Result<()> {
        let devices = std::mem::take(&mut self.settings.devices);
        self.settings = Settings { devices, ..new }.sanitized();
        self.save_settings()
    }

    pub fn set_device_prefs(&mut self, id: &str, prefs: DevicePrefs) -> io::Result<()> {
        self.settings.devices.insert(id.to_owned(), prefs);
        self.settings = std::mem::take(&mut self.settings).sanitized();
        self.save_settings()
    }

    pub fn device_prefs(&self, id: &str) -> DevicePrefs {
        self.settings.devices.get(id).cloned().unwrap_or_default()
    }

    fn save_settings(&self) -> io::Result<()> {
        save_json(&self.dir.join("settings.json"), &self.settings)
    }

    pub fn history(&self, id: &str, since: i64) -> Vec<Point> {
        self.history.points(id, since).to_vec()
    }

    /// Removes a device and everything stored about it.
    pub fn forget(&mut self, id: &str) -> io::Result<()> {
        self.known.remove(id);
        self.alerts.forget(id);
        self.settings.devices.remove(id);
        self.save_settings()?;
        save_json(&self.dir.join("devices.json"), &self.known)?;
        self.history.forget(id)
    }

    pub fn csv(&self) -> String {
        let names = self.snapshot().devices.into_iter().map(|d| (d.id, d.name)).collect();
        self.history.to_csv(&names)
    }

    /// Plain text for bug reports. Uses reported names, never addresses.
    pub fn diagnostics(&self) -> String {
        let mut out = format!(
            "Battery Deck {} on {} {}\n\nSources\n",
            env!("CARGO_PKG_VERSION"),
            std::env::consts::OS,
            std::env::consts::ARCH
        );
        for s in &self.statuses {
            let state = s.error.as_deref().map_or_else(|| "ok".to_owned(), |e| format!("failed: {e}"));
            out.push_str(&format!("- {}: {} found, {state}\n", s.name, s.devices));
        }
        out.push_str("\nDevices\n");
        for d in self.snapshot().devices {
            let level = d.level.map_or("no level".into(), |l| format!("{l}%"));
            let about = if d.approximate { " (approximate)" } else { "" };
            let link = if d.connected { "connected" } else { "offline" };
            out.push_str(&format!(
                "- {} [{:?}] {level}{about}, {:?}, {link}, via {}\n",
                d.reported_name, d.kind, d.charging, d.sources.join(" + ")
            ));
        }
        out
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn r(key: &str, level: u8) -> Reading {
        Reading { level: Some(level), charging: Charging::Discharging, ..Reading::new(key, key, "test") }
    }

    #[test]
    fn full_cycle() {
        let dir = tempfile::tempdir().unwrap();
        let mut e = Engine::open(dir.path(), 1000);
        let mut s = e.settings().clone();
        s.low_at = 30;
        e.set_settings(s).unwrap();

        let out = e.apply(vec![r("mouse", 25), r("keys", 90)], vec![], 1000);
        assert_eq!(out.snapshot.devices[0].name, "mouse", "most urgent first");
        assert_eq!(out.alerts.len(), 1);

        let id = device_id("mouse");
        e.set_device_prefs(&id, DevicePrefs { name: Some("  Desk mouse ".into()), ..Default::default() }).unwrap();

        // Mouse goes away: still listed, offline, last level kept, last in order.
        let out = e.apply(vec![r("keys", 90)], vec![], 1060);
        let mouse = out.snapshot.devices.last().unwrap();
        assert_eq!((mouse.name.as_str(), mouse.connected, mouse.level, mouse.last_seen), ("Desk mouse", false, Some(25), 1000));

        // Everything survives a restart.
        let mut e = Engine::open(dir.path(), 1100);
        assert_eq!(e.snapshot().devices.len(), 2);
        assert_eq!(e.settings().low_at, 30);
        assert_eq!(e.history(&id, 0).len(), 1);

        e.forget(&id).unwrap();
        assert_eq!(Engine::open(dir.path(), 1100).snapshot().devices.len(), 1);
    }

    #[test]
    fn settings_save_keeps_device_prefs() {
        let dir = tempfile::tempdir().unwrap();
        let mut e = Engine::open(dir.path(), 0);
        let stale = e.settings().clone();
        e.set_device_prefs("x", DevicePrefs { muted: true, ..Default::default() }).unwrap();
        e.set_settings(stale).unwrap();
        assert!(e.device_prefs("x").muted);
    }

    #[test]
    fn devices_without_a_level_are_not_listed() {
        let dir = tempfile::tempdir().unwrap();
        let mut e = Engine::open(dir.path(), 0);
        let out = e.apply(vec![Reading::new("a", "Speaker", "test")], vec![], 10);
        assert!(out.snapshot.devices.is_empty());
    }
}
