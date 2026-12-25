import type { Device } from "./types";

export type Urgency = "critical" | "low" | "ok" | "charging" | "offline";

const plural = (n: number, unit: string) => `${n} ${unit}${n === 1 ? "" : "s"}`;

/** Rounded on purpose: the estimate is not precise to the minute. */
export function duration(minutes: number): string {
  if (minutes < 60) return plural(Math.max(5, Math.round(minutes / 5) * 5), "minute");
  if (minutes < 48 * 60) return plural(Math.round(minutes / 60), "hour");
  return plural(Math.round(minutes / 1440), "day");
}

export function ago(seconds: number): string {
  if (seconds < 90) return "just now";
  const minutes = Math.floor(seconds / 60);
  if (minutes < 60) return `${plural(minutes, "minute")} ago`;
  if (minutes < 48 * 60) return `${plural(Math.floor(minutes / 60), "hour")} ago`;
  return `${plural(Math.floor(minutes / 1440), "day")} ago`;
}

export function urgency(d: Device, criticalAt: number): Urgency {
  if (!d.connected || d.level === null) return "offline";
  if (d.charging === "charging" || d.charging === "full") return "charging";
  if (d.level <= Math.min(criticalAt, d.low_at - 1)) return "critical";
  return d.level <= d.low_at ? "low" : "ok";
}

export function levelText(d: Device): string {
  if (d.level === null) return "No level";
  return `${d.approximate ? "~" : ""}${d.level}%`;
}

/** One line under the device name. */
export function detail(d: Device, state: Urgency, now: number): string {
  if (state === "offline") return `Offline, last seen ${ago(now - d.last_seen)}`;
  if (d.charging === "full") return "Fully charged";
  if (d.charging === "charging") {
    return d.minutes_left === null ? "Charging" : `Charging, full in about ${duration(d.minutes_left)}`;
  }
  const word = { critical: "Almost empty", low: "Low", ok: "", charging: "" }[state];
  const left = d.minutes_left === null ? "" : `about ${duration(d.minutes_left)} of use left`;
  const line = [word, left].filter(Boolean).join(", ");
  if (line) return line[0]!.toUpperCase() + line.slice(1);
  return d.approximate ? "This device reports rough steps only" : "Measuring how long it lasts";
}

/** The sentence at the top of the window. */
export function headline(devices: Device[], criticalAt: number): { title: string; note: string } {
  const live = devices.filter((d) => !d.hidden && d.connected && d.level !== null);
  if (live.length === 0) return { title: "No devices connected", note: "Turn on a wireless device and it will show up here." };
  const urgent = live.filter((d) => ["critical", "low"].includes(urgency(d, criticalAt)));
  const first = urgent[0];
  if (first) {
    const others = urgent.length - 1;
    const left = first.minutes_left === null ? "" : `About ${duration(first.minutes_left)} of use left. `;
    return {
      title: `Charge ${first.name} ${urgency(first, criticalAt) === "critical" ? "now" : "soon"}`,
      note: `${left}${others ? `${plural(others, "other device")} also low.` : "Everything else is fine."}`,
    };
  }
  const next = live
    .filter((d) => d.charging !== "charging" && d.minutes_left !== null)
    .sort((a, b) => a.minutes_left! - b.minutes_left!)[0];
  return {
    title: "Nothing needs charging",
    note: next ? `${next.name} is next, in about ${duration(next.minutes_left!)} of use.` : `${plural(live.length, "device")} connected.`,
  };
}

export const toTime = (minute: number) =>
  `${String(Math.floor(minute / 60)).padStart(2, "0")}:${String(minute % 60).padStart(2, "0")}`;

export function fromTime(text: string): number | null {
  const m = /^(\d\d):(\d\d)$/.exec(text);
  return m ? Number(m[1]) * 60 + Number(m[2]) : null;
}
