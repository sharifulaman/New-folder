import type { Api } from "./api";
import type { Charging, Device, Point, Settings, Snapshot } from "./types";

/** Sample data for working on the screens in a browser. Never used in the app. */
export function demo(): Api {
  const now = Math.floor(Date.now() / 1000);
  const device = (d: Partial<Device> & Pick<Device, "id" | "name" | "kind" | "level">): Device => ({
    reported_name: d.name, approximate: false, charging: "discharging", connected: true, parts: [],
    sources: ["Sample data"], last_seen: now, minutes_left: null, low_at: 20, hidden: false, muted: false, ...d,
  });
  const base: Device[] = [
    device({ id: "1", name: "MX Master 3S", kind: "mouse", level: 9, minutes_left: 310 }),
    device({ id: "2", name: "AirPods Pro", kind: "earbuds", level: 18, minutes_left: 55,
      parts: [{ label: "Left", level: 18 }, { label: "Right", level: 24 }, { label: "Case", level: 71 }] }),
    device({ id: "3", name: "Xbox controller", kind: "controller", level: 55, approximate: true }),
    device({ id: "4", name: "MX Keys S", kind: "keyboard", level: 82, minutes_left: 12600 }),
    device({ id: "5", name: "WH-1000XM5", kind: "headset", level: 64, charging: "charging", minutes_left: 70 }),
    device({ id: "6", name: "Old travel mouse", kind: "mouse", level: 37, connected: false, last_seen: now - 260000 }),
  ];
  let settings: Settings = {
    poll_seconds: 60, notifications: true, low_at: 20, critical_at: 10, charged_at: null,
    quiet_hours: { enabled: false, from: 1320, to: 480 }, theme: "system", start_hidden: false, taskbar: "row", taskbar_gap: 0, devices: {},
  };
  let gone: string[] = [];
  const snapshots = new Set<(s: Snapshot) => void>();
  const changes = new Set<(s: Settings) => void>();

  const snapshot = (): Snapshot => ({
    taken_at: Math.floor(Date.now() / 1000),
    devices: base.filter((d) => !gone.includes(d.id)).map((d) => {
      const p = settings.devices[d.id];
      return { ...d, name: p?.name ?? d.name, kind: p?.kind ?? d.kind, low_at: p?.low_at ?? settings.low_at,
        hidden: p?.hidden ?? false, muted: p?.muted ?? false };
    }),
    sources: [{ name: "Sample data", devices: base.length, error: null }],
  });
  const announce = () => {
    snapshots.forEach((run) => run(snapshot()));
    changes.forEach((run) => run(settings));
  };
  const history = (d: Device, hours: number): Point[] => {
    const out: Point[] = [];
    const cycle = 5 * 24 * 60; // minutes from full to empty
    for (let m = 0; m <= hours * 60; m += 20) {
      const local = Math.floor((m / 60 + 12) % 24);
      if (d.id !== "4" && local >= 2 && local < 9) continue; // switched off part of the day
      const raw = (d.level ?? 0) + (d.charging === "charging" ? -m / 2 : (m * 100) / cycle);
      const level = d.charging === "charging" && raw < 12 ? 12 + ((m * 100) / cycle) % 60 : raw % 100;
      const state: Charging = d.charging === "charging" && raw >= 12 ? "charging" : "discharging";
      out.push({ t: now - m * 60, level: Math.round(level), charging: state });
    }
    return out.reverse();
  };
  const subscribe = <T,>(set: Set<(v: T) => void>, run: (v: T) => void) => {
    set.add(run);
    return () => void set.delete(run);
  };

  return {
    snapshot: async () => snapshot(),
    refresh: async () => void setTimeout(announce, 300),
    history: async (id, hours) => history(base.find((d) => d.id === id)!, hours),
    settings: async () => settings,
    saveSettings: async (s) => { settings = { ...s, devices: settings.devices }; announce(); },
    setDevicePrefs: async (id, prefs) => {
      settings = { ...settings, devices: { ...settings.devices, [id]: prefs } };
      announce();
    },
    forget: async (id) => { gone = [...gone, id]; announce(); },
    exportCsv: async () => { throw "Export works in the desktop app only"; },
    diagnostics: async () => "Sample data. Open the desktop app for a real report.",
    dropInFolder: async () => "Shown in the desktop app",
    autostart: async () => false,
    setAutostart: async () => {},
    showMini: async () => void (location.hash = "mini"),
    hideMini: async () => void (location.hash = ""),
    openMain: async () => void (location.hash = ""),
    openTaskbarSettings: async () => {},
    onSnapshot: (run) => subscribe(snapshots, run),
    onSettings: (run) => subscribe(changes, run),
  };
}
