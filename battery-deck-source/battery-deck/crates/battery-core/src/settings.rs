use crate::model::DeviceKind;
use serde::{Deserialize, Serialize};
use std::collections::BTreeMap;

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct Settings {
    pub poll_seconds: u32,
    pub notifications: bool,
    pub low_at: u8,
    pub critical_at: u8,
    /// Alert when a charging device reaches this level. `None` turns it off.
    pub charged_at: Option<u8>,
    pub quiet_hours: QuietHours,
    pub theme: Theme,
    pub start_hidden: bool,
    pub taskbar: TaskbarStyle,
    /// Extra space between the row and the hidden-icons arrow.
    pub taskbar_gap: u16,
    pub devices: BTreeMap<String, DevicePrefs>,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "lowercase")]
pub enum Theme {
    #[default]
    System,
    Light,
    Dark,
}

/// How levels show outside the window.
#[derive(Debug, Clone, Copy, PartialEq, Eq, Serialize, Deserialize, Default)]
#[serde(rename_all = "lowercase")]
pub enum TaskbarStyle {
    /// Icon and percentage in one line on the Windows taskbar. Other systems use `Icons`.
    #[default]
    Row,
    /// One tray icon per device.
    Icons,
    /// One tray icon with the lowest level.
    Lowest,
}

/// Local-time window, in minutes after midnight. May cross midnight.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(default)]
pub struct QuietHours {
    pub enabled: bool,
    pub from: u16,
    pub to: u16,
}

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize, Default)]
#[serde(default)]
pub struct DevicePrefs {
    pub name: Option<String>,
    pub kind: Option<DeviceKind>,
    pub low_at: Option<u8>,
    pub hidden: bool,
    pub muted: bool,
}

impl Default for QuietHours {
    fn default() -> Self {
        Self { enabled: false, from: 22 * 60, to: 8 * 60 }
    }
}

impl QuietHours {
    pub fn contains(&self, minute: u16) -> bool {
        self.enabled
            && if self.from <= self.to {
                (self.from..self.to).contains(&minute)
            } else {
                minute >= self.from || minute < self.to
            }
    }
}

impl Default for Settings {
    fn default() -> Self {
        Self {
            poll_seconds: 60,
            notifications: true,
            low_at: 20,
            critical_at: 10,
            charged_at: None,
            quiet_hours: QuietHours::default(),
            theme: Theme::System,
            start_hidden: false,
            taskbar: TaskbarStyle::Row,
            taskbar_gap: 0,
            devices: BTreeMap::new(),
        }
    }
}

impl Settings {
    /// Forces every value into its valid range, whoever wrote the file.
    pub fn sanitized(mut self) -> Self {
        self.poll_seconds = self.poll_seconds.clamp(15, 3600);
        self.low_at = self.low_at.clamp(5, 95);
        self.critical_at = self.critical_at.clamp(1, self.low_at - 1);
        self.charged_at = self.charged_at.map(|v| v.clamp(50, 100));
        self.taskbar_gap = self.taskbar_gap.min(2000);
        self.quiet_hours.from = self.quiet_hours.from.min(1439);
        self.quiet_hours.to = self.quiet_hours.to.min(1439);
        for prefs in self.devices.values_mut() {
            prefs.name = prefs
                .name
                .take()
                .map(|n| n.trim().chars().take(60).collect::<String>())
                .filter(|n| !n.is_empty());
            prefs.low_at = prefs.low_at.map(|v| v.clamp(5, 95));
        }
        self
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn quiet_hours_cross_midnight() {
        let q = QuietHours { enabled: true, from: 1320, to: 480 };
        assert!(q.contains(1400) && q.contains(0) && q.contains(479));
        assert!(!q.contains(480) && !q.contains(700));
        assert!(!QuietHours { enabled: false, ..q }.contains(0));
    }

    #[test]
    fn old_or_bad_files_become_valid() {
        let s: Settings =
            serde_json::from_str(r#"{"poll_seconds":0,"low_at":0,"critical_at":90,"new_key":1}"#).unwrap();
        let s = s.sanitized();
        assert_eq!((s.poll_seconds, s.low_at, s.critical_at), (15, 5, 4));
    }
}
