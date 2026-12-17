# =============================================================================
# dev-profile.zsh — Perfil Zsh modular para Fullstack, UX y Cloud Computing
# Gestionado en ~/dotfiles/zsh/dev-profile.zsh
# =============================================================================

# --- Editor y entorno ---
export EDITOR="nvim"
export VISUAL="nvim"
export PAGER="less -R"

# --- Historial inteligente (compartido y sin duplicados) ---
HISTSIZE=20000
SAVEHIST=20000
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_ALL_DUPS
setopt HIST_IGNORE_SPACE
setopt HIST_SAVE_NO_DUPS
setopt SHARE_HISTORY

# --- Lazy-load de NVM (ahorra ~400 ms en cada apertura de Kitty) ---
export NVM_DIR="$HOME/.nvm"
if [ -d "$NVM_DIR/versions/node" ]; then
    # Añadir la versión por defecto de Node directo al PATH sin cargar nvm.sh
    _nvm_default_alias=""
    if [ -f "$NVM_DIR/alias/default" ]; then
        _nvm_default_alias="$(<"$NVM_DIR/alias/default")"
    fi
    _nvm_node_bin=""
    if [ -n "$_nvm_default_alias" ]; then
        _nvm_match=( "$NVM_DIR/versions/node/v${_nvm_default_alias#v}"*/bin(NOn[1]) )
        _nvm_node_bin="${_nvm_match[1]:-}"
    fi
    if [ -z "$_nvm_node_bin" ]; then
        _nvm_match=( "$NVM_DIR/versions/node"/v*/bin(NOn[1]) )
        _nvm_node_bin="${_nvm_match[1]:-}"
    fi
    [ -n "$_nvm_node_bin" ] && export PATH="$_nvm_node_bin:$PATH"
    unset _nvm_default_alias _nvm_node_bin _nvm_match
fi

nvm() {
    unset -f nvm
    [ -s "$NVM_DIR/nvm.sh" ] && source "$NVM_DIR/nvm.sh"
    [ -s "$NVM_DIR/bash_completion" ] && source "$NVM_DIR/bash_completion"
    nvm "$@"
}

# --- Plugins de Zsh (se activan automáticamente si están instalados) ---
for _p in \
    "/usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh" \
    "$HOME/.oh-my-zsh/custom/plugins/zsh-autosuggestions/zsh-autosuggestions.zsh"; do
    if [ -r "$_p" ]; then
        source "$_p"
        break
    fi
done

for _p in \
    "/usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh" \
    "$HOME/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"; do
    if [ -r "$_p" ]; then
        source "$_p"
        break
    fi
done
unset _p

# --- Herramientas modernas de terminal ya instaladas ---
if command -v eza >/dev/null 2>&1; then
    alias ls="eza --icons --group-directories-first"
    alias ll="eza -lh --icons --git --group-directories-first"
    alias la="eza -lah --icons --git --group-directories-first"
    alias lt="eza --tree --level=2 --icons --ignore-glob='node_modules|.git|dist|.next'"
fi

if command -v bat >/dev/null 2>&1; then
    alias b="bat --style=numbers,changes"
    alias catp="bat --paging=never --style=plain"
fi

if command -v zoxide >/dev/null 2>&1; then
    eval "$(zoxide init zsh)"
fi

if command -v fzf >/dev/null 2>&1; then
    [ -r /usr/share/fzf/shell/key-bindings.zsh ] && source /usr/share/fzf/shell/key-bindings.zsh
fi

# --- Navegación y dotfiles ---
alias proj="cd $HOME/Proyects"
alias dots="cd $HOME/dotfiles"
alias zshrc="nvim $HOME/dotfiles/zsh/dev-profile.zsh"
alias reload="source $HOME/.zshrc"
alias sysinfo="fastfetch"

# Cambiar tema del escritorio desde la terminal: theme tokyo-night
theme() {
    if [ -z "${1:-}" ]; then
        echo "Temas disponibles:"
        bash "$HOME/dotfiles/themes/apply-theme.sh" --list | sed 's/^/  - /'
        echo "Uso: theme <nombre>"
    else
        bash "$HOME/dotfiles/themes/apply-theme.sh" "$1"
    fi
}

# --- Fullstack (Git, Node/PNPM, Puertos) ---
alias lg="lazygit"
alias gs="git status -sb"
alias gl="git log --oneline --graph --decorate -15"
alias gd="git diff"
alias pn="pnpm"
alias pnd="pnpm dev"
alias pnb="pnpm build"
alias ports="ss -tulpn"

mkcd() {
    mkdir -p "$1" && cd "$1"
}

# Liberar un puerto bloqueado (ej: killport 3000)
killport() {
    if [ -z "${1:-}" ]; then
        echo "Uso: killport <puerto>"
        return 1
    fi
    local pids
    pids="$(ss -tlnp "sport = :$1" 2>/dev/null | grep -oE 'pid=[0-9]+' | cut -d= -f2 | sort -u)"
    if [ -z "$pids" ]; then
        echo "No hay procesos escuchando en el puerto $1"
        return 0
    fi
    echo "Cerrando PID(s) en puerto $1: $pids"
    kill $pids
}

# Crear/adjuntar workspace Fullstack en Tmux para el directorio actual
devmux() {
    local name="${1:-$(basename "$PWD")}"
    name="$(printf '%s' "$name" | tr -cs 'A-Za-z0-9_-' '_')"
    if ! tmux has-session -t "$name" 2>/dev/null; then
        tmux new-session -d -s "$name" -c "$PWD" -n editor
        tmux new-window -t "$name:2" -c "$PWD" -n dev
        tmux split-window -h -t "$name:2" -c "$PWD"
        tmux new-window -t "$name:3" -c "$PWD" -n git
        tmux select-window -t "$name:1"
    fi
    tmux attach -t "$name"
}

# --- Cloud Computing & Contenedores ---
alias dk="docker"
alias dps="docker ps --format 'table {{.Names}}\t{{.Status}}\t{{.Ports}}'"
alias dpa="docker ps -a --format 'table {{.Names}}\t{{.Image}}\t{{.Status}}'"
alias dcu="docker compose up -d"
alias dcd="docker compose down"
alias dcl="docker compose logs -f --tail=100"
alias dcb="docker compose up -d --build"
alias dprune="docker system prune -f"
alias k="kubectl"
alias tf="terraform"
