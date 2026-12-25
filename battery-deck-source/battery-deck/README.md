# Battery Deck

Shows the battery level of your wireless accessories, warns you before one runs out, and estimates how long each has left. Rust (Tauri 2) and React, for Windows, macOS and Linux.

Status: version 0.1, not yet tested on real accessories. Read [PLAN.md](PLAN.md) for the product and technical plan and the coverage table, and [docs/VERIFICATION.md](docs/VERIFICATION.md) for what has and has not been checked.

## Run it

You need the current stable [Rust](https://rustup.rs), Node.js 22 or newer, and the [Tauri system requirements](https://v2.tauri.app/start/prerequisites/) for your system.

```sh
npm install
npm run tauri dev      # run while developing
npm run tauri build    # make an installer for the system you are on
```

`npm run dev` alone opens the screens in a browser with sample data.

## Test it

```sh
cargo test -p battery-core
npm test
```

`cargo run -p battery-core --bin battery-probe` prints what your computer reports, without opening the app. It saves nothing and shows no device addresses.

## Layout

| Folder | What is in it |
|---|---|
| `crates/battery-core` | Finding devices, history, estimates, alerts. No screen code. |
| `crates/battery-core/src/sources` | One file per way to read a battery level. Add new device support here. |
| `src-tauri` | Windows, tray icon, notifications. |
| `src` | React screens. |

## License

No license has been chosen, so none is granted yet. See "Decisions still open" in PLAN.md.
