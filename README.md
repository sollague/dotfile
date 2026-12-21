# dotfiles — Fedora + Hyprland

Configuración personal y modular para **Fedora Linux** con **Hyprland (Wayland)**, diseñada para ser ligera (optimizada para portátil Intel HD / 8 GB RAM / `1366x768` + monitor externo) y coherente visualmente mediante un **sistema centralizado de temas (Design Tokens)**.

---

## Qué incluye y qué hace

### Motor de temas (`themes/`)
Un único script ([`themes/apply-theme.sh`](themes/apply-theme.sh)) lee una paleta `.env` y sincroniza automáticamente los colores y estilos en caliente para todo el entorno:

- **Paletas incluidas**: `midnight-purple` (por defecto), `catppuccin-mocha`, `tokyo-night`, `rose-pine`, `nord-frost` y `gruvbox-material`.
- **Aplicaciones sincronizadas**: Hyprland, Hyprlock, Waybar, Kitty, Rofi (y Power Menu), Dunst, Tmux, Neovim (`base46`), Fastfetch, Btop y acentos GTK3/GTK4.

### Componentes del repositorio

| Carpeta / Script | Qué contiene y para qué sirve |
| :--- | :--- |
| **`hypr/`** | Configuración de **Hyprland 0.57+ (Lua)** (`hyprland.lua` + `colors.lua`), bloqueo **Hyprlock** (con batería dual ThinkPad, música vía `playerctl` e indicador de `CapsLock`), inactividad **Hypridle** y scripts de productividad (`theme-picker`, `dev-launcher`, `zen-mode`, `keybinds-help`, `scratchpad`, `color-picker` con contraste WCAG AA/AAA, `ocr`, `qr-scan`, `screenshot-edit`, `wallpaper-picker`, `monitor-mode`, `night-light`, `battery-notify`). |
| **`themes/`** | Motor de temas (`apply-theme.sh`), estado activo (`current`) y paletas (`palettes/*.env`). |
| **`waybar/`** | Barra superior modular con módulos de workspaces, Pomodoro, indicador de bases de datos activas (`db-status.sh`), batería de dispositivos Bluetooth (`bt-battery.sh`), música (`mediaplayer.py`), clima (`weather.py`), Wi-Fi, Bluetooth y menú de apagado en Rofi. |
| **`rofi/`** | Lanzador de aplicaciones y menús interactivos con temas intercambiables (`modern`, `omori`, `eink`, `iggy`). |
| **`kitty/`** | Emulador de terminal ligero con paleta sincronizada y recarga en vivo (`SIGUSR1`). |
| **`nvim/`** | Configuración de **Neovim** basada en **NvChad v2.5 + Lazy.nvim** con LSP (`rust_analyzer`, `clangd`, `pyright`, `ts_ls`, `html`, `cssls`), depuración DAP (`debugpy`, `codelldb`), Git (`diffview.nvim`), proyectos (`project.nvim`) e integración IA. |
| **`tmux/`** | Multiplexor de terminal con prefijo `Ctrl + a`, navegación Vim, portapapeles Wayland (`wl-copy`) y barra sincronizada con el tema. |
| **`zsh/`** | Perfil modular (`dev-profile.zsh`) con *lazy-load* de NVM, `ssh-agent` persistente (`ssh-unlock`), atajos de bases de datos (`dbstart`/`dbstop`/`dbstatus`/`dbmenu`), historial compartido y alias modernos (`eza`, `bat`, `zoxide`, `fzf`, Docker, Git, Cloud). |
| **`dunst/`** | Notificaciones minimalistas generadas desde la paleta activa. |
| **`fastfetch/`** | Configuración compacta de `fastfetch` pensada para pantallas `1366x768`, con colores dinámicos. |
| **`btop/`** | Tema sincronizado (`dotfiles.theme`) y configuración ligera para `btop`. |
| **`gtk/`** | Acentos GTK3/GTK4 compatibles con temas oscuros (`Adwaita-dark`). |
| **`sddm/`** | Tema `midnight-purple` para el gestor de inicio de sesión SDDM y script `apply-system-theme.sh`. |
| **`install.sh`** | Genera los archivos del tema activo y crea los *symlinks* hacia `~/.config/` y `~/.tmux.conf` (respaldando cualquier carpeta existente en `.bak`). |
| **`setup-theme-and-fonts.sh`** | Instala fuentes Nerd Fonts y ajustes base de apariencia. |
| **`setup-dev-cloud.sh`** | Instala herramientas opcionales de desarrollo y Cloud (`fzf`, plugins de Zsh, `jq`, `awscli2`, `kubectl`, etc.). |
| **`setup-dev-polkit.sh`** | Instala (o revierte con `--uninstall`) una regla local de Polkit para iniciar/detener BDs locales y Docker sin pedir contraseña cada vez. |
| **`setup-rice-extras.sh`** | Instala utilidades ligeras opcionales para personalización (`btop`, `cava`, `swaync`, `swww`). |
| **`apply-opt.sh`** | Aplica optimizaciones de sistema para portátil Intel HD 620 / 8 GB RAM (ZRAM `sysctl`, flags `i915` y utilidades OCR/QR/Polkit). |

