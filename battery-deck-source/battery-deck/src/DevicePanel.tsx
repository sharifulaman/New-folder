import { useEffect, useState } from "react";
import { api } from "./api";
import { Chart, HistoryTable } from "./Chart";
import { detail, levelText, urgency } from "./format";
import { KINDS, type Device, type DevicePrefs, type Kind, type Point } from "./types";

const RANGES = [[24, "24 hours"], [168, "7 days"], [720, "30 days"]] as const;
const EMPTY: DevicePrefs = { name: null, kind: null, low_at: null, hidden: false, muted: false };

interface Props {
  device: Device;
  prefs: DevicePrefs | undefined;
  criticalAt: number;
  now: number;
  onError: (e: unknown) => void;
  onBack: () => void;
}

export function DevicePanel({ device: d, prefs = EMPTY, criticalAt, now, onError, onBack }: Props) {
  const [hours, setHours] = useState<number>(168);
  const [points, setPoints] = useState<Point[] | null>(null);
  const [table, setTable] = useState(false);
  const [name, setName] = useState(d.name);
  const [confirming, setConfirming] = useState(false);

  useEffect(() => {
    let live = true;
    api.history(d.id, hours).then((p) => live && setPoints(p), onError);
    return () => void (live = false);
  }, [d.id, hours, now, onError]);
  useEffect(() => setName(d.name), [d.name]);

  const save = (change: Partial<DevicePrefs>) => api.setDevicePrefs(d.id, { ...prefs, ...change }).catch(onError);
  const saveName = () => {
    const next = name.trim();
    if (!next) setName(d.name);
    else if (next !== d.name) void save({ name: next === d.reported_name ? null : next });
  };

  return (
    <section className="panel" aria-label={d.name}>
      <button type="button" className="quiet back" onClick={onBack}>Back to all devices</button>
      <header className="panel-head">
        <h2>{d.name}</h2>
        <p className="big-level">{levelText(d)}</p>
        <p className="muted">{detail(d, urgency(d, criticalAt), now)}</p>
      </header>

      {d.parts.length > 0 && (
        <dl className="parts">
          {d.parts.map((p) => <div key={p.label}><dt>{p.label}</dt><dd>{p.level}%</dd></div>)}
        </dl>
      )}

      <div className="bar">
        <div className="segments" role="group" aria-label="Time range">
          {RANGES.map(([value, label]) => (
            <button key={value} type="button" aria-pressed={hours === value} onClick={() => setHours(value)}>{label}</button>
          ))}
        </div>
        <button type="button" className="quiet" onClick={() => setTable(!table)}>{table ? "Show chart" : "Show table"}</button>
      </div>
      {points && (points.length === 0
        ? <p className="empty">No history in this period yet.</p>
        : table ? <HistoryTable points={points} /> : <Chart points={points} hours={hours} lowAt={d.low_at} now={now} />)}

      <form className="fields" onSubmit={(e) => { e.preventDefault(); saveName(); }}>
        <label>Name
          <input value={name} maxLength={60} onChange={(e) => setName(e.target.value)} onBlur={saveName} />
        </label>
        <label>Type
          <select value={d.kind} onChange={(e) => save({ kind: e.target.value as Kind })}>
            {KINDS.map((k) => <option key={k} value={k}>{k[0]!.toUpperCase() + k.slice(1)}</option>)}
          </select>
        </label>
        <label>Low alert at
          <select value={prefs.low_at ?? ""} onChange={(e) => save({ low_at: e.target.value ? Number(e.target.value) : null })}>
            <option value="">Same as other devices</option>
            {[5, 10, 15, 20, 25, 30, 40, 50].map((v) => <option key={v} value={v}>{v}%</option>)}
          </select>
        </label>
        <label className="check"><input type="checkbox" checked={!d.muted} onChange={(e) => save({ muted: !e.target.checked })} />Send alerts for this device</label>
        <label className="check"><input type="checkbox" checked={d.hidden} onChange={(e) => save({ hidden: e.target.checked })} />Hide from the list and tray</label>
      </form>

      <footer className="panel-foot">
        <p className="muted">Read through {d.sources.join(" and ")}</p>
        {confirming ? (
          <p>Delete this device and its history?{" "}
            <button type="button" className="danger" onClick={() => api.forget(d.id).catch(onError)}>Delete</button>{" "}
            <button type="button" className="quiet" onClick={() => setConfirming(false)}>Keep</button>
          </p>
        ) : <button type="button" className="quiet" onClick={() => setConfirming(true)}>Delete device and history</button>}
      </footer>
    </section>
  );
}
