// Hide in full screen for a regular (X11) island: no compositor layer to sink into,
// so, as on Windows, the island hides while the active window covers its display.

use std::cell::RefCell;
use std::sync::atomic::{AtomicBool, Ordering};
use std::time::Duration;

use gtk::prelude::*;
use tauri::{AppHandle, Manager};
use x11rb::connection::Connection;
use x11rb::protocol::xproto::{AtomEnum, ConnectionExt, Window};
use x11rb::rust_connection::RustConnection;

const POLL: Duration = Duration::from_millis(1000);

static ON: AtomicBool = AtomicBool::new(false);
static STARTED: AtomicBool = AtomicBool::new(false);
/// True while the island is hidden because a window fills its display.
static HIDDEN: AtomicBool = AtomicBool::new(false);

struct X {
    conn: RustConnection,
    root: Window,
    active: u32,
    wm_pid: u32,
}

thread_local! {
    static X11: RefCell<Option<X>> = const { RefCell::new(None) };
}

/// Main thread.
pub fn watch(app: &AppHandle, on: bool) {
    ON.store(on, Ordering::Relaxed);
    if on && !STARTED.swap(true, Ordering::Relaxed) {
        let app = app.clone();
        gtk::glib::timeout_add_local(POLL, move || {
            follow(&app);
            gtk::glib::ControlFlow::Continue
        });
    }
    follow(app);
}

fn follow(app: &AppHandle) {
    let Some(win) = app.get_webview_window(crate::island::WINDOW_LABEL) else { return };
    let cover = ON.load(Ordering::Relaxed) && island_monitor(&win).is_some_and(|m| active_fills(m));
    if HIDDEN.swap(cover, Ordering::Relaxed) == cover {
        return;
    }
    let _ = if cover { win.hide() } else { win.show() };
}

/// The island's display in X11 pixels: x, y, width, height.
fn island_monitor(win: &tauri::WebviewWindow) -> Option<(i32, i32, i32, i32)> {
    let gw = win.gtk_window().ok()?;
    let monitor = gw.display().monitor_at_window(&gw.window()?)?;
    let (g, s) = (monitor.geometry(), monitor.scale_factor());
    Some((g.x() * s, g.y() * s, g.width() * s, g.height() * s))
}

fn active_fills(monitor: (i32, i32, i32, i32)) -> bool {
    X11.with(|cell| {
        let mut cell = cell.borrow_mut();
        if cell.is_none() {
            *cell = connect();
        }
        let Some(x) = cell.as_ref() else { return false };
        let fills = window_rect(x).is_some_and(|rect| covers(rect, monitor));
        if x.conn.flush().is_err() {
            *cell = None;
        }
        fills
    })
}

fn connect() -> Option<X> {
    let (conn, screen) = x11rb::connect(None).ok()?;
    let root = conn.setup().roots.get(screen)?.root;
    let atom = |name: &str| Some(conn.intern_atom(false, name.as_bytes()).ok()?.reply().ok()?.atom);
    let (active, wm_pid) = (atom("_NET_ACTIVE_WINDOW")?, atom("_NET_WM_PID")?);
    Some(X { conn, root, active, wm_pid })
}

/// The active window's rectangle on the root, unless it is ours or there is none.
fn window_rect(x: &X) -> Option<(i32, i32, i32, i32)> {
    let read = |window: Window, prop: u32, kind: AtomEnum| -> Option<u32> {
        x.conn.get_property(false, window, prop, kind, 0, 1).ok()?.reply().ok()?.value32()?.next()
    };
    let window = read(x.root, x.active, AtomEnum::WINDOW).filter(|w| *w != 0)?;
    if read(window, x.wm_pid, AtomEnum::CARDINAL) == Some(std::process::id()) {
        return None;
    }
    let geometry = x.conn.get_geometry(window).ok()?.reply().ok()?;
    let origin = x.conn.translate_coordinates(window, x.root, 0, 0).ok()?.reply().ok()?;
    Some((origin.dst_x.into(), origin.dst_y.into(), geometry.width.into(), geometry.height.into()))
}

/// `rect` covers the whole of `monitor`, both as x, y, width, height.
fn covers(rect: (i32, i32, i32, i32), monitor: (i32, i32, i32, i32)) -> bool {
    let (x, y, w, h) = rect;
    let (mx, my, mw, mh) = monitor;
    x <= mx && y <= my && x + w >= mx + mw && y + h >= my + mh
}

#[cfg(test)]
mod tests {
    use super::covers;

    const DISPLAY: (i32, i32, i32, i32) = (1920, 0, 2560, 1440);

    #[test]
    fn full_screen_window_covers_its_display() {
        assert!(covers(DISPLAY, DISPLAY));
    }

    #[test]
    fn maximised_window_under_a_panel_does_not() {
        assert!(!covers((1920, 32, 2560, 1408), DISPLAY));
    }

    #[test]
    fn full_screen_on_the_other_display_does_not() {
        assert!(!covers((0, 0, 1920, 1080), DISPLAY));
    }
}