---

## Instalación

```bash
git clone git@github.com:sollague/dotfile.git ~/dotfiles
cd ~/dotfiles
bash install.sh
```

Si ya estás dentro de una sesión de Hyprland, recarga los cambios con:

```bash
hyprctl reload && pkill -SIGUSR2 waybar
```

### Scripts opcionales

```bash
# Herramientas Fullstack / Cloud (fzf, plugins Zsh, jq, etc.)
sudo bash ~/dotfiles/setup-dev-cloud.sh

# Regla local Polkit para iniciar/detener BDs y Docker sin contraseña
sudo bash ~/dotfiles/setup-dev-polkit.sh

# Extras de personalización (btop, cava, swaync, swww)
sudo bash ~/dotfiles/setup-rice-extras.sh

# Optimizaciones ZRAM + Intel HD 620 + OCR/QR/Polkit
sudo bash ~/dotfiles/apply-opt.sh
```

---

## Crear tu propia paleta de temas

1. Duplica una paleta existente:
   ```bash
   cp ~/dotfiles/themes/palettes/midnight-purple.env ~/dotfiles/themes/palettes/mi-tema.env
   ```
2. Edita los colores hexadecimales (`BG`, `SURFACE`, `FG`, `ACCENT`, `URGENT`, etc.).
3. Aplícala al instante con `SUPER + ALT + T` o desde la terminal:
   ```bash
   bash ~/dotfiles/themes/apply-theme.sh mi-tema
   ```

---

## Keymaps

### Hyprland

#### Aplicaciones y sistema

| Atajo | Acción |
| :--- | :--- |
| `SUPER + Enter` / `SUPER + Q` | Abrir terminal (`kitty`) |
| `SUPER + D` / `SUPER + R` / `SUPER + Space` | Lanzador de aplicaciones (`rofi`) |
| `SUPER + E` | Gestor de archivos (`thunar`) |
| `SUPER + B` | Navegador (`firefox`) |
| `SUPER + C` / `SUPER + SHIFT + Q` | Cerrar ventana activa |
| `SUPER + Escape` | Bloquear pantalla (`hyprlock`) |
| `SUPER + SHIFT + C` | Recargar configuración de Hyprland |
| `SUPER + SHIFT + R` | Reiniciar Waybar |
| `SUPER + W` | Mostrar / ocultar Waybar |
| `SUPER + SHIFT + M` / `SUPER + SHIFT + E` | Cerrar sesión de Hyprland |

#### Productividad, temas y utilidades

| Atajo | Acción |
| :--- | :--- |
| `SUPER + ALT + T` | Selector visual de temas (paletas + Rofi Moderno/OMORI) |
| `SUPER + ALT + D` | **Dev Hub**: proyectos, bases de datos y herramientas cloud |
| `SUPER + ALT + SHIFT + D` | **Dev Hub (Bases de datos)**: iniciar/detener servicios, consola CLI y logs |
| `SUPER + ALT + Z` | **Modo Zen**: ocultar barra, gaps y blur |
| `SUPER + /` / `SUPER + ALT + K` | Buscador interactivo de atajos en Rofi |
| `SUPER + ALT + P` | Temporizador Pomodoro en Waybar (iniciar/pausar) |
| `SUPER + ALT + V` | Historial del portapapeles (`cliphist` + Rofi) |
| `SUPER + ALT + C` | Selector de color UX (copia HEX + muestra RGB, HSL y WCAG AA/AAA) |
| `SUPER + ALT + SHIFT + C` | Menú de formatos de color (HEX / RGB / HSL / CSS) |
| `SUPER + ALT + O` | OCR de texto en pantalla |
| `SUPER + ALT + Q` | Escanear código QR desde pantalla |
| `SUPER + ALT + S` | Captura de pantalla con editor (`swappy`) |
| `SUPER + ALT + W` | Selector de wallpaper |
| `SUPER + F8` | Cambiar modo de monitor |
| `SUPER + F9` | Activar / desactivar luz nocturna |

#### Scratchpads (Special Workspaces)

