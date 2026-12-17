#!/usr/bin/env python3
"""
Daemon unificado y ultraligero para Hyprland (GTK3 + GtkLayerShell):
  1. Wallpaper aleatorio sin repetición por workspace (capa BACKGROUND, reemplaza swaybg).
     - Caché en disco pre-escalada por resolución (~/.cache/hypr-wallpapers/<WxH>/).
     - Caché LRU en RAM de superficies Cairo (cambio < 1 ms en workspaces recientes).
     - Decodificación asíncrona en hilo secundario (cero congelamientos al cambiar rápido).
  2. Reloj de escritorio minimalista (capa BOTTOM), visible solo en workspaces vacíos.
  3. Un solo proceso y una sola conexión IPC con Hyprland (0% CPU en reposo).
"""

from collections import OrderedDict
from concurrent.futures import ThreadPoolExecutor
import datetime
import hashlib
import json
import os
import random
import signal
import socket
import sys
import threading
import time

import cairo
from PIL import Image, ImageOps

WALLPAPER_DIR = os.path.expanduser("~/Wallpapers")
FALLBACK_WALLPAPER_DIR = os.path.expanduser("~/dotfiles/hypr/wallpapers")
CACHE_ROOT = os.path.expanduser("~/.cache/hypr-wallpapers")
IMAGE_EXTS = (".png", ".jpg", ".jpeg", ".webp")
MAX_RAM_SURFACES = 5  # ~20-35 MB máx en RAM para cambios instantáneos (< 1 ms)

DAYS_ES = (
    "Lunes",
    "Martes",
    "Miércoles",
    "Jueves",
    "Viernes",
    "Sábado",
    "Domingo",
)

MONTHS_ES = (
    "",
    "enero",
    "febrero",
    "marzo",
    "abril",
    "mayo",
    "junio",
    "julio",
    "agosto",
    "septiembre",
    "octubre",
    "noviembre",
    "diciembre",
)

CLOCK_CSS = b"""
window.clock-window {
    background-color: transparent;
}

.clock-container {
    background-color: transparent;
    padding: 16px 28px;
}

.clock-time {
    font-family: "JetBrainsMono Nerd Font", "JetBrains Mono", monospace;
    font-size: 76px;
    font-weight: 700;
    color: rgba(237, 229, 251, 0.92);
    text-shadow: 0 4px 22px rgba(13, 10, 20, 0.78);
    letter-spacing: 2px;
}

.clock-date {
    font-family: "JetBrainsMono Nerd Font", "JetBrains Mono", monospace;
    font-size: 16px;
    font-weight: 600;
    color: rgba(216, 180, 254, 0.88);
    text-shadow: 0 2px 14px rgba(13, 10, 20, 0.82);
    letter-spacing: 1px;
    margin-top: -6px;
}
"""

RELEVANT_EVENTS = frozenset(
    {
        "workspace",
        "workspacev2",
        "focusedmon",
        "focusedmonv2",
        "openwindow",
        "closewindow",
        "movewindow",
        "movewindowv2",
        "activespecial",
        "activespecialv2",
        "monitoradded",
        "monitoraddedv2",
        "monitorremoved",
        "monitorremovedv2",
        "createworkspace",
        "createworkspacev2",
        "destroyworkspace",
        "destroyworkspacev2",
        "moveworkspace",
        "moveworkspacev2",
    }
)


def get_runtime_dir() -> str:
    return os.environ.get("XDG_RUNTIME_DIR", f"/run/user/{os.getuid()}")


def get_control_socket_path() -> str:
    return os.path.join(get_runtime_dir(), "hypr-desktop.sock")


def get_pid_file_path() -> str:
    return os.path.join(get_runtime_dir(), "hypr-desktop.pid")


