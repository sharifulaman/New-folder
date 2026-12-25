use crate::{model::Charging, storage::write_atomic};
use serde::{Deserialize, Serialize};
use std::{
    collections::{BTreeMap, HashMap},
    fs, io,
    io::{BufRead, Write},
    path::PathBuf,
};

pub const KEEP_SECONDS: i64 = 30 * 24 * 3600;
/// An unchanged level is still written this often, so time in use can be measured.
pub const HEARTBEAT_SECONDS: i64 = 600;

#[derive(Debug, Clone, Copy, PartialEq, Serialize, Deserialize)]
pub struct Point {
    pub t: i64,
    pub level: u8,
    pub charging: Charging,
}

#[derive(Serialize, Deserialize)]
struct Line {
    id: String,
    #[serde(flatten)]
    point: Point,
}

/// Append-only JSON-lines log, held in memory and trimmed to 30 days.
pub struct History {
    path: PathBuf,
    points: HashMap<String, Vec<Point>>,
    last_trim: i64,
}

impl History {
    pub fn open(path: PathBuf, now: i64) -> Self {
        let mut points: HashMap<String, Vec<Point>> = HashMap::new();
        if let Ok(file) = fs::File::open(&path) {
            // `split` rather than `lines`: damaged bytes must not end the read.
            for raw in io::BufReader::new(file).split(b'\n').map_while(Result::ok) {
                if let Ok(line) = serde_json::from_slice::<Line>(&raw) {
                    if line.point.t > now - KEEP_SECONDS && line.point.t <= now + 60 {
                        points.entry(line.id).or_default().push(line.point);
                    }
                }
            }
        }
        for list in points.values_mut() {
            list.sort_by_key(|p| p.t);
        }
        let mut history = Self { path, points, last_trim: now };
        let _ = history.rewrite();
        history
    }

    pub fn record(&mut self, id: &str, point: Point) -> io::Result<()> {
        let list = self.points.entry(id.to_owned()).or_default();
        if let Some(last) = list.last() {
            let same = last.level == point.level && last.charging == point.charging;
            if point.t <= last.t || (same && point.t - last.t < HEARTBEAT_SECONDS) {
                return Ok(());
            }
        }
        list.push(point);
        if point.t - self.last_trim > 24 * 3600 {
            self.last_trim = point.t;
            for list in self.points.values_mut() {
                list.retain(|p| p.t > point.t - KEEP_SECONDS);
            }
            self.points.retain(|_, list| !list.is_empty());
            return self.rewrite();
        }
        if let Some(dir) = self.path.parent() {
            fs::create_dir_all(dir)?;
        }
        let mut line = serde_json::to_vec(&Line { id: id.to_owned(), point })?;
        line.push(b'\n');
        fs::OpenOptions::new().create(true).append(true).open(&self.path)?.write_all(&line)
    }

    pub fn points(&self, id: &str, since: i64) -> &[Point] {
        let list = self.points.get(id).map_or(&[][..], Vec::as_slice);
        &list[list.partition_point(|p| p.t < since)..]
    }

    pub fn forget(&mut self, id: &str) -> io::Result<()> {
        self.points.remove(id);
        self.rewrite()
    }

    pub fn to_csv(&self, names: &BTreeMap<String, String>) -> String {
        let mut out = String::from("time_utc,device,level_percent,state\n");
        let mut ids: Vec<_> = self.points.keys().collect();
        ids.sort();
        for id in ids {
            let name = csv_field(names.get(id).unwrap_or(id));
            for p in &self.points[id] {
                let time = chrono::DateTime::from_timestamp(p.t, 0)
                    .map(|t| t.format("%Y-%m-%dT%H:%M:%SZ").to_string())
                    .unwrap_or_default();
                let state = format!("{:?}", p.charging).to_lowercase();
                out.push_str(&format!("{time},{name},{},{state}\n", p.level));
            }
        }
        out
    }

    fn rewrite(&mut self) -> io::Result<()> {
        let mut out = Vec::new();
        for (id, list) in &self.points {
            for point in list {
                serde_json::to_writer(&mut out, &Line { id: id.clone(), point: *point })?;
                out.push(b'\n');
            }
        }
        write_atomic(&self.path, &out)
    }
}

/// Quotes a field, and stops spreadsheets from running a device name as a formula.
fn csv_field(raw: &str) -> String {
    let guard = if raw.starts_with(['=', '+', '-', '@', '\t', '\r']) { "'" } else { "" };
    format!("\"{guard}{}\"", raw.replace('"', "\"\""))
}

#[cfg(test)]
mod tests {
    use super::*;

    fn p(t: i64, level: u8) -> Point {
        Point { t, level, charging: Charging::Discharging }
    }

    #[test]
    fn survives_restart_and_damage() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("h.jsonl");
        let now = 10_000_000;
        let mut h = History::open(path.clone(), now);
        h.record("a", p(now, 80)).unwrap();
        h.record("a", p(now + 60, 80)).unwrap(); // unchanged, skipped
        h.record("a", p(now + 120, 79)).unwrap();
        fs::OpenOptions::new().append(true).open(&path).unwrap().write_all(b"{\"id\":\"a\",\xff\n").unwrap();
        let h = History::open(path, now + 200);
        assert_eq!(h.points("a", 0), &[p(now, 80), p(now + 120, 79)]);
        assert_eq!(h.points("a", now + 1).len(), 1);
    }

    #[test]
    fn drops_old_points() {
        let dir = tempfile::tempdir().unwrap();
        let path = dir.path().join("h.jsonl");
        let mut h = History::open(path.clone(), 1000);
        h.record("a", p(1000, 80)).unwrap();
        h.record("b", p(1000 + KEEP_SECONDS + 1, 50)).unwrap();
        assert!(h.points("a", 0).is_empty());
        assert_eq!(fs::read_to_string(path).unwrap().lines().count(), 1);
    }

    #[test]
    fn csv_is_safe_to_open() {
        assert_eq!(csv_field("=cmd|\"x\""), "\"'=cmd|\"\"x\"\"\"");
    }
}
