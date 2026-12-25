use crate::{draw, load_font, Item, Style};
use ab_glyph::FontVec;
use std::{
    sync::{
        atomic::{AtomicBool, Ordering},
        Arc, Mutex,
    },
    thread,
};
use tiny_skia::Pixmap;
use windows::{
    core::{w, PCWSTR},
    Win32::{
        Foundation::*,
        Graphics::Gdi::*,
        System::{
            LibraryLoader::GetModuleHandleW,
            Registry::{RegGetValueW, HKEY_CURRENT_USER, RRF_RT_REG_DWORD},
        },
        UI::{
            HiDpi::{GetDpiForWindow, SetThreadDpiAwarenessContext, DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2},
            WindowsAndMessaging::*,
        },
    },
};

const CLASS: PCWSTR = w!("BatteryDeckRow");
const TICK_MS: u32 = 400;

#[derive(Default, Clone, PartialEq)]
struct Content {
    items: Vec<Item>,
    /// Extra distance from the arrow, at 100% display scaling.
    gap: u32,
}

/// The row of levels. It has its own thread, which follows the taskbar: it may
/// move, change size or colour, hide, or restart together with Explorer.
pub struct Row {
    content: Arc<Mutex<Content>>,
    works: Arc<AtomicBool>,
}

impl Row {
    pub fn start(on_click: impl Fn() + Send + 'static) -> Self {
        let content = Arc::new(Mutex::new(Content::default()));
        let works = Arc::new(AtomicBool::new(true));
        let (c, w) = (content.clone(), works.clone());
        thread::spawn(move || run(&c, &w, &on_click));
        Self { content, works }
    }

    /// Shows these items; an empty list hides the row.
    pub fn set(&self, items: Vec<Item>, gap: u32) {
        *self.content.lock().unwrap_or_else(|e| e.into_inner()) = Content { items, gap };
    }

    /// False when there is no usable taskbar, for example one on the side of the screen.
    pub fn works(&self) -> bool {
        self.works.load(Ordering::Relaxed)
    }
}

#[derive(PartialEq, Clone)]
struct Shown {
    content: Content,
    style: Style,
    right: i32,
    top: i32,
}

struct Place {
    taskbar: HWND,
    style: Style,
    right: i32,
    top: i32,
}

enum Taskbar {
    Ready(Place),
    /// Slid away, or behind a full-screen app.
    Hidden,
    Unusable,
}

fn run(content: &Mutex<Content>, works: &AtomicBool, on_click: &dyn Fn()) {
    let Some(font) = load_font() else {
        works.store(false, Ordering::Relaxed);
        return;
    };
    // SAFETY: plain window calls on the thread that owns the window. The window
    // procedure is the system default, and every pointer is to a live local.
    unsafe {
        let _ = SetThreadDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
        let Ok(module) = GetModuleHandleW(None) else { return };
        let class = WNDCLASSW {
            lpfnWndProc: Some(procedure),
            hInstance: module.into(),
            hCursor: LoadCursorW(None, IDC_ARROW).unwrap_or_default(),
            lpszClassName: CLASS,
            ..Default::default()
        };
        RegisterClassW(&class);
        SetTimer(None, 0, TICK_MS, None);

        let mut window = HWND::default();
        let mut shown: Option<Shown> = None;
        let mut message = MSG::default();
        while GetMessageW(&mut message, None, 0, 0).as_bool() {
            match message.message {
                WM_LBUTTONUP | WM_RBUTTONUP if message.hwnd == window => on_click(),
                WM_TIMER if message.hwnd.is_invalid() => {
                    let wanted = content.lock().unwrap_or_else(|e| e.into_inner()).clone();
                    let place = find_place();
                    works.store(!matches!(place, Taskbar::Unusable), Ordering::Relaxed);
                    let place = match place {
                        Taskbar::Ready(p) if !wanted.items.is_empty() => p,
                        _ => {
                            if shown.take().is_some() {
                                let _ = ShowWindow(window, SW_HIDE);
                            }
                            continue;
                        }
                    };
                    // Explorer restarted: our window went with its owner, or belongs to the old one.
                    if !IsWindow(Some(window)).as_bool()
                        || GetWindow(window, GW_OWNER).unwrap_or_default() != place.taskbar
                    {
                        let _ = DestroyWindow(window);
                        shown = None;
                        window = match create(place.taskbar, module.into()) {
                            Ok(w) => w,
                            Err(_) => continue,
                        };
                    }
                    let next = Shown { content: wanted, style: place.style, right: place.right, top: place.top };
                    if shown.as_ref() != Some(&next) && paint(window, &next, &font) {
                        let _ = ShowWindow(window, SW_SHOWNOACTIVATE);
                        shown = Some(next);
                    }
                    // The taskbar comes forward when used; stay just above it.
                    let _ = SetWindowPos(
                        window,
                        Some(HWND_TOPMOST),
                        0,
                        0,
                        0,
                        0,
                        SWP_NOMOVE | SWP_NOSIZE | SWP_NOACTIVATE | SWP_NOOWNERZORDER,
                    );
                }
                _ => {
                    DispatchMessageW(&message);
                }
            }
        }
    }
}

