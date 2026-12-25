use crate::{history::Point, model::Charging};

/// Longer gaps mean the device or computer was off, so they are not counted as use.
const MAX_GAP: i64 = 1500;
const MIN_USE: i64 = 30 * 60;
const MIN_CHANGE: i32 = 3;
const MAX_MINUTES: f64 = 60.0 * 24.0 * 365.0;

/// Minutes of use left (or to full), from the current run of the battery.
/// `None` until there is enough data to say something honest.
pub fn minutes_left(points: &[Point], approximate: bool) -> Option<u32> {
    if approximate {
        return None;
    }
    let last = points.last()?;
    let direction = match last.charging {
        Charging::Charging => 1,
        Charging::Full => return None,
        _ => -1,
    };
    let charging = |p: &Point| p.charging == Charging::Charging;
    let mut first = last;
    let mut used = 0;
    for pair in points.windows(2).rev() {
        let (a, b) = (&pair[0], &pair[1]);
        let change = i32::from(b.level) - i32::from(a.level);
        // One point the wrong way is sensor noise; more means a new run.
        if charging(a) != charging(last) || change * direction < -1 {
            break;
        }
        let gap = b.t - a.t;
        if gap <= MAX_GAP {
            used += gap;
        } else if change != 0 {
            // Level moved while nobody was watching: the rate is unknown.
            break;
        }
        first = a;
    }
    let change = (i32::from(last.level) - i32::from(first.level)) * direction;
    if used < MIN_USE || change < MIN_CHANGE {
        return None;
    }
    let remaining = if direction > 0 { 100 - i32::from(last.level) } else { i32::from(last.level) };
    let minutes = f64::from(remaining) * (used as f64 / 60.0) / f64::from(change);
    (minutes <= MAX_MINUTES).then_some(minutes.round() as u32)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn run(from: u8, to: u8, step: i64, charging: Charging, t0: i64) -> Vec<Point> {
        let n = i64::from(from.abs_diff(to));
        (0..=n)
            .map(|i| {
                let level = if to < from { from - i as u8 } else { from + i as u8 };
                Point { t: t0 + i * step, level, charging }
            })
            .collect()
    }

    #[test]
    fn steady_drain() {
        // 1% every 10 minutes, 40% left
        assert_eq!(minutes_left(&run(60, 40, 600, Charging::Discharging, 0), false), Some(400));
    }

    #[test]
    fn charging_counts_up() {
        assert_eq!(minutes_left(&run(50, 80, 120, Charging::Charging, 0), false), Some(40));
    }

    #[test]
    fn ignores_time_switched_off() {
        let mut pts = run(60, 50, 600, Charging::Discharging, 0);
        pts.extend(run(50, 40, 600, Charging::Discharging, 1_000_000));
        assert_eq!(minutes_left(&pts, false), Some(400));
    }

    #[test]
    fn starts_again_after_a_charge() {
        let mut pts = run(30, 10, 60, Charging::Discharging, 0);
        pts.extend(run(90, 80, 600, Charging::Discharging, 5000));
        assert_eq!(minutes_left(&pts, false), Some(800));
    }

    #[test]
    fn says_nothing_without_enough_data() {
        assert_eq!(minutes_left(&[], false), None);
        assert_eq!(minutes_left(&run(60, 58, 600, Charging::Discharging, 0), false), None);
        assert_eq!(minutes_left(&run(60, 40, 600, Charging::Discharging, 0), true), None);
    }
}
