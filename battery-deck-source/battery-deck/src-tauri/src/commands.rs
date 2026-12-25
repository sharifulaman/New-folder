use crate::state::{now, publish, App};
use battery_core::{history::Point, DevicePrefs, Settings, Snapshot};
use std::{fs, sync::Arc};
use tauri::{AppHandle, Emitter, Manager, State};
use tauri_plugin_autostart::ManagerExt;

type Result<T> = std::result::Result<T, String>;

fn text(e: impl std::fmt::Display) -> String {
    e.to_string()
}

#[tauri::command]
pub fn get_snapshot(state: State<'_, Arc<App>>) -> Snapshot {
    state.engine().snapshot()
}

#[tauri::command]
pub fn refresh(state: State<'_, Arc<App>>) {
    state.wake();
}

#[tauri::command]
pub fn get_history(state: State<'_, Arc<App>>, id: String, hours: u32) -> Vec<Point> {
    state.engine().history(&id, now() - i64::from(hours) * 3600)
}

#[tauri::command]
pub fn get_settings(state: State<'_, Arc<App>>) -> Settings {
    state.engine().settings().clone()
}

/// Every settings change goes out to both windows and the tray.
fn announce(app: &AppHandle, state: &App) {
    let (settings, snapshot) = {
        let engine = state.engine();
        (engine.settings().clone(), engine.snapshot())
    };
    let _ = app.emit("settings", &settings);
    publish(app, &snapshot, &settings);
}

#[tauri::command]
pub async fn save_settings(app: AppHandle, state: State<'_, Arc<App>>, settings: Settings) -> Result<()> {
    let faster = {
        let mut engine = state.engine();
        let before = engine.settings().poll_seconds;
        engine.set_settings(settings).map_err(text)?;
        engine.settings().poll_seconds < before
    };
    if faster {
        state.wake(); // otherwise the old, longer wait would run out first
    }
    announce(&app, &state);
    Ok(())
}

#[tauri::command]
pub async fn set_device_prefs(app: AppHandle, state: State<'_, Arc<App>>, id: String, prefs: DevicePrefs) -> Result<()> {
    state.engine().set_device_prefs(&id, prefs).map_err(text)?;
    announce(&app, &state);
    Ok(())
}

#[tauri::command]
pub async fn forget_device(app: AppHandle, state: State<'_, Arc<App>>, id: String) -> Result<()> {
    state.engine().forget(&id).map_err(text)?;
    announce(&app, &state);
    Ok(())
}

/// Saves the history to the Downloads folder and returns the path.
#[tauri::command]
pub async fn export_csv(app: AppHandle, state: State<'_, Arc<App>>) -> Result<String> {
    let csv = state.engine().csv();
    let dir = app.path().download_dir().or_else(|_| app.path().home_dir()).map_err(text)?;
    fs::create_dir_all(&dir).map_err(text)?;
    let path = dir.join(format!("battery-history-{}.csv", chrono::Local::now().format("%Y%m%d-%H%M%S")));
    fs::write(&path, csv).map_err(text)?;
    Ok(path.display().to_string())
}

#[tauri::command]
pub fn get_diagnostics(state: State<'_, Arc<App>>) -> String {
    state.engine().diagnostics()
}

#[tauri::command]
pub fn get_drop_in_folder(state: State<'_, Arc<App>>) -> Result<String> {
    let dir = state.engine().drop_in_dir();
    fs::create_dir_all(&dir).map_err(text)?;
    Ok(dir.display().to_string())
}

#[tauri::command]
pub fn get_autostart(app: AppHandle) -> Result<bool> {
    app.autolaunch().is_enabled().map_err(text)
}

#[tauri::command]
pub fn set_autostart(app: AppHandle, enabled: bool) -> Result<()> {
    let launch = app.autolaunch();
    if enabled { launch.enable() } else { launch.disable() }.map_err(text)
}

#[tauri::command]
pub fn show_mini(app: AppHandle) -> Result<()> {
    let window = app.get_webview_window("mini").ok_or("The mini window is missing")?;
    window.show().map_err(text)
}

#[tauri::command]
pub fn hide_mini(app: AppHandle) -> Result<()> {
    let window = app.get_webview_window("mini").ok_or("The mini window is missing")?;
    window.hide().map_err(text)
}

#[tauri::command]
pub fn open_main(app: AppHandle) {
    crate::show_main(&app);
}

/// Opens the Windows page where tray icons can be set to always show.
#[tauri::command]
pub fn open_taskbar_settings() -> Result<()> {
    if cfg!(windows) {
        std::process::Command::new("explorer.exe").arg("ms-settings:taskbar").spawn().map(drop).map_err(text)
    } else {
        Err("This is only available on Windows".into())
    }
}
