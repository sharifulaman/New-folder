//! Prints what this computer reports, without the app. Useful for bug reports.
//! Nothing is saved: state goes to a temporary folder that is removed after.

fn main() {
    let dir = std::env::temp_dir().join(format!("battery-probe-{}", std::process::id()));
    let (readings, statuses) = battery_core::Engine::runner(&dir).run();
    let now = chrono::Utc::now().timestamp();
    let mut engine = battery_core::Engine::open(&dir, now);
    engine.apply(readings, statuses, now);
    print!("{}", engine.diagnostics());
    let _ = std::fs::remove_dir_all(&dir);
}
