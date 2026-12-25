//! A row of battery levels on the Windows taskbar, left of the hidden-icons
//! arrow. Drawing is plain Rust and works anywhere; only `Row` needs Windows.

mod draw;
#[cfg(windows)]
mod win;

pub use draw::{draw, load_font, Style};
#[cfg(windows)]
pub use win::Row;

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Icon {
    Mouse,
    Keyboard,
    Headset,
    Earbuds,
    Controller,
    Pen,
    Phone,
    Other,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Item {
    pub icon: Icon,
    pub text: String,
    /// Drawn in a warning colour.
    pub low: bool,
}
