//! Writes the row as raw RGBA to look at it: preview FILE SCALE [light]
use taskbar_row::{draw, load_font, Icon::*, Item, Style};

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let scale: f32 = args[2].parse().unwrap();
    let items: Vec<Item> = [
        (Keyboard, "75%"), (Headset, "86%"), (Mouse, "95%"), (Controller, "~55%"),
        (Earbuds, "18%"), (Pen, "40%"), (Phone, "61%"), (Other, "33%"),
    ]
    .map(|(icon, text)| Item { icon, text: text.into(), low: text == "18%" })
    .to_vec();
    let style = Style { height: (48.0 * scale) as u32, scale, light_taskbar: args.len() > 3 };
    let map = draw(&items, style, &load_font().unwrap()).unwrap();
    println!("{}x{}", map.width(), map.height());
    let plain: Vec<u8> = map.pixels().iter().flat_map(|p| { let c = p.demultiply(); [c.red(), c.green(), c.blue(), c.alpha()] }).collect();
    std::fs::write(&args[1], plain).unwrap();
}
