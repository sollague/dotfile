-- #######################################################################################
-- HYPRLAND CONFIGURATION — Modular Theme-Driven Setup
-- Compatible with Hyprland 0.57+ (Lua)
-- #######################################################################################

-- Tokens de color activos (generados por ~/dotfiles/themes/apply-theme.sh)
package.loaded["colors"] = nil
local colors = require("colors")

------------------
---- MONITORS ----
------------------

-- Ambos monitores a 60Hz para evitar tasas de refresco mixtas
hl.monitor({
    output   = "eDP-1",
    mode     = "1366x768@60",
    position = "0x0",
    scale    = 1,
})

hl.monitor({
    output   = "HDMI-A-2",
    mode     = "1920x1080@60",
    position = "1366x0",
    scale    = 1,
})

-- Alternativa de un solo monitor Samsung a 75.50Hz (comenta los 2 bloques de arriba y descomenta estos):
-- hl.monitor({ output = "HDMI-A-2", mode = "1920x1080@75.50", position = "0x0", scale = 1 })
-- hl.monitor({ output = "eDP-1", disabled = true })

-- Fallback para otros monitores
hl.monitor({
    output   = "",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("HYPRCURSOR_SIZE", "24")

-- Aceleración Intel HD 620 (Kaby Lake) y Wayland nativo
hl.env("MESA_LOADER_DRIVER_OVERRIDE", "iris")
hl.env("LIBVA_DRIVER_NAME", "iHD")
hl.env("GDK_BACKEND", "wayland,x11,*")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("MOZ_ENABLE_WAYLAND", "1")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

---------------------
---- MY PROGRAMS ----
---------------------

local terminal    = "kitty"
local fileManager = "thunar"
local menu        = "rofi -show drun"
local browser     = "firefox"

-------------------
---- AUTOSTART ----
-------------------

hl.on("hyprland.start", function()
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")
    hl.exec_cmd("systemctl --user start hyprland-session.target")
    hl.exec_cmd("killall waybar 2>/dev/null; waybar")
    hl.exec_cmd("pkill -x dunst 2>/dev/null; dunst")
    -- Desactivados para ahorrar ~50-80MB de RAM (Waybar ya gestiona WiFi y Bluetooth)
    -- hl.exec_cmd("nm-applet --indicator")
    -- hl.exec_cmd("blueman-applet")
    hl.exec_cmd("pkill -x hypridle 2>/dev/null; hypridle")
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")
    hl.exec_cmd("pkill -x swaybg 2>/dev/null; exec python3 ~/.config/hypr/scripts/hypr-desktop.py")
    hl.exec_cmd("/usr/libexec/polkit-mate-authentication-agent-1")
    hl.exec_cmd("~/.config/hypr/scripts/battery-notify.sh")
end)

---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,
        sensitivity  = 0,

        touchpad = {
            natural_scroll = false,
        },
    },
})

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})

hl.device({
    name        = "epic-mouse-v1",
    sensitivity = -0.5,
})

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
    general = {
        gaps_in     = 5,
        gaps_out    = 10,
        border_size = 2,

        -- Colores dinámicos gestionados por el motor de temas (SUPER + ALT + T)
        col = {
            active_border   = colors.border_active,
            inactive_border = colors.border_inactive,
        },

        resize_on_border = true,
        allow_tearing    = false,

        layout = "dwindle",
    },

    decoration = {
        rounding       = 10,
        rounding_power = 2.5,

        -- Ventanas opacas para evitar alpha-blending/blur innecesario en apps normales;
        -- dim_inactive da jerarquía visual con casi 0 costo en GPU.
        active_opacity   = 1.0,
        inactive_opacity = 1.0,
        dim_inactive     = true,
        dim_strength     = 0.08,

        -- Sombra compacta y sutil (restringida a ventanas flotantes mediante windowrule)
        shadow = {
            enabled        = true,
            range          = 8,
            render_power   = 3,
            color          = colors.shadow_color,
            color_inactive = "rgba(00000000)",
            offset         = { 0, 2 },
        },

        -- Blur ligero de 1 sola pasada: solo actúa en superficies traslúcidas (kitty, waybar, rofi)
        blur = {
            enabled           = true,
            size              = 3,
            passes            = 1,
            new_optimizations = true,
            xray              = true,
            ignore_opacity    = false,
            vibrancy          = 0.0,
            special           = false,
            popups            = false,
        },
    },

    animations = {
        enabled = true,
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    misc = {
        force_default_wallpaper         = 0,
        disable_hyprland_logo           = true,
        disable_splash_rendering        = true,
        disable_hyprland_guiutils_check = true,
        mouse_move_enables_dpms         = true,
        animate_manual_resizes          = false,
        animate_mouse_windowdragging    = false,
        render_unfocused_fps            = 15,
        vrr                             = 0,
    },

    -- Optimizaciones del motor de render en Hyprland 0.55+ para GPU integrada
    render = {
        direct_scanout        = 1,
        new_render_scheduling = true,
    },

    debug = {
        vfr = true,
    },

    xwayland = {
        force_zero_scaling = true,
    },
})

