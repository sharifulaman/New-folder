import { useEffect, useState } from "react";
import { api } from "./api";
import { fromTime, toTime } from "./format";
import type { Settings, Snapshot } from "./types";

interface Props {
  settings: Settings;
  snapshot: Snapshot;
  onError: (e: unknown) => void;
  onClose: () => void;
}

const onWindows = navigator.userAgent.includes("Windows");
const percents = (from: number, to: number) => Array.from({ length: (to - from) / 5 + 1 }, (_, i) => from + i * 5);

export function SettingsView({ settings: s, snapshot, onError, onClose }: Props) {
  const [autostart, setAutostart] = useState(false);
  const [folder, setFolder] = useState("");
  const [report, setReport] = useState("");
  const [saved, setSaved] = useState("");

  useEffect(() => {
    api.autostart().then(setAutostart, onError);
    api.dropInFolder().then(setFolder, onError);
  }, [onError]);

  // Every change saves at once, so there is no Save button to forget.
  const save = (change: Partial<Settings>) => api.saveSettings({ ...s, ...change }).catch(onError);
  const quiet = (change: Partial<Settings["quiet_hours"]>) => save({ quiet_hours: { ...s.quiet_hours, ...change } });

  return (
    <main className="settings">
      <header><h1>Settings</h1><button type="button" onClick={onClose}>Done</button></header>

      <section>
        <h2>Alerts</h2>
        <label className="check"><input type="checkbox" checked={s.notifications} onChange={(e) => save({ notifications: e.target.checked })} />Send alerts</label>
        <div className="grid-fields">
          <label>Low
            <select value={s.low_at} onChange={(e) => save({ low_at: Number(e.target.value) })}>
              {[...new Set([...percents(5, 50), s.low_at])].sort((a, b) => a - b).map((v) => <option key={v} value={v}>{v}%</option>)}
            </select>
          </label>
          <label>Almost empty
            <select value={s.critical_at} onChange={(e) => save({ critical_at: Number(e.target.value) })}>
              {[...new Set([3, 5, 10, 15, s.critical_at])].filter((v) => v < s.low_at).sort((a, b) => a - b).map((v) => <option key={v} value={v}>{v}%</option>)}
            </select>
          </label>
          <label>Charged enough
            <select value={s.charged_at ?? ""} onChange={(e) => save({ charged_at: e.target.value ? Number(e.target.value) : null })}>
              <option value="">No alert</option>
              {[80, 85, 90, 95, 100].map((v) => <option key={v} value={v}>{v}%</option>)}
            </select>
          </label>
        </div>
        <label className="check"><input type="checkbox" checked={s.quiet_hours.enabled} onChange={(e) => quiet({ enabled: e.target.checked })} />Quiet hours</label>
        {s.quiet_hours.enabled && (
          <div className="grid-fields">
            <label>From<input type="time" value={toTime(s.quiet_hours.from)} onChange={(e) => { const v = fromTime(e.target.value); if (v !== null) void quiet({ from: v }); }} /></label>
            <label>To<input type="time" value={toTime(s.quiet_hours.to)} onChange={(e) => { const v = fromTime(e.target.value); if (v !== null) void quiet({ to: v }); }} /></label>
          </div>
        )}
      </section>

      <section>
        <h2>App</h2>
        <div className="grid-fields">
          <label>Theme
            <select value={s.theme} onChange={(e) => save({ theme: e.target.value as Settings["theme"] })}>
              <option value="system">Same as system</option><option value="light">Light</option><option value="dark">Dark</option>
            </select>
          </label>
          <label>Check devices every
            <select value={s.poll_seconds} onChange={(e) => save({ poll_seconds: Number(e.target.value) })}>
              {[[30, "30 seconds"], [60, "1 minute"], [300, "5 minutes"], [900, "15 minutes"]].map(([v, t]) => <option key={v} value={v}>{t}</option>)}
            </select>
          </label>
        </div>
        <label className="check"><input type="checkbox" checked={autostart} onChange={(e) => { const on = e.target.checked; api.setAutostart(on).then(() => setAutostart(on), onError); }} />Start when I sign in</label>
        <label className="check"><input type="checkbox" checked={s.start_hidden} onChange={(e) => save({ start_hidden: e.target.checked })} />Start in the tray, without a window</label>
        <p className="muted">Closing the window keeps the app running in the tray. Use Quit in the tray menu to stop it.</p>
      </section>

      <section>
        <h2>Taskbar</h2>
        <div className="grid-fields">
          <label>Show levels as
            <select value={onWindows || s.taskbar !== "row" ? s.taskbar : "icons"} onChange={(e) => save({ taskbar: e.target.value as Settings["taskbar"] })}>
              {onWindows && <option value="row">Row with percentages</option>}
              <option value="icons">One small icon per device, up to four</option>
              <option value="lowest">One small icon with the lowest level</option>
            </select>
          </label>
          {onWindows && s.taskbar === "row" && (
            <label>Move the row left
              <select value={s.taskbar_gap} onChange={(e) => save({ taskbar_gap: Number(e.target.value) })}>
                {[...new Set([0, 25, 50, 100, 150, 200, 300, 400, s.taskbar_gap])].sort((a, b) => a - b).map((v) => <option key={v} value={v}>{v === 0 ? "Next to the arrow" : `${v} pixels`}</option>)}
              </select>
            </label>
          )}
        </div>
        {onWindows && s.taskbar === "row" && <p className="muted">Click the row to open Battery Deck. If it covers something, move it left. It needs the taskbar at the bottom or top of the main screen.</p>}
        {onWindows && s.taskbar !== "row" && (
          <>
            <p className="muted">Windows 11 hides new icons behind the arrow. To keep them visible, open taskbar settings, choose Other system tray icons, and turn on each Battery Deck entry.</p>
            <button type="button" onClick={() => api.openTaskbarSettings().catch(onError)}>Open taskbar settings</button>
          </>
        )}
      </section>

      <section>
        <h2>Your data</h2>
        <p className="muted">Everything stays on this computer. History is kept for 30 days.</p>
        <button type="button" onClick={() => api.exportCsv().then((p) => setSaved(`Saved to ${p}`), onError)}>Export history as CSV</button>
        {saved && <p role="status">{saved}</p>}
      </section>

      <section>
        <h2>Add a device yourself</h2>
        <p className="muted">If a device is not supported, a script can write its level as a .json file to this folder:</p>
        <code className="path">{folder}</code>
        <code className="path">{'{ "name": "Studio headset", "kind": "headset", "level": 64, "charging": false }'}</code>
      </section>

      <section>
        <h2>Device missing?</h2>
        <p className="muted">These are the places the app looks. Some devices never report a battery level.</p>
        <ul className="sources">
          {snapshot.sources.map((x) => (
            <li key={x.name}><strong>{x.name}</strong> {x.error ? `could not be read: ${x.error}` : `${x.devices} found`}</li>
          ))}
        </ul>
        <button type="button" onClick={() => api.diagnostics().then(setReport, onError)}>Create report</button>
        {report && <textarea readOnly rows={12} value={report} aria-label="Report" onFocus={(e) => e.target.select()} />}
      </section>
    </main>
  );
}
