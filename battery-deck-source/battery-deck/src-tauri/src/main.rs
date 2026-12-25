#![cfg_attr(not(debug_assertions), windows_subsystem = "windows")]

mod commands;
mod state;
mod tray;

use state::App;
use std::sync::Arc;
use tauri::{Manager, WindowEvent};

fn main() {
    tauri::Builder::default()
        // Must be first: a second launch only brings up the running app.
        .plugin(tauri_plugin_single_instance::init(|app, _, _| show_main(app)))
        .plugin(tauri_plugin_notification::init())
        .plugin(tauri_plugin_autostart::Builder::new().build())
        .invoke_handler(tauri::generate_handler![
            commands::get_snapshot,
            commands::refresh,
            commands::get_history,
            commands::get_settings,
            commands::save_settings,
            commands::set_device_prefs,
            commands::forget_device,
            commands::export_csv,
            commands::get_diagnostics,
            commands::get_drop_in_folder,
            commands::get_autostart,
            commands::set_autostart,
            commands::show_mini,
            commands::hide_mini,
            commands::open_main,
            commands::open_taskbar_settings,
        ])
        .setup(|app| {
            let handle = app.handle();
            let state = Arc::new(App::open(app.path().app_data_dir()?));
            app.manage(state.clone());
            tray::create(handle)?;
            if !state.engine().settings().start_hidden {
                show_main(handle);
            }
            state::start_polling(handle.clone(), state);
            Ok(())
        })
        .on_menu_event(|app, event| tray::on_menu(app, event.id.as_ref()))
        .on_window_event(|window, event| {
            // Closing keeps the app in the tray, so alerts still arrive.
            if let WindowEvent::CloseRequested { api, .. } = event {
                api.prevent_close();
                let _ = window.hide();
            }
        })
        .run(tauri::generate_context!())
        .expect("Battery Deck could not start");
}

pub fn show_main(app: &tauri::AppHandle) {
    if let Some(window) = app.get_webview_window("main") {
        let _ = window.show();
        let _ = window.unminimize();
        let _ = window.set_focus();
    }
}