-- Curvas fluidas tipo macOS / End-4 (0% consumo en reposo gracias a debug.vfr = true)
hl.curve("easeOutQuint",   { type = "bezier", points = { { 0.23, 1 },    { 0.32, 1 }    } })
hl.curve("easeInOutCubic", { type = "bezier", points = { { 0.65, 0.05 }, { 0.36, 1 }    } })
hl.curve("softOvershoot",  { type = "bezier", points = { { 0.05, 0.9 },  { 0.1, 1.03 }  } })
hl.curve("quick",          { type = "bezier", points = { { 0.15, 0 },    { 0.1, 1 }     } })

-- Ventanas: entrada fluida con zoom sutil, salida rápida y reacomodo mantequilla
hl.animation({ leaf = "windowsIn",        enabled = true,  speed = 3.2, bezier = "softOvershoot",  style = "popin 84%" })
hl.animation({ leaf = "windowsOut",       enabled = true,  speed = 2.2, bezier = "quick",          style = "popin 88%" })
hl.animation({ leaf = "windowsMove",      enabled = true,  speed = 3.5, bezier = "easeOutQuint" })

-- Capas (Rofi, notificaciones Dunst, Waybar)
hl.animation({ leaf = "layersIn",         enabled = true,  speed = 2.8, bezier = "easeOutQuint",   style = "popin 88%" })
hl.animation({ leaf = "layersOut",        enabled = true,  speed = 2.0, bezier = "quick",          style = "popin 92%" })
hl.animation({ leaf = "fadeLayersIn",     enabled = true,  speed = 2.2, bezier = "easeOutQuint" })
hl.animation({ leaf = "fadeLayersOut",    enabled = true,  speed = 1.8, bezier = "quick" })

-- Fades y cambio de foco suave (incluye dim_inactive)
hl.animation({ leaf = "fadeIn",           enabled = true,  speed = 2.6, bezier = "easeOutQuint" })
hl.animation({ leaf = "fadeOut",          enabled = true,  speed = 2.0, bezier = "quick" })
hl.animation({ leaf = "fadeSwitch",       enabled = true,  speed = 2.5, bezier = "easeInOutCubic" })
hl.animation({ leaf = "fadeDim",          enabled = true,  speed = 3.0, bezier = "easeOutQuint" })

-- Workspaces con desplazamiento suave + scratchpad desplegable desde arriba
hl.animation({ leaf = "workspaces",       enabled = true,  speed = 3.4, bezier = "easeOutQuint",   style = "slidefade 15%" })
hl.animation({ leaf = "specialWorkspace", enabled = true,  speed = 3.2, bezier = "easeOutQuint",   style = "slidevert" })

-- Borde suave solo al cambiar foco; borderangle desactivado para evitar render continuo
hl.animation({ leaf = "border",           enabled = true,  speed = 3.5, bezier = "easeOutQuint" })
hl.animation({ leaf = "borderangle",      enabled = false })

---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"

-- --- Terminal (kitty) ---
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal), { desc = "Abrir terminal (kitty)" })
hl.bind(mainMod .. " + Q",      hl.dsp.exec_cmd(terminal), { desc = "Abrir terminal (kitty)" })

