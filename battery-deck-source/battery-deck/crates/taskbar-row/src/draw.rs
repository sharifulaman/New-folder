use crate::{Icon, Item};
use ab_glyph::{Font, FontVec, PxScale, ScaleFont};
use tiny_skia::{Color, FillRule, LineCap, LineJoin, Paint, PathBuilder, Pixmap, Stroke, Transform};

/// Sizes at 100% display scaling, chosen to sit well beside the Windows clock.
const TEXT: f32 = 13.0;
const ICON: f32 = 16.0;
const ICON_GAP: f32 = 6.0;
const ITEM_GAP: f32 = 18.0;
const EDGE: f32 = 8.0;
const LINE: f32 = 1.2;

#[derive(Debug, Clone, Copy, PartialEq)]
pub struct Style {
    /// Full height in real pixels.
    pub height: u32,
    /// 1.0 at 100% display scaling.
    pub scale: f32,
    /// True when the taskbar is light, so the drawing must be dark.
    pub light_taskbar: bool,
}

/// The Windows interface font, or the nearest one present.
pub fn load_font() -> Option<FontVec> {
    let windows = std::env::var("WINDIR").unwrap_or_else(|_| r"C:\Windows".into());
    ["segoeui.ttf", "tahoma.ttf", "arial.ttf"]
        .iter()
        .map(|name| format!(r"{windows}\Fonts\{name}"))
        .chain(["/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf".to_owned()])
        .find_map(|path| FontVec::try_from_vec(std::fs::read(path).ok()?).ok())
}

/// Draws all items in one line on a transparent background. `None` when empty.
pub fn draw(items: &[Item], style: Style, font: &FontVec) -> Option<Pixmap> {
    let s = style.scale;
    // ab_glyph scales by line height, while interface text sizes mean the em.
    let em = font.units_per_em()?;
    let size = PxScale::from(TEXT * s * font.height_unscaled() / em);
    let scaled = font.as_scaled(size);
    let width_of = |text: &str| -> f32 { text.chars().map(|c| scaled.h_advance(scaled.glyph_id(c))).sum() };

    let content: f32 = items.iter().map(|i| (ICON + ICON_GAP) * s + width_of(&i.text)).sum();
    let gaps = ITEM_GAP * s * items.len().checked_sub(1)? as f32;
    let width = (content + gaps + 2.0 * EDGE * s).ceil() as u32;
    let mut map = Pixmap::new(width, style.height)?;

    let middle = style.height as f32 / 2.0;
    // Centre on the digits, not on the line box, so text and icons line up.
    let digit = font.outline(font.glyph_id('0')).map_or(0.7 * em, |o| o.bounds.min.y.max(o.bounds.max.y));
    let baseline = (middle + digit / em * TEXT * s / 2.0).round();

    let mut x = EDGE * s;
    for item in items {
        let color = ink(item.low, style.light_taskbar);
        let top = (middle - ICON * s / 2.0).round();
        icon(&mut map, item.icon, Transform::from_scale(s, s).post_translate(x.round(), top), color);
        x += (ICON + ICON_GAP) * s;
        for c in item.text.chars() {
            let id = scaled.glyph_id(c);
            let glyph = id.with_scale_and_position(size, ab_glyph::point(x, baseline));
            if let Some(outline) = font.outline_glyph(glyph) {
                let b = outline.px_bounds();
                outline.draw(|gx, gy, cover| {
                    blend(&mut map, b.min.x as i32 + gx as i32, b.min.y as i32 + gy as i32, color, cover);
                });
            }
            x += scaled.h_advance(id);
        }
        x += ITEM_GAP * s;
    }
    Some(map)
}

fn ink(low: bool, light: bool) -> [u8; 3] {
    match (low, light) {
        (false, false) => [255, 255, 255],
        (false, true) => [26, 26, 26],
        (true, false) => [255, 153, 128],
        (true, true) => [176, 40, 24],
    }
}

fn blend(map: &mut Pixmap, x: i32, y: i32, rgb: [u8; 3], cover: f32) {
    if x < 0 || y < 0 || x >= map.width() as i32 || y >= map.height() as i32 {
        return;
    }
    let at = (y as usize * map.width() as usize + x as usize) * 4;
    let a = cover.clamp(0.0, 1.0);
    let px = &mut map.data_mut()[at..at + 4];
    for (i, new) in [rgb[0], rgb[1], rgb[2], 255].into_iter().enumerate() {
        // Premultiplied "over"; colour never exceeds alpha because both round the same way.
        px[i] = (f32::from(new) * a + f32::from(px[i]) * (1.0 - a)).round() as u8;
    }
}

