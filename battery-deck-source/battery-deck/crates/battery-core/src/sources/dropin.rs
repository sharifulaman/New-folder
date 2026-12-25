//! Devices described by JSON files that other programs write. Data only,
//! nothing in the folder is ever run.

use super::Source;
use crate::model::{Charging, DeviceKind, Reading};
use serde::Deserialize;
use std::{fs, io::Read, path::PathBuf, time::Duration};

const FRESH: Duration = Duration::from_secs(15 * 60);
const MAX_FILES: usize = 100;
const MAX_BYTES: u64 = 16 * 1024;

pub struct DropIn {
    pub dir: PathBuf,
}

#[derive(Deserialize)]
struct Entry {
    name: String,
    #[serde(default)]
    kind: Option<DeviceKind>,
    level: u8,
    #[serde(default)]
    charging: Option<bool>,
}

impl Source for DropIn {
    fn name(&self) -> &'static str {
        "Drop-in files"
    }

    fn read(&self) -> Result<Vec<Reading>, String> {
        let Ok(entries) = fs::read_dir(&self.dir) else { return Ok(vec![]) };
        let mut out = Vec::new();
        let mut bad = Vec::new();
        let files = entries.flatten().map(|e| e.path()).filter(|p| p.extension().is_some_and(|e| e == "json"));
        for path in files.take(MAX_FILES) {
            let file_name = path.file_name().unwrap_or_default().to_string_lossy().into_owned();
            let parsed = (|| {
                let file = fs::File::open(&path).ok()?;
                let meta = file.metadata().ok()?;
                if !meta.is_file() {
                    return None;
                }
                let age = meta.modified().ok()?.elapsed().unwrap_or_default();
                let mut text = String::new();
                file.take(MAX_BYTES).read_to_string(&mut text).ok()?;
                let entry: Entry = serde_json::from_str(&text).ok()?;
                let name = entry.name.trim().chars().take(60).collect::<String>();
                (entry.level <= 100 && !name.is_empty()).then_some((entry, name, age))
            })();
            let Some((entry, name, age)) = parsed else {
                bad.push(file_name);
                continue;
            };
            let mut r = Reading::new(format!("file:{file_name}"), name, self.name());
            r.kind = entry.kind.unwrap_or(r.kind);
            r.level = Some(entry.level);
            r.connected = age <= FRESH;
            r.charging = match entry.charging {
                Some(true) => Charging::Charging,
                Some(false) => Charging::Discharging,
                None => Charging::Unknown,
            };
            out.push(r);
        }
        // Only an all-bad folder is an error, or good files would be lost.
        if out.is_empty() && !bad.is_empty() {
            return Err(format!("could not read {}", bad.join(", ")));
        }
        Ok(out)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn reads_good_files_and_skips_bad() {
        let dir = tempfile::tempdir().unwrap();
        let src = DropIn { dir: dir.path().into() };
        assert!(src.read().unwrap().is_empty());
        let put = |n: &str, t: &str| fs::write(dir.path().join(n), t).unwrap();
        put("bad.json", r#"{"name":"x","level":400}"#);
        assert!(src.read().unwrap_err().contains("bad.json"));
        put("a.json", r#"{"name":"Studio headset","kind":"headset","level":64,"charging":false}"#);
        put("note.txt", "ignored");
        let got = src.read().unwrap();
        assert_eq!(got.len(), 1);
        assert_eq!((got[0].level, got[0].kind, got[0].connected), (Some(64), DeviceKind::Headset, true));
    }
}