-- --- Kill active window ---
hl.bind(mainMod .. " + C",         hl.dsp.window.close(), { desc = "Cerrar ventana activa" })
hl.bind(mainMod .. " + SHIFT + Q", hl.dsp.window.close(), { desc = "Cerrar ventana activa" })

-- --- Application Launcher (Rofi) ---
hl.bind(mainMod .. " + D",     hl.dsp.exec_cmd(menu), { desc = "Lanzador de apps (Rofi)" })
hl.bind(mainMod .. " + R",     hl.dsp.exec_cmd(menu), { desc = "Lanzador de apps (Rofi)" })
hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd(menu), { desc = "Lanzador de apps (Rofi)" })

-- --- Core Applications ---
hl.bind(mainMod .. " + E", hl.dsp.exec_cmd(fileManager), { desc = "Gestor de archivos (Thunar)" })
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser),     { desc = "Navegador (Firefox)" })

-- --- Window state & Tiling ---
hl.bind(mainMod .. " + F",             hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" }), { desc = "Pantalla completa" })
hl.bind(mainMod .. " + M",             hl.dsp.window.fullscreen({ mode = "maximized",  action = "toggle" }), { desc = "Maximizar ventana" })
hl.bind(mainMod .. " + V",             hl.dsp.window.float({ action = "toggle" }),                           { desc = "Alternar flotante" })
hl.bind(mainMod .. " + SHIFT + Space", hl.dsp.window.float({ action = "toggle" }),                           { desc = "Alternar flotante" })
hl.bind(mainMod .. " + SHIFT + V",     hl.dsp.window.center(),                                               { desc = "Centrar ventana flotante" })
hl.bind(mainMod .. " + P",             hl.dsp.window.pseudo(),                                               { desc = "Pseudotile" })
hl.bind(mainMod .. " + J",             hl.dsp.layout("togglesplit"),                                         { desc = "Alternar división (dwindle)" })

-- --- Hyprland & Waybar controls ---
hl.bind(mainMod .. " + SHIFT + C", hl.dsp.reload_config(),                                   { desc = "Recargar configuración de Hyprland" })
hl.bind(mainMod .. " + SHIFT + R", hl.dsp.exec_cmd("killall waybar 2>/dev/null; waybar &"),  { desc = "Reiniciar Waybar" })
hl.bind(mainMod .. " + W",         hl.dsp.exec_cmd("pkill -SIGUSR1 waybar"),                 { desc = "Mostrar/Ocultar Waybar" })

-- --- Utilidades rápidas ---
hl.bind(mainMod .. " + ALT + T",         hl.dsp.exec_cmd("~/.config/hypr/scripts/theme-picker.sh"),                                            { desc = "Selector de temas" })
hl.bind(mainMod .. " + ALT + D",         hl.dsp.exec_cmd("~/.config/hypr/scripts/dev-launcher.sh"),                                            { desc = "Dev Hub (Proyectos, BDs y Cloud)" })
hl.bind(mainMod .. " + ALT + SHIFT + D", hl.dsp.exec_cmd("~/.config/hypr/scripts/dev-launcher.sh --db"),                                       { desc = "Dev Hub: Bases de datos" })
hl.bind(mainMod .. " + ALT + Z",         hl.dsp.exec_cmd("~/.config/hypr/scripts/zen-mode.sh"),                                                { desc = "Modo Zen / Enfoque" })
hl.bind(mainMod .. " + ALT + K",         hl.dsp.exec_cmd("~/.config/hypr/scripts/keybinds-help.sh"),                                           { desc = "Guía interactiva de atajos" })
hl.bind(mainMod .. " + slash",           hl.dsp.exec_cmd("~/.config/hypr/scripts/keybinds-help.sh"),                                           { desc = "Guía interactiva de atajos" })
hl.bind(mainMod .. " + ALT + P",         hl.dsp.exec_cmd("~/.config/waybar/scripts/pomodoro.sh toggle"),                                       { desc = "Pomodoro Iniciar/Pausar" })
hl.bind(mainMod .. " + ALT + V",         hl.dsp.exec_cmd('cliphist list | rofi -dmenu -i -p "Portapapeles" | cliphist decode | wl-copy'),      { desc = "Portapapeles" })
hl.bind(mainMod .. " + ALT + O",         hl.dsp.exec_cmd("~/.config/hypr/scripts/ocr.sh"),                                                     { desc = "OCR de pantalla" })
hl.bind(mainMod .. " + ALT + S",         hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshot-edit.sh"),                                         { desc = "Captura con editor" })
hl.bind(mainMod .. " + ALT + C",         hl.dsp.exec_cmd("~/.config/hypr/scripts/color-picker.sh"),                                            { desc = "Color UX (HEX + WCAG)" })
hl.bind(mainMod .. " + ALT + SHIFT + C", hl.dsp.exec_cmd("~/.config/hypr/scripts/color-picker.sh --menu"),                                     { desc = "Color UX menú formatos" })
hl.bind(mainMod .. " + ALT + Q",         hl.dsp.exec_cmd("~/.config/hypr/scripts/qr-scan.sh"),                                                 { desc = "Escanear QR" })
hl.bind(mainMod .. " + ALT + W",         hl.dsp.exec_cmd("~/.config/hypr/scripts/wallpaper-picker.sh"),                                        { desc = "Selector de wallpaper" })
hl.bind(mainMod .. " + F8",              hl.dsp.exec_cmd("~/.config/hypr/scripts/monitor-mode.sh"),                                            { desc = "Cambiar modo monitor" })
hl.bind(mainMod .. " + F9",              hl.dsp.exec_cmd("~/.config/hypr/scripts/night-light.sh"),                                             { desc = "Luz nocturna" })

-- --- Lock screen & Session exit ---
hl.bind(mainMod .. " + Escape",    hl.dsp.exec_cmd("hyprlock"), { desc = "Bloquear pantalla" })
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"), { desc = "Salir de Hyprland" })
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.exec_cmd("command -v hyprshutdown >/dev/null 2>&1 && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"), { desc = "Salir de Hyprland" })

-- --- Tabbed / Group Navigation ---
hl.bind(mainMod .. " + G",                hl.dsp.group.toggle(),                      { desc = "Agrupar/Desagrupar ventana" })
hl.bind(mainMod .. " + Tab",              hl.dsp.group.next(),                        { desc = "Siguiente pestaña del grupo" })
hl.bind(mainMod .. " + SHIFT + Tab",      hl.dsp.group.prev(),                        { desc = "Pestaña anterior del grupo" })
hl.bind(mainMod .. " + CONTROL + left",   hl.dsp.window.move({ into_group = "left" }),  { desc = "Mover al grupo (izquierda)" })
hl.bind(mainMod .. " + CONTROL + right",  hl.dsp.window.move({ into_group = "right" }), { desc = "Mover al grupo (derecha)" })
hl.bind(mainMod .. " + CONTROL + up",     hl.dsp.window.move({ into_group = "up" }),    { desc = "Mover al grupo (arriba)" })
hl.bind(mainMod .. " + CONTROL + down",   hl.dsp.window.move({ into_group = "down" }),  { desc = "Mover al grupo (abajo)" })

-- --- Window Focus Cycling (Alt + Tab) ---
hl.bind("ALT + Tab",         hl.dsp.window.cycle_next(),                 { desc = "Siguiente ventana" })
hl.bind("ALT + SHIFT + Tab", hl.dsp.window.cycle_next({ next = false }), { desc = "Ventana anterior" })

-- --- Focus Navigation (Arrow keys & Vim keys) ---
hl.bind(mainMod .. " + left",  hl.dsp.focus({ direction = "left" }),  { desc = "Enfocar izquierda" })
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }), { desc = "Enfocar derecha" })
hl.bind(mainMod .. " + up",    hl.dsp.focus({ direction = "up" }),    { desc = "Enfocar arriba" })
hl.bind(mainMod .. " + down",  hl.dsp.focus({ direction = "down" }),  { desc = "Enfocar abajo" })
hl.bind(mainMod .. " + H",     hl.dsp.focus({ direction = "left" }),  { desc = "Enfocar izquierda" })
hl.bind(mainMod .. " + L",     hl.dsp.focus({ direction = "right" }), { desc = "Enfocar derecha" })
hl.bind(mainMod .. " + K",     hl.dsp.focus({ direction = "up" }),    { desc = "Enfocar arriba" })

