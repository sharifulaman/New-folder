import { describe, expect, it } from "vitest";
import { runs } from "./Chart";
import { ago, detail, duration, fromTime, headline, toTime, urgency } from "./format";
import type { Device } from "./types";

const dev = (d: Partial<Device>): Device => ({
  id: "1", name: "Mouse", reported_name: "Mouse", kind: "mouse", level: 50, approximate: false, charging: "discharging",
  connected: true, parts: [], sources: [], last_seen: 0, minutes_left: null, low_at: 20, hidden: false, muted: false, ...d,
});

describe("wording", () => {
  it("rounds durations", () => {
    expect([2, 58, 60, 310, 4320].map(duration)).toEqual(["5 minutes", "60 minutes", "1 hour", "5 hours", "3 days"]);
    expect(ago(30)).toBe("just now");
    expect(ago(3600)).toBe("1 hour ago");
  });
  it("matches the alert limits of the engine", () => {
    expect(urgency(dev({ level: 20 }), 10)).toBe("low");
    expect(urgency(dev({ level: 10 }), 10)).toBe("critical");
    expect(urgency(dev({ level: 5, low_at: 5 }), 10)).toBe("low");
    expect(urgency(dev({ level: 5, charging: "charging" }), 10)).toBe("charging");
    expect(urgency(dev({ connected: false }), 10)).toBe("offline");
  });
  it("describes a device", () => {
    expect(detail(dev({ level: 9, minutes_left: 310 }), "critical", 0)).toBe("Almost empty, about 5 hours of use left");
    expect(detail(dev({ minutes_left: 310 }), "ok", 0)).toBe("About 5 hours of use left");
  });
  it("leads with the urgent device and ignores hidden ones", () => {
    expect(headline([dev({ level: 9 })], 10).title).toBe("Charge Mouse now");
    expect(headline([dev({ level: 9, hidden: true })], 10).title).toBe("No devices connected");
    expect(headline([dev({ minutes_left: 4320 })], 10).note).toBe("Mouse is next, in about 3 days of use.");
  });
  it("reads times", () => {
    expect(fromTime(toTime(1320))).toBe(1320);
    expect(fromTime("")).toBeNull();
  });
  it("breaks the line where the device was off", () => {
    const p = (t: number) => ({ t, level: 50, charging: "discharging" as const });
    expect(runs([p(0), p(600), p(9000), p(9600)]).map((r) => r.length)).toEqual([2, 2]);
  });
});
