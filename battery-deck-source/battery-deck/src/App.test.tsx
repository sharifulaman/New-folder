import { cleanup, fireEvent, render, screen } from "@testing-library/react";
import { afterEach, expect, it } from "vitest";
import { App, Mini } from "./App";

afterEach(cleanup);

it("shows devices, renames one and hides one", async () => {
  render(<App />);
  expect(await screen.findByText("Charge MX Master 3S now")).toBeTruthy();
  fireEvent.click(screen.getByRole("button", { name: /MX Keys S/ }));
  const name = await screen.findByLabelText("Name");
  fireEvent.change(name, { target: { value: "Work keyboard" } });
  fireEvent.blur(name);
  expect(await screen.findByRole("button", { name: /Work keyboard/ })).toBeTruthy();
  fireEvent.click(screen.getByLabelText("Hide from the list and tray"));
  expect(await screen.findByText("Show hidden devices (1)")).toBeTruthy();
});

it("saves settings as they change", async () => {
  render(<App />);
  fireEvent.click(await screen.findByText("Settings"));
  fireEvent.change(screen.getByLabelText("Low"), { target: { value: "30" } });
  expect(await screen.findByDisplayValue("30%")).toBeTruthy();
  fireEvent.click(screen.getByText("Export history as CSV"));
  expect((await screen.findByRole("alert")).textContent).toContain("desktop app only");
});

it("mini window lists connected devices only", async () => {
  render(<Mini />);
  expect(await screen.findByText("MX Master 3S")).toBeTruthy();
  expect(screen.queryByText("Old travel mouse")).toBeNull();
});