/// Outline drawings on a 16 by 16 grid.
fn icon(map: &mut Pixmap, icon: Icon, at: Transform, [r, g, b]: [u8; 3]) {
    let mut paint = Paint { anti_alias: true, ..Paint::default() };
    paint.set_color(Color::from_rgba8(r, g, b, 255));
    let stroke = Stroke { width: LINE, line_cap: LineCap::Round, line_join: LineJoin::Round, ..Stroke::default() };
    let mut line = PathBuilder::new();
    let mut dots = PathBuilder::new();
    match icon {
        Icon::Mouse => {
            round_rect(&mut line, 3.5, 1.0, 9.0, 14.0, 4.5);
            segment(&mut line, 8.0, 4.0, 8.0, 6.5);
        }
        Icon::Keyboard => {
            round_rect(&mut line, 0.8, 3.0, 14.4, 10.0, 1.2);
            for (y, xs) in [(5.7, &[3.5, 5.75, 8.0, 10.25, 12.5][..]), (8.0, &[3.5, 5.75, 8.0, 10.25, 12.5][..])] {
                for x in xs {
                    dots.push_circle(*x, y, 0.65);
                }
            }
            segment(&mut line, 5.0, 10.6, 11.0, 10.6);
        }
        Icon::Headset => {
            line.move_to(2.0, 11.0);
            line.line_to(2.0, 7.5);
            line.cubic_to(2.0, 4.2, 4.7, 1.5, 8.0, 1.5);
            line.cubic_to(11.3, 1.5, 14.0, 4.2, 14.0, 7.5);
            line.line_to(14.0, 11.0);
            round_rect(&mut line, 2.0, 9.0, 2.8, 5.5, 1.0);
            round_rect(&mut line, 11.2, 9.0, 2.8, 5.5, 1.0);
        }
        Icon::Earbuds => {
            for (cx, stem) in [(4.4, 5.8), (11.6, 10.2)] {
                line.push_circle(cx, 5.0, 2.8);
                segment(&mut line, stem, 7.6, stem, 14.0);
            }
        }
        Icon::Controller => {
            line.move_to(5.0, 4.0);
            line.line_to(11.0, 4.0);
            line.cubic_to(14.0, 4.0, 15.2, 7.5, 15.2, 10.3);
            line.cubic_to(15.2, 12.9, 13.0, 13.2, 12.0, 11.8);
            line.line_to(10.9, 10.3);
            line.line_to(5.1, 10.3);
            line.line_to(4.0, 11.8);
            line.cubic_to(3.0, 13.2, 0.8, 12.9, 0.8, 10.3);
            line.cubic_to(0.8, 7.5, 2.0, 4.0, 5.0, 4.0);
            line.close();
            segment(&mut line, 4.0, 7.2, 6.4, 7.2);
            segment(&mut line, 5.2, 6.0, 5.2, 8.4);
            dots.push_circle(10.2, 7.9, 0.75);
            dots.push_circle(11.7, 6.5, 0.75);
        }
        Icon::Pen => {
            line.move_to(1.8, 14.2);
            line.line_to(2.8, 10.6);
            line.line_to(11.4, 2.0);
            line.line_to(14.0, 4.6);
            line.line_to(5.4, 13.2);
            line.close();
        }
        Icon::Phone => {
            round_rect(&mut line, 4.0, 1.0, 8.0, 14.0, 1.6);
            segment(&mut line, 7.2, 12.6, 8.8, 12.6);
        }
        Icon::Other => {
            round_rect(&mut line, 1.0, 4.5, 12.0, 7.0, 1.5);
            segment(&mut line, 15.0, 7.0, 15.0, 9.0);
        }
    }
    if let Some(path) = line.finish() {
        map.stroke_path(&path, &paint, &stroke, at, None);
    }
    if let Some(path) = dots.finish() {
        map.fill_path(&path, &paint, FillRule::Winding, at, None);
    }
}

fn segment(p: &mut PathBuilder, x0: f32, y0: f32, x1: f32, y1: f32) {
    p.move_to(x0, y0);
    p.line_to(x1, y1);
}

fn round_rect(p: &mut PathBuilder, x: f32, y: f32, w: f32, h: f32, r: f32) {
    let k = r * 0.448; // distance from the corner to the control point of a quarter circle
    let (x1, y1) = (x + w, y + h);
    p.move_to(x + r, y);
    p.line_to(x1 - r, y);
    p.cubic_to(x1 - k, y, x1, y + k, x1, y + r);
    p.line_to(x1, y1 - r);
    p.cubic_to(x1, y1 - k, x1 - k, y1, x1 - r, y1);
    p.line_to(x + r, y1);
    p.cubic_to(x + k, y1, x, y1 - k, x, y1 - r);
    p.line_to(x, y + r);
    p.cubic_to(x, y + k, x + k, y, x + r, y);
    p.close();
}

#[cfg(test)]
mod tests {
    use super::*;

    fn items(n: usize) -> Vec<Item> {
        (0..n).map(|_| Item { icon: Icon::Mouse, text: "95%".into(), low: false }).collect()
    }

    #[test]
    fn grows_with_items_and_scaling() {
        let font = load_font().expect("a test font");
        let width = |n, scale| {
            draw(&items(n), Style { height: 48, scale, light_taskbar: false }, &font).map(|m| m.width())
        };
        assert_eq!(width(0, 1.0), None);
        let (one, three) = (width(1, 1.0).unwrap(), width(3, 1.0).unwrap());
        assert!(three > 2 * one && three < 250, "{one} {three}");
        assert!(width(1, 2.0).unwrap() > 2 * one - 4);
    }

    #[test]
    fn colours_stay_premultiplied() {
        let font = load_font().expect("a test font");
        for low in [true, false] {
            let mut list = items(2);
            list[0].low = low;
            let map = draw(&list, Style { height: 40, scale: 1.25, light_taskbar: false }, &font).unwrap();
            assert!(map.data().chunks_exact(4).all(|p| p[..3].iter().all(|c| *c <= p[3])));
            assert_eq!(map.pixel(0, 0).unwrap().alpha(), 0, "no background");
        }
    }
}