def claim_single_instance():
    pid_path = get_pid_file_path()
    my_pid = os.getpid()
    try:
        with open(pid_path, "r", encoding="utf-8") as f:
            old_pid = int(f.read().strip())
    except (OSError, ValueError):
        old_pid = None

    if old_pid and old_pid != my_pid:
        try:
            with open(f"/proc/{old_pid}/cmdline", "rb") as f:
                cmdline = f.read().decode("utf-8", errors="ignore")
            if "hypr-desktop.py" in cmdline:
                os.kill(old_pid, signal.SIGTERM)
                for _ in range(20):
                    time.sleep(0.05)
                    try:
                        os.kill(old_pid, 0)
                    except ProcessLookupError:
                        break
        except OSError:
            pass

    try:
        with open(pid_path, "w", encoding="utf-8") as f:
            f.write(f"{my_pid}\n")
    except OSError:
        pass


def release_single_instance():
    pid_path = get_pid_file_path()
    try:
        with open(pid_path, "r", encoding="utf-8") as f:
            stored = int(f.read().strip())
        if stored == os.getpid():
            os.unlink(pid_path)
    except (OSError, ValueError):
        pass


def get_hypr_socket_path(sock_name: str) -> str:
    runtime_dir = get_runtime_dir()
    sig = os.environ.get("HYPRLAND_INSTANCE_SIGNATURE")
    if sig:
        return os.path.join(runtime_dir, "hypr", sig, sock_name)

    hypr_dir = os.path.join(runtime_dir, "hypr")
    if os.path.isdir(hypr_dir):
        for entry in sorted(os.listdir(hypr_dir), reverse=True):
            candidate = os.path.join(hypr_dir, entry, sock_name)
            if os.path.exists(candidate):
                return candidate
    raise RuntimeError("No se encontró el socket de Hyprland.")


def hypr_query(cmd: str):
    sock_path = get_hypr_socket_path(".socket.sock")
    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
        s.settimeout(2.0)
        s.connect(sock_path)
        s.sendall(cmd.encode("utf-8"))
        chunks = []
        while True:
            data = s.recv(8192)
            if not data:
                break
            chunks.append(data)
    return json.loads(b"".join(chunks).decode("utf-8"))


def scan_wallpapers(primary_dir: str = WALLPAPER_DIR) -> list[str]:
    files: list[str] = []
    if os.path.isdir(primary_dir):
        for entry in sorted(os.listdir(primary_dir)):
            if entry.lower().endswith(IMAGE_EXTS):
                full = os.path.join(primary_dir, entry)
                if os.path.isfile(full):
                    files.append(full)
    if not files and os.path.isdir(FALLBACK_WALLPAPER_DIR):
        for entry in sorted(os.listdir(FALLBACK_WALLPAPER_DIR)):
            if entry.lower().endswith(IMAGE_EXTS):
                full = os.path.join(FALLBACK_WALLPAPER_DIR, entry)
                if os.path.isfile(full):
                    files.append(full)
    return files


def cache_path_for(src_path: str, width: int, height: int) -> str:
    st = os.stat(src_path)
    key = f"{os.path.abspath(src_path)}:{st.st_mtime_ns}:{st.st_size}:{width}x{height}"
    digest = hashlib.sha1(key.encode("utf-8")).hexdigest()[:16]
    return os.path.join(CACHE_ROOT, f"{width}x{height}", f"{digest}.jpg")


def ensure_cached_wallpaper(src_path: str, width: int, height: int) -> str:
    dst = cache_path_for(src_path, width, height)
    if os.path.isfile(dst):
        return dst

    out_dir = os.path.dirname(dst)
    os.makedirs(out_dir, exist_ok=True)
    tmp = f"{dst}.{os.getpid()}.{threading.get_ident()}.tmp"
    try:
        with Image.open(src_path) as raw_im:
            im = ImageOps.exif_transpose(raw_im)
            if im.mode != "RGB":
                im = im.convert("RGB")
            fitted = ImageOps.fit(
                im,
                (width, height),
                method=Image.Resampling.LANCZOS,
                centering=(0.5, 0.5),
            )
            fitted.save(tmp, format="JPEG", quality=90, optimize=True)
        os.replace(tmp, dst)
    finally:
        if os.path.exists(tmp):
            try:
                os.unlink(tmp)
            except OSError:
                pass
    return dst


