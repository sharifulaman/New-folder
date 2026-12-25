use crate::model::{Charging, DeviceKind, Reading};
use std::collections::BTreeMap;

/// One device after combining every source that saw it.
#[derive(Debug, Clone, PartialEq)]
pub struct Merged {
    pub reading: Reading,
    pub sources: Vec<String>,
}

/// Joins readings with the same key. A live, exact level beats a rough one;
/// on a tie the source listed first wins. Gaps are filled from the others.
pub fn merge(readings: Vec<Reading>) -> Vec<Merged> {
    let mut groups: BTreeMap<String, Vec<Reading>> = BTreeMap::new();
    for r in readings {
        groups.entry(r.key.clone()).or_default().push(r);
    }
    groups
        .into_values()
        .map(|mut group| {
            // Stable sort keeps source order on ties.
            group.sort_by_key(|r| (!r.connected, r.level.is_none(), r.approximate));
            let mut sources: Vec<String> = Vec::new();
            for r in &group {
                if !sources.iter().any(|s| s == r.source) {
                    sources.push(r.source.to_owned());
                }
            }
            let mut rest = group.into_iter();
            let mut best = rest.next().expect("groups are never empty");
            for other in rest.filter(|o| o.connected == best.connected) {
                if best.charging == Charging::Unknown {
                    best.charging = other.charging;
                }
                if best.kind == DeviceKind::Other {
                    best.kind = other.kind;
                }
                if best.parts.is_empty() {
                    best.parts = other.parts;
                }
            }
            Merged { reading: best, sources }
        })
        .collect()
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn exact_live_reading_wins_and_gaps_fill() {
        let rough = Reading {
            level: Some(50),
            approximate: true,
            charging: Charging::Charging,
            ..Reading::new("k", "Pad", "rough")
        };
        let exact = Reading { level: Some(63), ..Reading::new("k", "Pad", "exact") };
        let stale = Reading { level: Some(99), connected: false, ..Reading::new("k", "Pad", "stale") };
        let out = merge(vec![stale, rough, exact]);
        assert_eq!(out.len(), 1);
        let r = &out[0].reading;
        assert_eq!((r.level, r.approximate, r.charging, r.connected), (Some(63), false, Charging::Charging, true));
        assert_eq!(out[0].sources, ["exact", "rough", "stale"]);
    }

    #[test]
    fn different_devices_stay_apart() {
        let out = merge(vec![Reading::new("a", "Same", "s"), Reading::new("b", "Same", "s")]);
        assert_eq!(out.len(), 2);
    }
}
