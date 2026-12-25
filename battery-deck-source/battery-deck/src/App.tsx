import { useCallback, useEffect, useState } from "react";
import { api, isDemo } from "./api";
import { DeviceCell } from "./DeviceCell";
import { DevicePanel } from "./DevicePanel";
import { headline, levelText, urgency } from "./format";
import { SettingsView } from "./SettingsView";
import type { Settings, Snapshot } from "./types";

function useEngine() {
  const [snapshot, setSnapshot] = useState<Snapshot>();
  const [settings, setSettings] = useState<Settings>();
  const [error, setError] = useState("");
  const onError = useCallback((e: unknown) => setError(e instanceof Error ? e.message : String(e)), []);

  useEffect(() => {
    // Listen first, then load, so an update in between is not lost.
    const stops = [api.onSnapshot(setSnapshot), api.onSettings(setSettings)];
    api.snapshot().then((s) => setSnapshot((now) => now ?? s), onError);
    api.settings().then((s) => setSettings((now) => now ?? s), onError);
    return () => stops.forEach((stop) => stop());
  }, [onError]);

  const theme = settings?.theme ?? "system";
  useEffect(() => {
    document.documentElement.dataset.theme = theme;
  }, [theme]);

  return { snapshot, settings, error, setError, onError };
}

export function App() {
  const { snapshot, settings, error, setError, onError } = useEngine();
  const [selected, setSelected] = useState<string>();
  const [open, setOpen] = useState(false); // narrow windows show one side at a time
  const [view, setView] = useState<"devices" | "settings">("devices");
  const [showHidden, setShowHidden] = useState(false);
  const [checking, setChecking] = useState(false);

  useEffect(() => setChecking(false), [snapshot]);

  const problem = error && (
    <p className="error" role="alert">{error} <button type="button" className="quiet" onClick={() => setError("")}>Dismiss</button></p>
  );
  if (!snapshot || !settings) return problem || null;
  if (view === "settings") {
    return <>{problem}<SettingsView settings={settings} snapshot={snapshot} onError={onError} onClose={() => setView("devices")} /></>;
  }

  const now = snapshot.taken_at || Math.floor(Date.now() / 1000);
  const shown = snapshot.devices.filter((d) => !d.hidden);
  const hidden = snapshot.devices.filter((d) => d.hidden);
  const current = snapshot.devices.find((d) => d.id === selected) ?? shown[0];
  const first = snapshot.taken_at === 0;
  const top = first ? { title: "Looking for devices", note: "This takes a few seconds." } : headline(snapshot.devices, settings.critical_at);

  return (
    <>
      {problem}
      {isDemo && <p className="demo">Sample data. Run the desktop app to see your own devices.</p>}
      <main className={`home${open ? " open" : ""}`}>
        <header className="top">
          <div><h1>{top.title}</h1><p>{top.note}</p></div>
          <nav>
            <button type="button" disabled={checking} onClick={() => { setChecking(true); api.refresh().catch(onError); }}>{checking ? "Checking" : "Check now"}</button>
            <button type="button" onClick={() => api.showMini().catch(onError)}>Mini window</button>
            <button type="button" onClick={() => setView("settings")}>Settings</button>
          </nav>
        </header>
        <div className="list">
          {[...shown, ...(showHidden ? hidden : [])].map((d) => (
            <DeviceCell key={d.id} device={d} criticalAt={settings.critical_at} now={now} selected={d.id === current?.id}
              onSelect={() => { setSelected(d.id); setOpen(true); }} />
          ))}
          {shown.length === 0 && !first && (
            <div className="empty">
              <p>Check that the device is on and paired. A device that does not report its battery cannot be shown.</p>
              <button type="button" onClick={() => setView("settings")}>See where the app looks</button>
            </div>
          )}
          {hidden.length > 0 && (
            <button type="button" className="quiet" onClick={() => setShowHidden(!showHidden)}>{showHidden ? "Hide" : "Show"} hidden devices ({hidden.length})</button>
          )}
        </div>
        {current && (
          <DevicePanel key={current.id} device={current} prefs={settings.devices[current.id]} criticalAt={settings.critical_at}
            now={now} onError={onError} onBack={() => setOpen(false)} />
        )}
      </main>
    </>
  );
}

/** Small always-on-top window. The whole surface can be dragged. */
export function Mini() {
  const { snapshot, settings } = useEngine();
  if (!snapshot || !settings) return null;
  const devices = snapshot.devices.filter((d) => d.connected && !d.hidden);
  return (
    <main className="mini" data-tauri-drag-region>
      <ul data-tauri-drag-region>
        {devices.map((d) => (
          <li key={d.id} className={urgency(d, settings.critical_at)}>
            <span className="cell-fill" style={{ width: `${d.level ?? 0}%` }} />
            <span className="mini-name">{d.name}</span><span>{levelText(d)}</span>
          </li>
        ))}
        {devices.length === 0 && <li>No devices connected</li>}
      </ul>
      <footer data-tauri-drag-region>
        <button type="button" className="quiet" onClick={() => api.openMain()}>Open</button>
        <button type="button" className="quiet" onClick={() => api.hideMini()}>Close</button>
      </footer>
    </main>
  );
}
