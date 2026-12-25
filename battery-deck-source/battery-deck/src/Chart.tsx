import { useId, useLayoutEffect, useRef, useState } from "react";
import type { Point } from "./types";

const HEIGHT = 190;
const PAD = { top: 12, right: 8, bottom: 24, left: 36 };
/** A longer silence means the device was off, so the line is broken there. */
const GAP = 1500;

interface Props {
  points: Point[];
  hours: number;
  lowAt: number;
  now: number;
}

/** Splits points into runs without long gaps. */
export function runs(points: Point[]): Point[][] {
  const out: Point[][] = [];
  for (const p of points) {
    const run = out.at(-1);
    const last = run?.at(-1);
    if (run && last && p.t - last.t <= GAP) run.push(p);
    else out.push([p]);
  }
  return out;
}

const stamp = (t: number) =>
  new Date(t * 1000).toLocaleString(undefined, { weekday: "short", day: "numeric", month: "short", hour: "2-digit", minute: "2-digit" });

export function Chart({ points, hours, lowAt, now }: Props) {
  const box = useRef<HTMLDivElement>(null);
  const [width, setWidth] = useState(340);
  const [index, setIndex] = useState<number | null>(null);
  const help = useId();

  useLayoutEffect(() => {
    const el = box.current;
    if (!el || typeof ResizeObserver === "undefined") return;
    const observer = new ResizeObserver(() => setWidth(Math.max(220, el.clientWidth)));
    observer.observe(el);
    return () => observer.disconnect();
  }, []);

  const start = now - hours * 3600;
  const x = (t: number) => PAD.left + ((t - start) / (now - start)) * (width - PAD.left - PAD.right);
  const y = (level: number) => PAD.top + (1 - level / 100) * (HEIGHT - PAD.top - PAD.bottom);
  const base = y(0);
  const active = index === null ? undefined : points[Math.min(index, points.length - 1)];
  const last = points.at(-1);

  const ticks = [0, 1, 2, 3].map((i) => start + ((now - start) * (i + 0.5)) / 4);
  const tickText = (t: number) =>
    new Date(t * 1000).toLocaleString(undefined, hours <= 24 ? { hour: "2-digit", minute: "2-digit" } : { day: "numeric", month: "short" });

  const pick = (clientX: number) => {
    const left = box.current?.getBoundingClientRect().left ?? 0;
    const at = clientX - left;
    let best = 0;
    points.forEach((p, i) => {
      if (Math.abs(x(p.t) - at) < Math.abs(x(points[best]!.t) - at)) best = i;
    });
    setIndex(best);
  };

  return (
    <div className="chart" ref={box}>
      <svg
        width={width}
        height={HEIGHT}
        role="img"
        tabIndex={0}
        aria-label={`Battery level over time. ${last ? `Latest: ${last.level}%.` : ""}`}
        aria-describedby={help}
        onPointerMove={(e) => pick(e.clientX)}
        onPointerLeave={() => setIndex(null)}
        onBlur={() => setIndex(null)}
        onKeyDown={(e) => {
          const step = { ArrowLeft: -1, ArrowRight: 1 }[e.key];
          if (!step) return;
          e.preventDefault();
          setIndex((i) => Math.max(0, Math.min(points.length - 1, (i ?? points.length - 1) + step)));
        }}
      >
        {[0, 50, 100].map((v) => (
          <g key={v}>
            <line className="grid" x1={PAD.left} x2={width - PAD.right} y1={y(v)} y2={y(v)} />
            <text className="tick" x={PAD.left - 6} y={y(v) + 4} textAnchor="end">{v}%</text>
          </g>
        ))}
        {ticks.map((t) => (
          <text key={t} className="tick" x={x(t)} y={HEIGHT - 6} textAnchor="middle">{tickText(t)}</text>
        ))}
        <line className="limit" x1={PAD.left} x2={width - PAD.right} y1={y(lowAt)} y2={y(lowAt)} />
        {runs(points).map((run) => {
          const line = run.map((p) => `${x(p.t).toFixed(1)},${y(p.level).toFixed(1)}`).join("L");
          return (
            <g key={run[0]!.t}>
              {run.length > 1 && <path className="area" d={`M${x(run[0]!.t)},${base}L${line}L${x(run.at(-1)!.t)},${base}Z`} />}
              {run.length > 1
                ? <path className="line" d={`M${line}`} />
                : <circle className="dot" cx={x(run[0]!.t)} cy={y(run[0]!.level)} r={2} />}
            </g>
          );
        })}
        {last && !active && <circle className="dot ring" cx={x(last.t)} cy={y(last.level)} r={5} />}
        {active && (
          <g>
            <line className="cross" x1={x(active.t)} x2={x(active.t)} y1={PAD.top} y2={base} />
            <circle className="dot ring" cx={x(active.t)} cy={y(active.level)} r={5} />
          </g>
        )}
      </svg>
      {active && (
        <div className="tip" role="status" style={{ left: Math.max(70, Math.min(width - 70, x(active.t))) }}>
          <strong>{active.level}%</strong>{active.charging === "charging" ? " charging" : ""}
          <span>{stamp(active.t)}</span>
        </div>
      )}
      <p className="key"><svg width="26" height="8" aria-hidden="true"><line className="limit" x1="0" x2="26" y1="4" y2="4" /></svg>Low alert at {lowAt}%</p>
      <p id={help} className="visually-hidden">Use the left and right arrow keys to read single values.</p>
    </div>
  );
}

/** Same data as text: one row per level change, newest first. */
export function HistoryTable({ points }: { points: Point[] }) {
  const changes = points.filter((p, i) => i === 0 || p.level !== points[i - 1]!.level || p.charging !== points[i - 1]!.charging);
  return (
    <div className="table-box" tabIndex={0} role="region" aria-label="Battery history table">
      <table>
        <thead><tr><th>Time</th><th>Level</th><th>State</th></tr></thead>
        <tbody>
          {changes.reverse().slice(0, 500).map((p) => (
            <tr key={p.t}><td>{stamp(p.t)}</td><td>{p.level}%</td><td>{p.charging === "charging" ? "Charging" : p.charging === "full" ? "Full" : "In use"}</td></tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