unsafe extern "system" fn procedure(window: HWND, message: u32, w: WPARAM, l: LPARAM) -> LRESULT {
    unsafe { DefWindowProcW(window, message, w, l) }
}

unsafe fn create(taskbar: HWND, module: HINSTANCE) -> windows::core::Result<HWND> {
    unsafe {
        CreateWindowExW(
            // Not in Alt+Tab, and a click never takes the keyboard from another app.
            WS_EX_LAYERED | WS_EX_TOOLWINDOW | WS_EX_NOACTIVATE | WS_EX_TOPMOST,
            CLASS,
            w!("Battery levels"),
            WS_POPUP,
            0,
            0,
            1,
            1,
            Some(taskbar), // for a popup this is the owner, which keeps us above it
            None,
            Some(module),
            None,
        )
    }
}

unsafe fn find_place() -> Taskbar {
    unsafe {
        let Ok(taskbar) = FindWindowW(w!("Shell_TrayWnd"), None) else { return Taskbar::Unusable };
        let mut bar = RECT::default();
        if GetWindowRect(taskbar, &mut bar).is_err() || bar.right - bar.left < bar.bottom - bar.top {
            return Taskbar::Unusable;
        }
        // The area that begins with the hidden-icons arrow.
        let mut tray = RECT::default();
        let found = FindWindowExW(Some(taskbar), None, w!("TrayNotifyWnd"), None)
            .and_then(|t| GetWindowRect(t, &mut tray));
        if found.is_err() || tray.left <= bar.left {
            return Taskbar::Unusable;
        }
        let monitor = MonitorFromWindow(taskbar, MONITOR_DEFAULTTOPRIMARY);
        let mut info = MONITORINFO { cbSize: size_of::<MONITORINFO>() as u32, ..Default::default() };
        if !GetMonitorInfoW(monitor, &mut info).as_bool() {
            return Taskbar::Unusable;
        }
        let screen = info.rcMonitor;
        let in_view = bar.bottom.min(screen.bottom) - bar.top.max(screen.top);
        if !IsWindowVisible(taskbar).as_bool() || in_view * 2 < bar.bottom - bar.top || full_screen_app(&screen) {
            return Taskbar::Hidden;
        }
        let dpi = GetDpiForWindow(taskbar).max(96);
        Taskbar::Ready(Place {
            taskbar,
            style: Style {
                height: (bar.bottom - bar.top) as u32,
                scale: dpi as f32 / 96.0,
                light_taskbar: light_taskbar(),
            },
            right: tray.left,
            top: bar.top,
        })
    }
}

