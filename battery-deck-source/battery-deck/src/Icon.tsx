import type { Kind } from "./types";

const PATHS: Record<Kind, string> = {
  mouse: "M12 3a6 6 0 0 0-6 6v6a6 6 0 0 0 12 0V9a6 6 0 0 0-6-6ZM12 3v7M6 10h12",
  keyboard: "M3 7h18v10H3zM6.5 10.5h.01M10 10.5h.01M14 10.5h.01M17.5 10.5h.01M8 14h8",
  headset: "M4 15v-3a8 8 0 0 1 16 0v3M4 14h3v6H5a1 1 0 0 1-1-1zM20 14h-3v6h2a1 1 0 0 0 1-1z",
  earbuds: "M6 5a3 3 0 0 1 3 3v11H7v-7.2A3 3 0 0 1 6 5ZM18 5a3 3 0 0 0-3 3v11h2v-7.2A3 3 0 0 0 18 5Z",
  controller: "M8 8h8a5 5 0 0 1 5 5.5c0 3-2.6 4.6-4.4 2.6L15 14.500H9l-1.600 1.600C5.600 18.100 3 16.500 3 13.500A5 5 0 0 1 8 8ZM8 10v3M6.500 11.500h3M16 11.500h.01",
  pen: "M4 20l1.200-4.500L16 4.700a2 2 0 0 1 2.800 0l.5.5a2 2 0 0 1 0 2.800L8.500 18.800z",
  phone: "M8 3h8a1 1 0 0 1 1 1v16a1 1 0 0 1-1 1H8a1 1 0 0 1-1-1V4a1 1 0 0 1 1-1ZM11 18h2",
  computer: "M5 5h14v10H5zM2.500 19h19",
  other: "M12 19h.01M8.500 15.500a5 5 0 0 1 7 0M5.500 12a9.500 9.500 0 0 1 13 0",
};

export function KindIcon({ kind }: { kind: Kind }) {
  return (
    <svg className="icon" viewBox="0 0 24 24" aria-hidden="true">
      <path d={PATHS[kind]} />
    </svg>
  );
}

export function Bolt() {
  return (
    <svg className="bolt" viewBox="0 0 24 24" aria-hidden="true">
      <path d="M13 2 5 13.500h5.500L10 22l8.500-12H13z" />
    </svg>
  );
}
