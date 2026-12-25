import { invoke, isTauri } from "@tauri-apps/api/core";
import { listen } from "@tauri-apps/api/event";
import { demo } from "./demo";
import type { DevicePrefs, Point, Settings, Snapshot } from "./types";

export interface Api {
  snapshot(): Promise<Snapshot>;
  refresh(): Promise<void>;
  history(id: string, hours: number): Promise<Point[]>;
  settings(): Promise<Settings>;
  saveSettings(settings: Settings): Promise<void>;
  setDevicePrefs(id: string, prefs: DevicePrefs): Promise<void>;
  forget(id: string): Promise<void>;
  exportCsv(): Promise<string>;
  diagnostics(): Promise<string>;
  dropInFolder(): Promise<string>;
  autostart(): Promise<boolean>;
  setAutostart(enabled: boolean): Promise<void>;
  showMini(): Promise<void>;
  hideMini(): Promise<void>;
  openMain(): Promise<void>;
  openTaskbarSettings(): Promise<void>;
  onSnapshot(run: (s: Snapshot) => void): () => void;
  onSettings(run: (s: Settings) => void): () => void;
}

function on<T>(event: string, run: (payload: T) => void): () => void {
  const stop = listen<T>(event, (e) => run(e.payload));
  return () => void stop.then((f) => f());
}

const app: Api = {
  snapshot: () => invoke("get_snapshot"),
  refresh: () => invoke("refresh"),
  history: (id, hours) => invoke("get_history", { id, hours }),
  settings: () => invoke("get_settings"),
  saveSettings: (settings) => invoke("save_settings", { settings }),
  setDevicePrefs: (id, prefs) => invoke("set_device_prefs", { id, prefs }),
  forget: (id) => invoke("forget_device", { id }),
  exportCsv: () => invoke("export_csv"),
  diagnostics: () => invoke("get_diagnostics"),
  dropInFolder: () => invoke("get_drop_in_folder"),
  autostart: () => invoke("get_autostart"),
  setAutostart: (enabled) => invoke("set_autostart", { enabled }),
  showMini: () => invoke("show_mini"),
  hideMini: () => invoke("hide_mini"),
  openMain: () => invoke("open_main"),
  openTaskbarSettings: () => invoke("open_taskbar_settings"),
  onSnapshot: (run) => on("snapshot", run),
  onSettings: (run) => on("settings", run),
};

/** In a plain browser there is no engine, so sample data is shown and labelled. */
export const isDemo = !isTauri();
export const api: Api = isDemo ? demo() : app;