/// A game, video or slide show that covers the whole screen.
unsafe fn full_screen_app(screen: &RECT) -> bool {
    unsafe {
        let front = GetForegroundWindow();
        let mut rect = RECT::default();
        // A maximized window can match the screen when the taskbar hides itself.
        if front.is_invalid() || IsZoomed(front).as_bool() || GetWindowRect(front, &mut rect).is_err() {
            return false;
        }
        let mut name = [0u16; 64];
        let n = GetClassNameW(front, &mut name) as usize;
        let class = String::from_utf16_lossy(&name[..n]);
        // The desktop and the shell's own layers also cover the screen.
        let shell = ["Progman", "WorkerW", "Shell_TrayWnd", "XamlExplorerHostIslandWindow", "Windows.UI.Core.CoreWindow"];
        !shell.contains(&class.as_str())
            && rect.left <= screen.left
            && rect.top <= screen.top
            && rect.right >= screen.right
            && rect.bottom >= screen.bottom
    }
}

fn light_taskbar() -> bool {
    let mut value = 0u32;
    let mut size = size_of::<u32>() as u32;
    // SAFETY: the buffer is a live u32 and its size is passed along.
    let status = unsafe {
        RegGetValueW(
            HKEY_CURRENT_USER,
            w!(r"Software\Microsoft\Windows\CurrentVersion\Themes\Personalize"),
            w!("SystemUsesLightTheme"),
            RRF_RT_REG_DWORD,
            None,
            Some((&raw mut value).cast()),
            Some(&mut size),
        )
    };
    status == ERROR_SUCCESS && value != 0
}

/// Draws the row and moves the window there in one step.
unsafe fn paint(window: HWND, shown: &Shown, font: &FontVec) -> bool {
    let Some(map) = draw(&shown.content.items, shown.style, font) else { return false };
    let gap = (shown.content.gap as f32 * shown.style.scale) as i32;
    let at = POINT { x: shown.right - gap - map.width() as i32, y: shown.top };
    unsafe { upload(window, &map, at) }
}

unsafe fn upload(window: HWND, map: &Pixmap, at: POINT) -> bool {
    let (width, height) = (map.width() as i32, map.height() as i32);
    let info = BITMAPINFO {
        bmiHeader: BITMAPINFOHEADER {
            biSize: size_of::<BITMAPINFOHEADER>() as u32,
            biWidth: width,
            biHeight: -height, // top row first
            biPlanes: 1,
            biBitCount: 32,
            biCompression: BI_RGB.0,
            ..Default::default()
        },
        ..Default::default()
    };
    unsafe {
        let dc = CreateCompatibleDC(None);
        let mut bits = std::ptr::null_mut();
        let Ok(bitmap) = CreateDIBSection(Some(dc), &info, DIB_RGB_COLORS, &mut bits, None, 0) else {
            let _ = DeleteDC(dc);
            return false;
        };
        // SAFETY: a 32-bit section of this size holds exactly width * height * 4 bytes.
        let target = std::slice::from_raw_parts_mut(bits.cast::<u8>(), map.data().len());
        for (to, from) in target.chunks_exact_mut(4).zip(map.data().chunks_exact(4)) {
            // Fully clear pixels let clicks through, so keep them just above zero.
            to.copy_from_slice(&[from[2], from[1], from[0], from[3].max(1)]);
        }
        let old = SelectObject(dc, bitmap.into());
        let blend = BLENDFUNCTION {
            BlendOp: AC_SRC_OVER as u8,
            SourceConstantAlpha: 255,
            AlphaFormat: AC_SRC_ALPHA as u8,
            ..Default::default()
        };
        let done = UpdateLayeredWindow(
            window,
            None,
            Some(&at),
            Some(&SIZE { cx: width, cy: height }),
            Some(dc),
            Some(&POINT::default()),
            COLORREF(0),
            Some(&blend),
            ULW_ALPHA,
        );
        SelectObject(dc, old);
        let _ = DeleteObject(bitmap.into());
        let _ = DeleteDC(dc);
        done.is_ok()
    }
}
