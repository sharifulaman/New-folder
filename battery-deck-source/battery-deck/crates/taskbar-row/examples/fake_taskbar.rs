//! Tries the row against a stand-in taskbar, for test systems without a real one.
//! Steps: shown, clicked by hand, taskbar moved, taskbar recreated, hidden.
#[cfg(not(windows))]
fn main() {}

#[cfg(windows)]
fn main() {
    use std::{thread::sleep, time::Duration};
    use taskbar_row::{Icon::*, Item, Row};
    use windows::{core::w, Win32::{Foundation::*, Graphics::Gdi::*, UI::WindowsAndMessaging::*}};

    unsafe extern "system" fn procedure(h: HWND, m: u32, w: WPARAM, l: LPARAM) -> LRESULT {
        unsafe { DefWindowProcW(h, m, w, l) }
    }
    unsafe fn bar(y: i32, tray_x: i32) -> HWND {
        unsafe {
            let bar = CreateWindowExW(WS_EX_TOOLWINDOW, w!("Shell_TrayWnd"), None, WS_POPUP | WS_VISIBLE, 0, y, 1024, 48, None, None, None, None).unwrap();
            CreateWindowExW(Default::default(), w!("TrayNotifyWnd"), None, WS_CHILD | WS_VISIBLE, tray_x, 0, 1024 - tray_x, 48, Some(bar), None, None, None).unwrap();
            bar
        }
    }
    fn pump(ms: u64) {
        for _ in 0..ms / 20 {
            let mut m = MSG::default();
            while unsafe { PeekMessageW(&mut m, None, 0, 0, PM_REMOVE) }.as_bool() {
                unsafe { DispatchMessageW(&m) };
            }
            sleep(Duration::from_millis(20));
        }
    }
    fn report(step: &str, row: &Row) {
        let mut r = RECT::default();
        let state = match unsafe { FindWindowW(w!("BatteryDeckRow"), None) } {
            Ok(h) => {
                let _ = unsafe { GetWindowRect(h, &mut r) };
                format!("visible={} left={} right={} top={} height={}", unsafe { IsWindowVisible(h) }.as_bool(), r.left, r.right, r.top, r.bottom - r.top)
            }
            Err(_) => "no window".into(),
        };
        println!("{step}: {state} works={}", row.works());
    }
    unsafe {
        for (class, color) in [(w!("Shell_TrayWnd"), 0x181410), (w!("TrayNotifyWnd"), 0x503020)] {
            RegisterClassW(&WNDCLASSW { lpfnWndProc: Some(procedure), lpszClassName: class, hbrBackground: CreateSolidBrush(COLORREF(color)), ..Default::default() });
        }
        let row = Row::start(|| println!("clicked"));
        let item = |icon, text: &str| Item { icon, text: text.into(), low: false };
        row.set(vec![item(Keyboard, "75%"), item(Headset, "86%"), item(Mouse, "95%")], 0);
        let first = bar(720, 800);
        pump(3000);
        report("shown", &row);
        pump(3000); // time for a click from outside
        SetWindowPos(first, None, 0, 600, 0, 0, SWP_NOSIZE | SWP_NOZORDER).unwrap();
        pump(1000);
        report("moved", &row);
        DestroyWindow(first).unwrap();
        pump(1000);
        report("taskbar gone", &row);
        let _second = bar(720, 700);
        pump(1000);
        report("taskbar back", &row);
        row.set(vec![], 0);
        pump(1000);
        report("empty", &row);
    }
}