-- --- Move Window (Arrow keys & Vim keys) ---
hl.bind(mainMod .. " + SHIFT + left",  hl.dsp.window.move({ direction = "left" }),  { desc = "Mover ventana izquierda" })
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }), { desc = "Mover ventana derecha" })
hl.bind(mainMod .. " + SHIFT + up",    hl.dsp.window.move({ direction = "up" }),    { desc = "Mover ventana arriba" })
hl.bind(mainMod .. " + SHIFT + down",  hl.dsp.window.move({ direction = "down" }),  { desc = "Mover ventana abajo" })
hl.bind(mainMod .. " + SHIFT + H",     hl.dsp.window.move({ direction = "left" }),  { desc = "Mover ventana izquierda" })
hl.bind(mainMod .. " + SHIFT + L",     hl.dsp.window.move({ direction = "right" }), { desc = "Mover ventana derecha" })
hl.bind(mainMod .. " + SHIFT + K",     hl.dsp.window.move({ direction = "up" }),    { desc = "Mover ventana arriba" })
hl.bind(mainMod .. " + SHIFT + J",     hl.dsp.window.move({ direction = "down" }),  { desc = "Mover ventana abajo" })

-- --- Resize Window (Ctrl + Arrows & Ctrl + Vim keys) ---
hl.bind(mainMod .. " + CONTROL + left",  hl.dsp.window.resize({ x = -20, y = 0,   relative = true }), { repeating = true, desc = "Redimensionar izquierda" })
hl.bind(mainMod .. " + CONTROL + right", hl.dsp.window.resize({ x = 20,  y = 0,   relative = true }), { repeating = true, desc = "Redimensionar derecha" })
hl.bind(mainMod .. " + CONTROL + up",    hl.dsp.window.resize({ x = 0,   y = -20, relative = true }), { repeating = true, desc = "Redimensionar arriba" })
hl.bind(mainMod .. " + CONTROL + down",  hl.dsp.window.resize({ x = 0,   y = 20,  relative = true }), { repeating = true, desc = "Redimensionar abajo" })
hl.bind(mainMod .. " + CONTROL + H",     hl.dsp.window.resize({ x = -20, y = 0,   relative = true }), { repeating = true, desc = "Redimensionar izquierda" })
hl.bind(mainMod .. " + CONTROL + L",     hl.dsp.window.resize({ x = 20,  y = 0,   relative = true }), { repeating = true, desc = "Redimensionar derecha" })
hl.bind(mainMod .. " + CONTROL + K",     hl.dsp.window.resize({ x = 0,   y = -20, relative = true }), { repeating = true, desc = "Redimensionar arriba" })
hl.bind(mainMod .. " + CONTROL + J",     hl.dsp.window.resize({ x = 0,   y = 20,  relative = true }), { repeating = true, desc = "Redimensionar abajo" })

