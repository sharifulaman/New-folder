use serde::{Deserialize, Serialize};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "lowercase")]
pub enum DeviceKind {
    Mouse,
    Keyboard,
    Headset,
    Earbuds,
    Controller,
    Pen,
    Phone,
    Computer,
    #[default]
    Other,
}

impl DeviceKind {
    /// Best guess from a product name, used when the system gives no type.
    pub fn from_name(name: &str) -> Self {
        let n = name.to_lowercase();
        let has = |words: &[&str]| words.iter().any(|w| n.contains(w));
        if has(&["airpods", "buds", "earbud", "earphone"]) {
            Self::Earbuds
        } else if has(&["headset", "headphone", "hands-free", "wh-1000", "beats"]) {
            Self::Headset
        } else if has(&["controller", "gamepad", "dualsense", "dualshock", "joy-con"]) {
            Self::Controller
        } else if has(&["keyboard", "keys"]) {
            Self::Keyboard
        } else if has(&["mouse", "trackpad", "trackball", "mx master", "mx anywhere"]) {
            Self::Mouse
        } else if has(&["pen", "stylus", "pencil"]) {
            Self::Pen
        } else if has(&["phone"]) {
            Self::Phone
        } else {
            Self::Other
        }
    }
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "lowercase")]
pub enum Charging {
    Discharging,
    Charging,
    Full,
    #[default]
    Unknown,
}

/// One cell of a device that has several, such as an earbud case.
#[derive(Debug, Clone, PartialEq, Eq, Serialize, Deserialize)]
pub struct Part {
    pub label: String,
    pub level: u8,
}

/// What a single source saw. `key` is stable across restarts.
#[derive(Debug, Clone, PartialEq)]
pub struct Reading {
    pub key: String,
    pub name: String,
    pub kind: DeviceKind,
    pub level: Option<u8>,
    /// True when the device reports steps ("medium") rather than a percentage.
    pub approximate: bool,
    pub charging: Charging,
    pub connected: bool,
    pub parts: Vec<Part>,
    pub source: &'static str,
}

impl Reading {
    pub fn new(key: impl Into<String>, name: impl Into<String>, source: &'static str) -> Self {
        let name = name.into();
        Self {
            key: key.into(),
            kind: DeviceKind::from_name(&name),
            name,
            level: None,
            approximate: false,
            charging: Charging::Unknown,
            connected: true,
            parts: Vec::new(),
            source,
        }
    }
}

/// A device as the user sees it, after merging and preferences.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Device {
    pub id: String,
    pub name: String,
    /// Name reported by the device, kept so a rename can be undone.
    pub reported_name: String,
    pub kind: DeviceKind,
    pub level: Option<u8>,
    pub approximate: bool,
    pub charging: Charging,
    pub connected: bool,
    pub parts: Vec<Part>,
    pub sources: Vec<String>,
    /// Unix seconds of the last successful reading.
    pub last_seen: i64,
    /// Minutes of use left, or minutes to full while charging.
    pub minutes_left: Option<u32>,
    pub low_at: u8,
    pub hidden: bool,
    pub muted: bool,
}

#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct SourceStatus {
    pub name: &'static str,
    pub devices: usize,
    pub error: Option<String>,
}

#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct Snapshot {
    pub taken_at: i64,
    pub devices: Vec<Device>,
    pub sources: Vec<SourceStatus>,
}

/// Turns a Bluetooth address in any common notation into 12 lowercase hex digits.
pub fn normalize_address(raw: &str) -> Option<String> {
    let raw = raw.trim();
    let hex: String = raw.chars().filter(|c| !matches!(c, ':' | '-' | '_')).collect();
    let valid = hex.len() == 12
        && hex.chars().all(|c| c.is_ascii_hexdigit())
        && hex.chars().any(|c| c != '0');
    valid.then(|| hex.to_lowercase())
}

/// Stable, non-reversible-at-a-glance id, so addresses are not stored or shown.
pub fn device_id(key: &str) -> String {
    // FNV-1a: must not change between versions, unlike std's hasher.
    let hash = key.bytes().fold(0xcbf2_9ce4_8422_2325u64, |h, b| {
        (h ^ u64::from(b)).wrapping_mul(0x0000_0100_0000_01b3)
    });
    format!("{hash:016x}")
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn addresses_share_one_form() {
        for raw in ["AA:BB:CC:11:22:33", "aa-bb-cc-11-22-33", "AABBCC112233"] {
            assert_eq!(normalize_address(raw).as_deref(), Some("aabbcc112233"));
        }
        assert_eq!(normalize_address("00:00:00:00:00:00"), None);
        assert_eq!(normalize_address("serial-1234"), None);
    }

    #[test]
    fn ids_never_change() {
        assert_eq!(device_id(""), "cbf29ce484222325");
        assert_eq!(device_id("a"), "af63dc4c8601ec8c");
    }

    #[test]
    fn kinds_from_names() {
        assert_eq!(DeviceKind::from_name("MX Keys S"), DeviceKind::Keyboard);
        assert_eq!(DeviceKind::from_name("Galaxy Buds2"), DeviceKind::Earbuds);
        assert_eq!(DeviceKind::from_name("Thing"), DeviceKind::Other);
    }
}
