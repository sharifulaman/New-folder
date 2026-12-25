import { Bolt, KindIcon } from "./Icon";
import { detail, levelText, urgency } from "./format";
import type { Device } from "./types";

interface Props {
  device: Device;
  criticalAt: number;
  now: number;
  selected?: boolean;
  onSelect: () => void;
}

/** A device drawn as the battery it is: the row fills up to its level. */
export function DeviceCell({ device: d, criticalAt, now, selected, onSelect }: Props) {
  const state = urgency(d, criticalAt);
  return (
    <button type="button" className={`cell ${state}`} aria-pressed={selected} onClick={onSelect}>
      <span className="cell-body">
        <span className="cell-fill" style={{ width: `${d.level ?? 0}%` }} />
        <KindIcon kind={d.kind} />
        <span className="cell-text">
          <span className="cell-name">{d.name}</span>
          <span className="cell-detail">{detail(d, state, now)}</span>
        </span>
        {d.charging === "charging" && d.connected && <Bolt />}
        <span className="cell-level">{levelText(d)}</span>
      </span>
    </button>
  );
}