def load_cairo_surface(src_path: str, width: int, height: int) -> tuple[cairo.ImageSurface, bytearray]:
    cached = ensure_cached_wallpaper(src_path, width, height)
    with Image.open(cached) as im:
        if im.mode != "RGB":
            im = im.convert("RGB")
        if im.size != (width, height):
            im = ImageOps.fit(im, (width, height), method=Image.Resampling.BILINEAR)
        buf = bytearray(im.tobytes("raw", "BGRX"))
    surf = cairo.ImageSurface.create_for_data(
        buf, cairo.FORMAT_RGB24, width, height, width * 4
    )
    return surf, buf


def precache_resolutions(resolutions: list[tuple[int, int]]):
    files = scan_wallpapers()
    if not files:
        print("No se encontraron wallpapers para precachear.")
        return
    for w, h in resolutions:
        for path in files:
            ensure_cached_wallpaper(path, w, h)
    print(f"Caché lista: {len(files)} imágenes x {len(resolutions)} resoluciones en {CACHE_ROOT}")


class WallpaperDeck:
    """Baraja aleatoria sin repetición por workspace."""

    def __init__(self, wall_dir: str = WALLPAPER_DIR):
        self.wall_dir = wall_dir
        self._dir_mtime_ns: int = -1
        self.all_files: list[str] = []
        self.deck: list[str] = []
        self.ws_map: dict[int, str] = {}
        self.refresh_catalog()

    def refresh_catalog(self):
        try:
            mtime = os.stat(self.wall_dir).st_mtime_ns
        except OSError:
            mtime = -1

        if mtime == self._dir_mtime_ns and self.all_files:
            return
        self._dir_mtime_ns = mtime

        new_files = scan_wallpapers(self.wall_dir)
        new_set = set(new_files)
        old_set = set(self.all_files)

        # Limpia asignaciones y baraja si algún archivo fue borrado
        self.ws_map = {ws: p for ws, p in self.ws_map.items() if p in new_set}
        self.deck = [p for p in self.deck if p in new_set]

        # Agrega archivos recién añadidos en posiciones aleatorias de la baraja
        added = list(new_set - old_set)
        if added:
            if not self.all_files:
                self.deck = list(new_files)
                random.shuffle(self.deck)
            else:
                self.deck.extend(added)
                random.shuffle(self.deck)

        self.all_files = new_files

    def reshuffle_all(self):
        self.ws_map.clear()
        self.all_files = scan_wallpapers(self.wall_dir)
        self.deck = list(self.all_files)
        random.shuffle(self.deck)

    def set_for_workspace(self, ws_id: int, path: str):
        if not os.path.isfile(path):
            return
        self.ws_map[ws_id] = path
        if path in self.deck:
            self.deck.remove(path)

    def get_for_workspace(self, ws_id: int, avoid: set[str] | None = None) -> str | None:
        self.refresh_catalog()
        if not self.all_files:
            return None

        existing = self.ws_map.get(ws_id)
        if existing and os.path.isfile(existing):
            return existing

        avoid_set = avoid or set()
        if not self.deck:
            self.deck = list(self.all_files)
            random.shuffle(self.deck)

        chosen = None
        if len(self.all_files) > 1 and avoid_set:
            for idx, candidate in enumerate(self.deck):
                if candidate not in avoid_set:
                    chosen = self.deck.pop(idx)
                    break

        if chosen is None:
            chosen = self.deck.pop(0)

        self.ws_map[ws_id] = chosen
        return chosen


def format_now() -> tuple[str, str]:
    now = datetime.datetime.now()
    time_str = now.strftime("%H:%M")
    date_str = f"{DAYS_ES[now.weekday()]}, {now.day:02d} de {MONTHS_ES[now.month]}"
    return time_str, date_str


def logical_size(hmon: dict) -> tuple[int, int]:
    w = hmon.get("width", 0)
    h = hmon.get("height", 0)
    scale = hmon.get("scale", 1.0) or 1.0
    transform = hmon.get("transform", 0)
    if transform in (1, 3, 5, 7):
        w, h = h, w
    return (round(w / scale), round(h / scale))