-- --- Switch & Move Workspaces (1-10) ---
for i = 1, 10 do
    local key = tostring(i % 10) -- 10 maps to key 0
    hl.bind(mainMod .. " + " .. key,         hl.dsp.focus({ workspace = i }),       { desc = "Ir al workspace " .. i })
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }), { desc = "Mover ventana al workspace " .. i })
end

-- --- Special Workspace (Scratchpad) ---
hl.bind(mainMod .. " + S",             hl.dsp.workspace.toggle_special("magic"),                 { desc = "Scratchpad general" })
hl.bind(mainMod .. " + minus",         hl.dsp.workspace.toggle_special("magic"),                 { desc = "Scratchpad general" })
hl.bind(mainMod .. " + SHIFT + minus", hl.dsp.window.move({ workspace = "special:magic" }),      { desc = "Enviar ventana al scratchpad" })
hl.bind(mainMod .. " + ALT + N",       hl.dsp.exec_cmd("~/.config/hypr/scripts/scratchpad.sh notes"),   { desc = "Scratchpad Notas rápidas (Neovim)" })
hl.bind(mainMod .. " + ALT + B",       hl.dsp.exec_cmd("~/.config/hypr/scripts/scratchpad.sh monitor"), { desc = "Scratchpad Monitor sistema (btop)" })
hl.bind(mainMod .. " + ALT + M",       hl.dsp.exec_cmd("~/.config/hypr/scripts/scratchpad.sh music"),   { desc = "Scratchpad Música (ncspot/Spotify)" })
hl.bind(mainMod .. " + ALT + E",       hl.dsp.exec_cmd("~/.config/hypr/scripts/scratchpad.sh files"),   { desc = "Scratchpad Archivos (yazi/thunar)" })

