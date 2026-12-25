//! Battery Deck engine: finds devices, merges what each route reports, keeps
//! history, estimates time left and decides when to alert. No UI code.

pub mod alerts;
pub mod engine;
pub mod estimate;
pub mod history;
pub mod merge;
pub mod model;
pub mod settings;
pub mod sources;
pub mod storage;

pub use engine::{Engine, ScanOutcome};
pub use model::*;
pub use settings::{DevicePrefs, QuietHours, Settings, TaskbarStyle};