def run_gui():
    claim_single_instance()
    import gi

    gi.require_version("Gtk", "3.0")
    gi.require_version("Gdk", "3.0")
    gi.require_version("GtkLayerShell", "0.1")

    from gi.repository import Gdk, GLib, Gtk, GtkLayerShell  # noqa: E402

    try:
        from gi.repository import GLibUnix  # noqa: E402
    except ImportError:
        GLibUnix = None

    class WallpaperWindow(Gtk.Window):
        def __init__(self, gdk_monitor: Gdk.Monitor):
            super().__init__(type=Gtk.WindowType.TOPLEVEL)
            self.gdk_monitor = gdk_monitor
            self._surface: cairo.ImageSurface | None = None
            self._surface_buf: bytearray | None = None
            self._current_path: str | None = None
            self._generation: int = 0

            self.set_decorated(False)
            self.set_accept_focus(False)
            self.set_skip_taskbar_hint(True)
            self.set_skip_pager_hint(True)
            self.set_app_paintable(True)

            GtkLayerShell.init_for_window(self)
            GtkLayerShell.set_layer(self, GtkLayerShell.Layer.BACKGROUND)
            GtkLayerShell.set_namespace(self, "hypr-wallpaper")
            GtkLayerShell.set_monitor(self, gdk_monitor)
            GtkLayerShell.set_exclusive_zone(self, -1)
            GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.NONE)
            for edge in (
                GtkLayerShell.Edge.TOP,
                GtkLayerShell.Edge.BOTTOM,
                GtkLayerShell.Edge.LEFT,
                GtkLayerShell.Edge.RIGHT,
            ):
                GtkLayerShell.set_anchor(self, edge, True)

            self.connect("draw", self._on_draw)
            self.connect("realize", self._apply_passthrough)
            self.connect("map", self._apply_passthrough)
            self.connect("size-allocate", self._apply_passthrough)
            self.show()

        def pixel_size(self) -> tuple[int, int]:
            geo = self.gdk_monitor.get_geometry()
            scale = max(1, self.gdk_monitor.get_scale_factor())
            return max(1, geo.width * scale), max(1, geo.height * scale)

        def set_surface(self, path: str, surf: cairo.ImageSurface, buf: bytearray):
            self._current_path = path
            self._surface = surf
            self._surface_buf = buf
            self.queue_draw()

        def _on_draw(self, _widget, cr):
            cr.set_operator(cairo.OPERATOR_SOURCE)
            if self._surface is not None:
                scale = max(1, self.gdk_monitor.get_scale_factor())
                if scale > 1:
                    cr.scale(1.0 / scale, 1.0 / scale)
                cr.set_source_surface(self._surface, 0, 0)
            else:
                cr.set_source_rgb(0.055, 0.043, 0.086)
            cr.paint()
            return True

        def _apply_passthrough(self, *_args):
            gdk_win = self.get_window()
            if gdk_win is not None:
                gdk_win.input_shape_combine_region(cairo.Region(), 0, 0)

    class ClockWindow(Gtk.Window):
        def __init__(self, gdk_monitor: Gdk.Monitor):
            super().__init__(type=Gtk.WindowType.TOPLEVEL)
            self.gdk_monitor = gdk_monitor
            self._last_time = ""
            self._last_date = ""

            self.get_style_context().add_class("clock-window")
            self.set_decorated(False)
            self.set_resizable(False)
            self.set_accept_focus(False)
            self.set_skip_taskbar_hint(True)
            self.set_skip_pager_hint(True)

            screen = self.get_screen()
            visual = screen.get_rgba_visual()
            if visual is not None:
                self.set_visual(visual)
            self.set_app_paintable(True)

            GtkLayerShell.init_for_window(self)
            GtkLayerShell.set_layer(self, GtkLayerShell.Layer.BOTTOM)
            GtkLayerShell.set_namespace(self, "desktop-clock")
            GtkLayerShell.set_monitor(self, gdk_monitor)
            GtkLayerShell.set_keyboard_mode(self, GtkLayerShell.KeyboardMode.NONE)

            self.box = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=4)
            self.box.get_style_context().add_class("clock-container")
            self.box.set_halign(Gtk.Align.CENTER)
            self.box.set_valign(Gtk.Align.CENTER)

            self.time_label = Gtk.Label()
            self.time_label.get_style_context().add_class("clock-time")
            self.time_label.set_halign(Gtk.Align.CENTER)

            self.date_label = Gtk.Label()
            self.date_label.get_style_context().add_class("clock-date")
            self.date_label.set_halign(Gtk.Align.CENTER)

            self.box.pack_start(self.time_label, False, False, 0)
            self.box.pack_start(self.date_label, False, False, 0)
            self.add(self.box)
            self.box.show_all()

            self.connect("draw", self._on_draw)
            self.connect("realize", self._apply_passthrough)
            self.connect("map", self._apply_passthrough)
            self.connect("size-allocate", self._apply_passthrough)

        def _on_draw(self, _widget, cr):
            cr.set_operator(cairo.OPERATOR_SOURCE)
            cr.set_source_rgba(0, 0, 0, 0)
            cr.paint()
            cr.set_operator(cairo.OPERATOR_OVER)
            return False

        def _apply_passthrough(self, *_args):
            gdk_win = self.get_window()
            if gdk_win is not None:
                gdk_win.input_shape_combine_region(cairo.Region(), 0, 0)

        def update_text(self, time_str: str, date_str: str):
            if time_str != self._last_time:
                self.time_label.set_text(time_str)
                self._last_time = time_str
            if date_str != self._last_date:
                self.date_label.set_text(date_str)
                self._last_date = date_str

    class HyprDesktopApp:
        def __init__(self):
            self.display = Gdk.Display.get_default()
            self.deck = WallpaperDeck()
            self.surface_cache: OrderedDict[
                tuple[str, int, int], tuple[cairo.ImageSurface, bytearray]
            ] = OrderedDict()
            self.wall_windows: dict[Gdk.Monitor, WallpaperWindow] = {}
            self.clock_windows: dict[Gdk.Monitor, ClockWindow] = {}

            self._executor = ThreadPoolExecutor(max_workers=1)
            self._refresh_source_id: int | None = None
            self._clock_source_id: int | None = None
            self._stop_event = threading.Event()
            self._ctrl_sock: socket.socket | None = None

            provider = Gtk.CssProvider()
            provider.load_from_data(CLOCK_CSS)
            Gtk.StyleContext.add_provider_for_screen(
                Gdk.Screen.get_default(),
                provider,
                Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION,
            )

            for i in range(self.display.get_n_monitors()):
                mon = self.display.get_monitor(i)
                if mon is not None:
                    self._add_monitor(mon)

            self.display.connect("monitor-added", self._on_monitor_added)
            self.display.connect("monitor-removed", self._on_monitor_removed)

            self._update_all_clocks()
            self._schedule_next_minute()
            self.refresh_all()

            threading.Thread(target=self._listen_hyprland_events, daemon=True).start()
            threading.Thread(target=self._listen_control_socket, daemon=True).start()

        def _add_monitor(self, gdk_monitor: Gdk.Monitor):
            if gdk_monitor not in self.wall_windows:
                self.wall_windows[gdk_monitor] = WallpaperWindow(gdk_monitor)
            if gdk_monitor not in self.clock_windows:
                cw = ClockWindow(gdk_monitor)
                time_str, date_str = format_now()
                cw.update_text(time_str, date_str)
                self.clock_windows[gdk_monitor] = cw

        def _on_monitor_added(self, _display, gdk_monitor: Gdk.Monitor):
            self._add_monitor(gdk_monitor)
            self.schedule_refresh()

        def _on_monitor_removed(self, _display, gdk_monitor: Gdk.Monitor):
            ww = self.wall_windows.pop(gdk_monitor, None)
            if ww is not None:
                ww.destroy()
            cw = self.clock_windows.pop(gdk_monitor, None)
            if cw is not None:
                cw.destroy()
            self.schedule_refresh()

        def _update_all_clocks(self):
            time_str, date_str = format_now()
            for cw in self.clock_windows.values():
                cw.update_text(time_str, date_str)

        def _schedule_next_minute(self):
            if self._clock_source_id is not None:
                GLib.source_remove(self._clock_source_id)
            now = datetime.datetime.now()
            delay = max(1, 60 - now.second)
            self._clock_source_id = GLib.timeout_add_seconds(delay, self._on_clock_tick)

        def _on_clock_tick(self) -> bool:
            self._clock_source_id = None
            self._update_all_clocks()
            self._schedule_next_minute()
            return False

        def schedule_refresh(self) -> bool:
            if self._refresh_source_id is not None:
                GLib.source_remove(self._refresh_source_id)
            self._refresh_source_id = GLib.timeout_add(25, self._do_refresh)
            return False

        def _do_refresh(self) -> bool:
            self._refresh_source_id = None
            self._update_all_clocks()
            self.refresh_all()
            return False

        def _match_hypr_monitor(
            self, gdk_monitor: Gdk.Monitor, hypr_monitors: list[dict]
        ) -> dict | None:
            if not hypr_monitors:
                return None
            geo = gdk_monitor.get_geometry()

            for hm in hypr_monitors:
                if hm.get("x") == geo.x and hm.get("y") == geo.y:
                    return hm

            gdk_model = (gdk_monitor.get_model() or "").lower()
            for hm in hypr_monitors:
                lw, lh = logical_size(hm)
                hmodel = (hm.get("model") or "").lower()
                if lw == geo.width and lh == geo.height and gdk_model and gdk_model in hmodel:
                    return hm

            for hm in hypr_monitors:
                lw, lh = logical_size(hm)
                if lw == geo.width and lh == geo.height:
                    return hm

            if len(hypr_monitors) == 1:
                return hypr_monitors[0]
            return None

        def _put_lru(
            self,
            key: tuple[str, int, int],
            value: tuple[cairo.ImageSurface, bytearray],
        ):
            self.surface_cache[key] = value
            self.surface_cache.move_to_end(key)
            while len(self.surface_cache) > MAX_RAM_SURFACES:
                self.surface_cache.popitem(last=False)

        def _apply_wallpaper(self, ww: WallpaperWindow, path: str):
            pw, ph = ww.pixel_size()
            if ww._current_path == path and ww._surface is not None:
                if ww._surface.get_width() == pw and ww._surface.get_height() == ph:
                    return

            key = (path, pw, ph)
            cached = self.surface_cache.get(key)
            if cached is not None:
                self.surface_cache.move_to_end(key)
                ww._generation += 1
                ww.set_surface(path, cached[0], cached[1])
                return

            ww._generation += 1
            gen = ww._generation

            def _decode():
                try:
                    surf, buf = load_cairo_surface(path, pw, ph)
                except Exception:
                    return
                GLib.idle_add(self._finish_decode, ww, gen, path, pw, ph, surf, buf)

            self._executor.submit(_decode)

        def _finish_decode(
            self,
            ww: WallpaperWindow,
            gen: int,
            path: str,
            pw: int,
            ph: int,
            surf: cairo.ImageSurface,
            buf: bytearray,
        ) -> bool:
            self._put_lru((path, pw, ph), (surf, buf))
            if ww.gdk_monitor in self.wall_windows and ww._generation == gen:
                ww.set_surface(path, surf, buf)
            return False

        def refresh_all(self):
            try:
                hypr_monitors = hypr_query("j/monitors")
                hypr_workspaces = hypr_query("j/workspaces")
            except Exception:
                return

            ws_windows = {
                ws.get("id"): ws.get("windows", 0)
                for ws in hypr_workspaces
                if isinstance(ws, dict)
            }

            visible_paths: set[str] = set()
            for ww in self.wall_windows.values():
                if ww._current_path:
                    visible_paths.add(ww._current_path)

            for gdk_monitor in list(self.wall_windows.keys()):
                ww = self.wall_windows.get(gdk_monitor)
                cw = self.clock_windows.get(gdk_monitor)
                hm = self._match_hypr_monitor(gdk_monitor, hypr_monitors)

                if hm is None or hm.get("disabled", False):
                    if cw is not None and cw.get_visible():
                        cw.hide()
                    continue

                active_ws_id = (hm.get("activeWorkspace") or {}).get("id", 0)
                special_ws_id = (hm.get("specialWorkspace") or {}).get("id", 0)

                # 1. Wallpaper por workspace (aleatorio sin repetición)
                if ww is not None and active_ws_id != 0:
                    wall_path = self.deck.get_for_workspace(active_ws_id, avoid=visible_paths)
                    if wall_path:
                        visible_paths.add(wall_path)
                        self._apply_wallpaper(ww, wall_path)

                # 2. Reloj solo cuando el workspace activo y scratchpad están vacíos
                if cw is not None:
                    active_empty = ws_windows.get(active_ws_id, 0) == 0
                    special_empty = (special_ws_id == 0) or (
                        ws_windows.get(special_ws_id, 0) == 0
                    )
                    should_show = active_empty and special_empty
                    if should_show and not cw.get_visible():
                        cw.show()
                    elif not should_show and cw.get_visible():
                        cw.hide()

        def handle_reshuffle(self, *_args):
            self.deck.reshuffle_all()
            self.refresh_all()
            return True

        def _handle_control_cmd(self, raw: str) -> bool:
            line = raw.strip()
            if line == "shuffle":
                self.deck.reshuffle_all()
                self.refresh_all()
            elif line.startswith("set "):
                path = line[4:].strip()
                if os.path.isfile(path):
                    try:
                        ws = hypr_query("j/activeworkspace")
                        ws_id = ws.get("id", 0)
                        if ws_id:
                            self.deck.set_for_workspace(ws_id, path)
                            self.refresh_all()
                    except Exception:
                        pass
            return False

        def _listen_control_socket(self):
            sock_path = get_control_socket_path()
            if os.path.exists(sock_path):
                try:
                    os.unlink(sock_path)
                except OSError:
                    pass
            try:
                srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                srv.bind(sock_path)
                srv.listen(4)
                srv.settimeout(1.0)
                self._ctrl_sock = srv
            except OSError:
                return

            while not self._stop_event.is_set():
                try:
                    conn, _ = srv.accept()
                except socket.timeout:
                    continue
                except OSError:
                    break
                with conn:
                    try:
                        data = conn.recv(4096).decode("utf-8", errors="ignore")
                        if data:
                            GLib.idle_add(self._handle_control_cmd, data)
                    except OSError:
                        pass

            try:
                srv.close()
                if os.path.exists(sock_path):
                    os.unlink(sock_path)
            except OSError:
                pass

        def _listen_hyprland_events(self):
            while not self._stop_event.is_set():
                try:
                    sock_path = get_hypr_socket_path(".socket2.sock")
                    with socket.socket(socket.AF_UNIX, socket.SOCK_STREAM) as s:
                        s.connect(sock_path)
                        buf = b""
                        while not self._stop_event.is_set():
                            chunk = s.recv(4096)
                            if not chunk:
                                break
                            buf += chunk
                            while b"\n" in buf:
                                line, buf = buf.split(b"\n", 1)
                                event_name = line.decode(
                                    "utf-8", errors="ignore"
                                ).split(">>", 1)[0]
                                if event_name in RELEVANT_EVENTS:
                                    GLib.idle_add(self.schedule_refresh)
                except OSError:
                    if self._stop_event.is_set():
                        break
                    time.sleep(1.0)

        def quit(self, *_args):
            self._stop_event.set()
            self._executor.shutdown(wait=False, cancel_futures=True)
            Gtk.main_quit()

    app = HyprDesktopApp()
    if GLibUnix is not None and hasattr(GLibUnix, "signal_add"):
        GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signal.SIGINT, app.quit)
        GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, app.quit)
        GLibUnix.signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR1, app.handle_reshuffle)
    else:
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGINT, app.quit)
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, app.quit)
        GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGUSR1, app.handle_reshuffle)
    try:
        Gtk.main()
    finally:
        release_single_instance()


def main():
    if len(sys.argv) >= 2 and sys.argv[1] == "--precache":
        resolutions: list[tuple[int, int]] = []
        for arg in sys.argv[2:]:
            if "x" in arg.lower():
                w_s, h_s = arg.lower().split("x", 1)
                resolutions.append((int(w_s), int(h_s)))
        if not resolutions:
            resolutions = [(1366, 768), (1920, 1080)]
        precache_resolutions(resolutions)
        return

    run_gui()


if __name__ == "__main__":
    main()
