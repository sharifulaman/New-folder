export const KINDS = ["mouse", "keyboard", "headset", "earbuds", "controller", "pen", "phone", "computer", "other"] as const;
export type Kind = (typeof KINDS)[number];
export type Charging = "discharging" | "charging" | "full" | "unknown";

export interface Device {
  id: string;
  name: string;
  reported_name: string;
  kind: Kind;
  level: number | null;
  approximate: boolean;
  charging: Charging;
  connected: boolean;
  parts: { label: string; level: number }[];
  sources: string[];
  last_seen: number;
  minutes_left: number | null;
  low_at: number;
  hidden: boolean;
  muted: boolean;
}

export interface Snapshot {
  taken_at: number;
  devices: Device[];
  sources: { name: string; devices: number; error: string | null }[];
}

export interface Point {
  t: number;
  level: number;
  charging: Charging;
}

export interface DevicePrefs {
  name: string | null;
  kind: Kind | null;
  low_at: number | null;
  hidden: boolean;
  muted: boolean;
}

export interface Settings {
  poll_seconds: number;
  notifications: boolean;
  low_at: number;
  critical_at: number;
  charged_at: number | null;
  quiet_hours: { enabled: boolean; from: number; to: number };
  theme: "system" | "light" | "dark";
  start_hidden: boolean;
  taskbar: "row" | "icons" | "lowest";
  taskbar_gap: number;
  devices: Record<string, DevicePrefs>;
}