-- --- Workspace Mouse Scrolling ---
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }), { desc = "Siguiente workspace (rueda)" })
hl.bind(mainMod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }), { desc = "Workspace anterior (rueda)" })

-- --- Mouse Dragging & Resizing ---
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true, desc = "Arrastrar ventana" })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true, desc = "Redimensionar ventana" })

-- --- Multimedia Keys (Volume & Brightness) ---
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd("~/.config/hypr/scripts/volume up"),                      { locked = true, repeating = true, desc = "Subir volumen" })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd("~/.config/hypr/scripts/volume down"),                    { locked = true, repeating = true, desc = "Bajar volumen" })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd("~/.config/hypr/scripts/volume mute"),                    { locked = true, repeating = true, desc = "Silenciar audio" })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"),          { locked = true, repeating = true, desc = "Silenciar micrófono" })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd("~/.config/hypr/scripts/brightness up"),                  { locked = true, repeating = true, desc = "Subir brillo" })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("~/.config/hypr/scripts/brightness down"),                { locked = true, repeating = true, desc = "Bajar brillo" })

-- --- Media Playback Control ---
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true, desc = "Siguiente pista" })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, desc = "Pausar/Reanudar" })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true, desc = "Pausar/Reanudar" })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true, desc = "Pista anterior" })

-- --- Screenshots ---
hl.bind("Print",                  hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshots.sh"), { locked = true, desc = "Captura de pantalla" })
hl.bind(mainMod .. " + Print",    hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshots.sh"), { locked = true, desc = "Captura de pantalla" })
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("~/.config/hypr/scripts/screenshots.sh"), { desc = "Captura de pantalla" })
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd('sh -c \'area=$(slurp) && grim -g "$area" - | wl-copy && notify-send -i camera-photo "Screenshot" "Copied to clipboard"\''), { desc = "Captura de área al portapapeles" })

----------------------
---- WINDOW RULES ----
----------------------

hl.window_rule({
    name      = "no-shadow-tiled",
    match     = { float = false },
    no_shadow = true,
})

hl.window_rule({
    name           = "suppress-maximize-events",
    match          = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },
    no_focus = true,
})

hl.window_rule({
    name   = "rofi-floating",
    match  = { class = "^(rofi|Rofi)$" },
    float  = true,
    center = true,
})

hl.window_rule({
    name  = "float-pavucontrol",
    match = { class = "(org.pulseaudio.pavucontrol|pavucontrol)" },
    float = true,
})

hl.window_rule({
    name  = "float-nm-editor",
    match = { class = "nm-connection-editor" },
    float = true,
})

hl.window_rule({
    name  = "float-blueman",
    match = { class = "blueman-manager" },
    float = true,
})

hl.window_rule({
    name  = "float-file-pickers",
    match = { title = "(Open File|Save File|Abrir archivo|Guardar archivo)" },
    float = true,
})

---------------------
---- LAYER RULES ----
---------------------

hl.layer_rule({
    name         = "waybar-blur",
    match        = { namespace = "waybar" },
    blur         = true,
    ignore_alpha = 0.5,
})

hl.layer_rule({
    name         = "rofi-blur",
    match        = { namespace = "rofi" },
    blur         = true,
    ignore_alpha = 0.5,
})