| Atajo | Acción |
| :--- | :--- |
| `SUPER + S` / `SUPER + -` | Abrir / ocultar scratchpad general (`special:magic`) |
| `SUPER + SHIFT + -` | Enviar ventana activa al scratchpad general |
| `SUPER + ALT + N` | Scratchpad **Notas rápidas** (`~/Notas/quick-notes.md` en Neovim) |
| `SUPER + ALT + B` | Scratchpad **Monitor del sistema** (`btop` / `htop` / `top`) |
| `SUPER + ALT + M` | Scratchpad **Música** (`ncspot` / Spotify) |
| `SUPER + ALT + E` | Scratchpad **Archivos** (`yazi` / Thunar) |

#### Ventanas, grupos y workspaces

| Atajo | Acción |
| :--- | :--- |
| `SUPER + F` | Pantalla completa real |
| `SUPER + M` | Maximizar ventana (mantiene barra) |
| `SUPER + V` / `SUPER + SHIFT + Space` | Alternar ventana flotante |
| `SUPER + SHIFT + V` | Centrar ventana flotante |
| `SUPER + P` | Alternar *pseudotile* |
| `SUPER + J` | Alternar división horizontal / vertical |
| `SUPER + G` | Agrupar ventana en pestañas |
| `SUPER + Tab` / `SUPER + SHIFT + Tab` | Siguiente / anterior ventana del grupo |
| `SUPER + CTRL + Flechas` | Mover ventana dentro de un grupo |
| `ALT + Tab` / `ALT + SHIFT + Tab` | Ciclar foco entre ventanas |
| `SUPER + Flechas` / `SUPER + H/K/L` | Mover foco |
| `SUPER + SHIFT + Flechas` / `H/J/K/L` | Mover ventana |
| `SUPER + CTRL + Flechas` / `H/J/K/L` | Redimensionar ventana |
| `SUPER + 1..0` | Cambiar a workspace `1..10` |
| `SUPER + SHIFT + 1..0` | Mover ventana activa a workspace `1..10` |
| `SUPER + Rueda del ratón` | Cambiar de workspace |
| `SUPER + Clic izquierdo / derecho` | Arrastrar / redimensionar ventana |

#### Capturas y multimedia

| Atajo | Acción |
| :--- | :--- |
| `Print` / `SUPER + Print` / `SUPER + SHIFT + S` | Captura de pantalla (`screenshots.sh`) |
| `SUPER + SHIFT + P` | Captura de área directa al portapapeles |
| `XF86AudioRaiseVolume` / `LowerVolume` / `Mute` | Control de volumen |
| `XF86AudioMicMute` | Silenciar micrófono |
| `XF86MonBrightnessUp` / `Down` | Control de brillo |
| `XF86AudioPlay` / `Pause` / `Next` / `Prev` | Control multimedia (`playerctl`) |

---

### Tmux (Prefijo: `Ctrl + a`)

| Atajo | Acción |
| :--- | :--- |
| `Ctrl + a` luego `\|` | Dividir panel verticalmente (conserva directorio) |
| `Ctrl + a` luego `-` | Dividir panel horizontalmente (conserva directorio) |
| `Ctrl + a` luego `c` | Nueva ventana (conserva directorio) |
| `Ctrl + a` luego `h / j / k / l` | Moverse entre paneles |
| `Ctrl + a` luego `H / J / K / L` | Redimensionar paneles |
| `Ctrl + a` luego `r` | Recargar `~/.tmux.conf` |
| En modo copia: `v` / `y` | Seleccionar / copiar al portapapeles Wayland (`wl-copy`) |

---

### Neovim (NvChad — Leader: `Space`)

| Atajo | Modo | Acción |
| :--- | :---: | :--- |
| `;` | Normal | Entrar a modo comando (`:`) |
| `jk` | Insert | Salir a modo Normal (`<ESC>`) |
| `<leader>fp` | Normal | Buscar y abrir proyecto (`Telescope projects`) |
| `<leader>gd` | Normal | Abrir vista de cambios Git (`DiffviewOpen`) |
| `<leader>gh` | Normal | Historial Git de la rama (`DiffviewFileHistory`) |
| `<leader>gD` | Normal | Historial Git del archivo actual |
| `<leader>gc` | Normal | Cerrar Diffview (`DiffviewClose`) |
| `F5` / `<leader>dc` | Normal | DAP: Continuar / iniciar depuración |
| `F10` / `<leader>do` | Normal | DAP: Step over |
| `F11` / `<leader>di` | Normal | DAP: Step into |
| `F12` / `<leader>dO` | Normal | DAP: Step out |
| `<leader>db` / `<leader>dB` | Normal | DAP: Breakpoint / Breakpoint condicional |
| `<leader>du` | Normal | DAP: Mostrar / ocultar interfaz (`dapui`) |
| `<leader>dr` / `<leader>dl` / `<leader>dt` | Normal | DAP: REPL / Ejecutar último / Terminar |

*(Los atajos propios de NvChad —Telescope, NvimTree, buffers, terminal flotante, LSP— se mantienen activos por defecto).*
