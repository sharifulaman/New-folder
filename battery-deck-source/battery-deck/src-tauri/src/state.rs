use battery_core::{sources::Runner, Engine, Settings, Snapshot};
use std::{
    path::PathBuf,
    sync::{mpsc, Arc, Mutex, MutexGuard},
    thread,
    time::Duration,
};
use tauri::{AppHandle, Emitter};
use tauri_plugin_notification::NotificationExt;

pub struct App {
    engine: Mutex<Engine>,
    runner: Runner,
    wake: mpsc::Sender<()>,
    woken: Mutex<Option<mpsc::Receiver<()>>>,
}

impl App {
    pub fn open(dir: PathBuf) -> Self {
        let (wake, woken) = mpsc::channel();
        Self {
            runner: Engine::runner(&dir),
            engine: Mutex::new(Engine::open(dir, now())),
            wake,
            woken: Mutex::new(Some(woken)),
        }
    }

    /// A panic elsewhere must not lock the user out of their data.
    pub fn engine(&self) -> MutexGuard<'_, Engine> {
        self.engine.lock().unwrap_or_else(|e| e.into_inner())
    }

    /// Checks devices now instead of at the next interval.
    pub fn wake(&self) {
        let _ = self.wake.send(());
    }
}

pub fn now() -> i64 {
    chrono::Utc::now().timestamp()
}

/// Sends the latest state to the windows and the tray.
pub fn publish(app: &AppHandle, snapshot: &Snapshot, settings: &Settings) {
    let _ = app.emit("snapshot", snapshot);
    crate::tray::update(app, snapshot, settings);
}

pub fn start_polling(app: AppHandle, state: Arc<App>) {
    let Some(woken) = state.woken.lock().unwrap_or_else(|e| e.into_inner()).take() else { return };
    thread::spawn(move || loop {
        // The engine is not locked here, so the windows stay responsive.
        let (readings, statuses) = state.runner.run();
        let (outcome, settings) = {
            let mut engine = state.engine();
            (engine.apply(readings, statuses, now()), engine.settings().clone())
        };
        publish(&app, &outcome.snapshot, &settings);
        for alert in outcome.alerts {
            if let Err(e) = app.notification().builder().title(alert.title).body(alert.body).show() {
                eprintln!("notification failed: {e}");
            }
        }
        let pause = Duration::from_secs(state.engine().settings().poll_seconds.into());
        let _ = woken.recv_timeout(pause);
        while woken.try_recv().is_ok() {}
    });
}
