use crate::{
    model::{Charging, Device},
    settings::Settings,
};
use serde::Serialize;
use std::collections::HashMap;

/// A device must climb this far above a limit before it can alert again.
const REARM: u8 = 5;

#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Serialize)]
#[serde(rename_all = "lowercase")]
pub enum AlertKind {
    Charged,
    Low,
    Critical,
}

#[derive(Debug, Clone, PartialEq, Serialize)]
pub struct Alert {
    pub device_id: String,
    pub kind: AlertKind,
    pub title: String,
    pub body: String,
}

/// Remembers what was already announced, so each drop alerts once.
#[derive(Default)]
pub struct Alerts {
    announced: HashMap<String, AlertKind>,
}

impl Alerts {
    /// `minute` is local minutes after midnight, for quiet hours.
    pub fn check(&mut self, devices: &[Device], settings: &Settings, minute: u16) -> Vec<Alert> {
        let silent = !settings.notifications || settings.quiet_hours.contains(minute);
        devices.iter().filter_map(|d| self.check_one(d, settings, silent)).collect()
    }

    pub fn forget(&mut self, id: &str) {
        self.announced.remove(id);
    }

    fn check_one(&mut self, d: &Device, settings: &Settings, silent: bool) -> Option<Alert> {
        let level = d.level.filter(|_| d.connected)?;
        let powered = matches!(d.charging, Charging::Charging | Charging::Full);
        // A device limit below the general critical level still gets both warnings in order.
        let critical_at = settings.critical_at.min(d.low_at.saturating_sub(1));

        let announced = self.announced.get(&d.id).copied();
        let rearm = match announced {
            Some(AlertKind::Charged) => !powered,
            Some(AlertKind::Critical | AlertKind::Low) => {
                powered || level >= d.low_at.saturating_add(REARM).min(100)
            }
            None => false,
        };
        if rearm {
            self.announced.remove(&d.id);
        }
        let announced = announced.filter(|_| !rearm);

        let kind = if powered {
            let limit = settings.charged_at?;
            (level >= limit).then_some(AlertKind::Charged)
        } else if level <= critical_at {
            Some(AlertKind::Critical)
        } else if level <= d.low_at {
            Some(AlertKind::Low)
        } else {
            None
        }?;
        // While silent nothing is marked as announced, so it is sent once quiet hours end.
        if silent || d.hidden || d.muted || announced.is_some_and(|a| a >= kind) {
            return None;
        }
        self.announced.insert(d.id.clone(), kind);
        let about = if d.approximate { "about " } else { "" };
        let (title, body) = match kind {
            AlertKind::Critical => (
                format!("{} is almost empty", d.name),
                format!("Battery is at {about}{level}%. Charge it now."),
            ),
            AlertKind::Low => (
                format!("{} is running low", d.name),
                format!("Battery is at {about}{level}%."),
            ),
            AlertKind::Charged => (
                format!("{} is charged", d.name),
                format!("Battery is at {about}{level}%. You can unplug it."),
            ),
        };
        Some(Alert { device_id: d.id.clone(), kind, title, body })
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::model::DeviceKind;

    fn dev(level: u8, charging: Charging) -> Device {
        Device {
            id: "x".into(),
            name: "Mouse".into(),
            reported_name: "Mouse".into(),
            kind: DeviceKind::Mouse,
            level: Some(level),
            approximate: false,
            charging,
            connected: true,
            parts: vec![],
            sources: vec![],
            last_seen: 0,
            minutes_left: None,
            low_at: 20,
            hidden: false,
            muted: false,
        }
    }

    fn kinds(a: &mut Alerts, s: &Settings, d: Device) -> Vec<AlertKind> {
        a.check(&[d], s, 720).into_iter().map(|x| x.kind).collect()
    }

    #[test]
    fn once_per_drop_and_rearms() {
        let (mut a, s) = (Alerts::default(), Settings::default());
        let (discharging, charging) = (Charging::Discharging, Charging::Charging);
        assert_eq!(kinds(&mut a, &s, dev(21, discharging)), []);
        assert_eq!(kinds(&mut a, &s, dev(20, discharging)), [AlertKind::Low]);
        assert_eq!(kinds(&mut a, &s, dev(21, discharging)), []);
        assert_eq!(kinds(&mut a, &s, dev(19, discharging)), []); // jitter
        assert_eq!(kinds(&mut a, &s, dev(10, discharging)), [AlertKind::Critical]);
        assert_eq!(kinds(&mut a, &s, dev(12, discharging)), []);
        assert_eq!(kinds(&mut a, &s, dev(40, charging)), []);
        assert_eq!(kinds(&mut a, &s, dev(18, discharging)), [AlertKind::Low]);
    }

    #[test]
    fn charged_alert_is_opt_in() {
        let mut a = Alerts::default();
        let mut s = Settings::default();
        assert_eq!(kinds(&mut a, &s, dev(90, Charging::Charging)), []);
        s.charged_at = Some(80);
        assert_eq!(kinds(&mut a, &s, dev(80, Charging::Charging)), [AlertKind::Charged]);
        assert_eq!(kinds(&mut a, &s, dev(95, Charging::Full)), []);
    }

    #[test]
    fn quiet_hours_delay_but_do_not_drop() {
        let mut a = Alerts::default();
        let mut s = Settings::default();
        s.quiet_hours.enabled = true;
        assert!(a.check(&[dev(5, Charging::Discharging)], &s, 60).is_empty());
        assert_eq!(a.check(&[dev(5, Charging::Discharging)], &s, 481).len(), 1);
    }

    #[test]
    fn offline_and_muted_stay_quiet() {
        let (mut a, s) = (Alerts::default(), Settings::default());
        let d = dev(5, Charging::Discharging);
        assert!(kinds(&mut a, &s, Device { connected: false, ..d.clone() }).is_empty());
        assert!(kinds(&mut a, &s, Device { muted: true, ..d }).is_empty());
    }
}
