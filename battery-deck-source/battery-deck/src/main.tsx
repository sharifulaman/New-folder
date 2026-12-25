import "@fontsource/barlow/400.css";
import "@fontsource/barlow/500.css";
import "@fontsource/barlow/600.css";
import "@fontsource/barlow-semi-condensed/600.css";
import { StrictMode, useSyncExternalStore } from "react";
import { createRoot } from "react-dom/client";
import { App, Mini } from "./App";
import "./styles.css";

function Root() {
  const hash = useSyncExternalStore(
    (run) => { addEventListener("hashchange", run); return () => removeEventListener("hashchange", run); },
    () => location.hash,
  );
  return hash === "#mini" ? <Mini /> : <App />;
}

createRoot(document.getElementById("root")!).render(<StrictMode><Root /></StrictMode>);
