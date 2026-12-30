#!/usr/bin/env bash
# Instalador guiado do Modernizer Terminal. Pode ser executado de novo.
set -Euo pipefail

VERSION=1.3.0
REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
STAMP="$(date +%Y%m%d-%H%M%S)"
BACKUP="$HOME/.modernizer-terminal-backup/$STAMP"
ORIGINAL="$HOME/.modernizer-terminal-backup/original"
BIN="$HOME/.local/bin"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
KITTY_CFG="${XDG_CONFIG_HOME:-$HOME/.config}/kitty"
LOG="${XDG_CACHE_HOME:-$HOME/.cache}/modernizer-terminal/install.log"
ARCH="$(uname -m)"
# pacote:prefixo do arquivo:família
FONTS=(
  "JetBrainsMono:JetBrainsMono:JetBrainsMono Nerd Font Mono"
  "FiraCode:FiraCode:FiraCode Nerd Font Mono"
  "CascadiaCode:CaskaydiaCove:CaskaydiaCove Nerd Font Mono"
  "Iosevka:Iosevka:Iosevka Nerd Font Mono"
  "VictorMono:VictorMono:VictorMono Nerd Font Mono"
  "Monaspace:MonaspiceNe:MonaspiceNe Nerd Font Mono"
)
SYMBOLS="NerdFontsSymbolsOnly:Symbols:Symbols Nerd Font"
export PATH="$BIN:$PATH"

# ---------------------------------------------------------------- interface
if [ -t 1 ]; then
  B=$'\033[1m' D=$'\033[2m' G=$'\033[32m' Y=$'\033[33m' R=$'\033[31m' P=$'\033[35m' N=$'\033[0m'
else
  B='' D='' G='' Y='' R='' P='' N=''
fi

STEP=0 TOTAL=0
step() { STEP=$((STEP + 1)); printf '\n%s%s[%d/%d] %s%s\n' "$B" "$P" "$STEP" "$TOTAL" "$*" "$N"; }
ok()   { printf '  %s✔%s %s\n' "$G" "$N" "$*"; }
info() { printf '  %s\n' "$*"; }
warn() { printf '  %s!%s %s\n' "$Y" "$N" "$*"; }
die()  { printf '\n%s✖ %s%s\n' "$R" "$1" "$N" >&2; shift; [ $# -eq 0 ] || printf '  %s\n' "$@" >&2; exit 1; }
has()  { command -v "$1" >/dev/null 2>&1; }

# Pendências mostradas no final, cada uma com a instrução para resolver.
TODO=()
todo() { TODO+=("$1"$'\n'"$2"); }

# ask "pergunta" s|n  → verdadeiro se a resposta for sim.
ask() {
  local q=$1 def=$2 hint ans
  [ "$INTERACTIVE" = 1 ] || { [ "$def" = s ]; return; }
  if [ "$def" = s ]; then hint="[S/n]"; else hint="[s/N]"; fi
  while true; do
    read -r -p "  $B$q$N $hint " ans || die "Instalação cancelada."
    case "${ans:-$def}" in
      [sSyY]*) return 0 ;;
      [nN]*) return 1 ;;
      *) info "Responda s para sim ou n para não." ;;
    esac
  done
}

# run "descrição" comando...  → executa guardando a saída no log.
run() {
  local msg=$1; shift
  [ -t 1 ] && printf '  … %s' "$msg"
  printf '\n### %s\n' "$msg" >>"$LOG"
  if "$@" >>"$LOG" 2>&1 </dev/null; then
    [ -t 1 ] && printf '\r\033[K'
    ok "$msg"
  else
    [ -t 1 ] && printf '\r\033[K'
    printf '  %s✖%s %s\n' "$R" "$N" "$msg"
    sed -n "/^### $msg\$/,\$p" "$LOG" | sed '1d;/^$/d' | tail -n 4 | sed "s/^/      $D/; s/\$/$N/"
    return 1
  fi
}

usage() {
  cat <<'EOF'
Uso: ./install.sh [opções] [zsh] [tmux] [kitty]

Sem argumentos, o instalador explica cada passo e pergunta o que instalar.

  -y, --yes         aceita as respostas padrão, sem perguntar
                    (obrigatório fora de um terminal interativo)
  --skip-packages   não instala pacotes do sistema (não usa sudo)
  -V, --version     mostra a versão do instalador
  -h, --help        mostra esta ajuda

Rode como seu usuário comum, sem sudo. A senha é pedida quando for preciso.
EOF
}

ASSUME_YES=0 SKIP_PACKAGES=0 MODULES=()
for arg in "$@"; do
  case "$arg" in
    zsh|tmux|kitty) MODULES+=("$arg") ;;
    -y|--yes) ASSUME_YES=1 ;;
    --skip-packages) SKIP_PACKAGES=1 ;;
    -V|--version) echo "Modernizer Terminal $VERSION"; exit 0 ;;
    -h|--help) usage; exit 0 ;;
    *) usage >&2; die "Opção desconhecida: $arg" ;;
  esac
done
INTERACTIVE=0
[ "$ASSUME_YES" = 0 ] && [ -t 0 ] && [ -t 1 ] && INTERACTIVE=1
if [ "$(id -u)" = 0 ] && [ -n "${SUDO_USER:-}" ] && [ "$SUDO_USER" != root ]; then
  die "Não rode este instalador com sudo." "Com sudo, tudo seria configurado para o administrador, e não para você." \
    "Rode sem sudo: ./install.sh $*" "Se eu precisar da sua senha, peço durante a instalação."
fi
[ "$ASSUME_YES" = 1 ] || [ "$INTERACTIVE" = 1 ] \
  || die "Não encontrei um terminal interativo para pedir sua confirmação." "Nada foi alterado. Para instalar aceitando as respostas padrão, rode:" "./install.sh --yes $*"
wants() { case " ${MODULES[*]-} " in *" $1 "*) return 0 ;; *) return 1 ;; esac; }

# ---------------------------------------------------------------- sistema
case "$(uname -s)" in
  Linux) ;;
  Darwin) die "Este instalador funciona apenas no Linux." "No macOS, copie manualmente os arquivos das pastas zsh/, tmux/ e kitty/." ;;
  *) die "Este instalador funciona apenas no Linux." "No Windows, instale o WSL com 'wsl --install' no PowerShell e rode o instalador dentro do Ubuntu." ;;
esac

DISTRO=Linux
# shellcheck disable=SC1091
[ -r /etc/os-release ] && DISTRO="$(. /etc/os-release; echo "${PRETTY_NAME:-Linux}")"
WSL=0
grep -qi microsoft /proc/version 2>/dev/null && WSL=1
GUI=0
[ -n "${DISPLAY:-}${WAYLAND_DISPLAY:-}" ] && [ -z "${SSH_CONNECTION:-}" ] && GUI=1
USER_NAME="$(id -un)"

PM="" PM_CMD=""
if has apt-get; then PM=apt; PM_CMD="sudo apt install"
elif has dnf; then PM=dnf; PM_CMD="sudo dnf install"
elif has pacman; then PM=pacman; PM_CMD="sudo pacman -S"
fi
[ "$(id -u)" = 0 ] && PM_CMD="${PM_CMD#sudo }"

# pkg <nome genérico> → nome do pacote nesta distribuição (vazio se não houver).
pkg() {
  case "$PM:$1" in
    apt:fd) echo fd-find ;;
    apt:xz) echo xz-utils ;;
    apt:chsh) echo passwd ;;
    apt:cnf) echo command-not-found ;;
    apt:gl) echo "libgl1 libegl1 libxrandr2 libxinerama1 libxcursor1 libxi6 libxkbcommon-x11-0 libdbus-1-3" ;;
    dnf:procps) echo procps-ng ;;
    dnf:chsh) echo util-linux-user ;;
    dnf:cnf) echo "" ;;
    dnf:gl) echo "mesa-libGL mesa-libEGL libXrandr libXinerama libXcursor libXi libxkbcommon-x11 dbus-libs" ;;
    pacman:procps) echo procps-ng ;;
    pacman:python3) echo python ;;
    pacman:chsh) echo util-linux ;;
    pacman:cnf) echo "" ;;
    pacman:gl) echo "libglvnd libxrandr libxinerama libxcursor libxi libxkbcommon-x11 dbus" ;;
    *) echo "$1" ;;
  esac
}

# how <pacote> <url> → instrução para instalar manualmente.
how() {
  local p; p="$(pkg "$1")"
  # Em distros antigas esses pacotes não existem ou vêm desatualizados.
  case "$1" in fzf|eza|zoxide|tldr|yazi|btop) p="" ;; esac
  if [ -n "$PM" ] && [ -n "$p" ]; then echo "Rode: $PM_CMD $p"
  else echo "Veja como instalar em: $2"; fi
}

as_root() { if [ "$(id -u)" = 0 ]; then "$@"; else sudo "$@"; fi; }

# ---------------------------------------------------------------- boas-vindas
cat <<EOF

${B}${P}Modernizer Terminal $VERSION${N}
Deixe seu terminal mais bonito e prático. Eu cuido da instalação.

  Sistema: $DISTRO ($ARCH)
EOF

if [ ${#MODULES[@]} -eq 0 ]; then
  MODULES=(zsh tmux)
  # No WSL o terminal recomendado é o Windows Terminal.
  [ "$GUI" = 1 ] && [ "$WSL" = 0 ] && MODULES+=(kitty)

  cat <<EOF

  ${B}zsh${N}    shell com sugestões, cores e busca rápida
  ${B}tmux${N}   abas, tela dividida e paleta de comandos
  ${B}kitty${N}  aplicativo de terminal com o tema Dracula

EOF
  info "Vou instalar: $B${MODULES[*]}$N"
  [ "$WSL" = 1 ] && info "${D}No WSL, o kitty fica de fora: use o Windows Terminal.${N}"
  [ "$GUI" = 0 ] && [ "$WSL" = 0 ] && info "${D}Não encontrei interface gráfica, então o kitty fica de fora.${N}"

  if ! ask "Instalar esses itens?" s; then
    MODULES=()
    ask "Instalar o zsh?" s && MODULES+=(zsh)
    ask "Instalar o tmux?" s && MODULES+=(tmux)
    if [ "$GUI" = 1 ]; then ask "Instalar o kitty?" s && MODULES+=(kitty)
    else ask "Instalar o kitty mesmo assim?" n && MODULES+=(kitty); fi
    [ ${#MODULES[@]} -gt 0 ] || die "Nada foi escolhido." "Rode ./install.sh de novo quando quiser instalar."
  fi
fi

EXISTING=()
# shellcheck disable=SC2088
wants zsh && [ -e "$HOME/.zshrc" ] && ! cmp -s "$REPO/zsh/zshrc" "$HOME/.zshrc" && EXISTING+=("~/.zshrc")
# shellcheck disable=SC2088
wants tmux && [ -e "$HOME/.tmux.conf" ] && ! cmp -s "$REPO/tmux/tmux.conf" "$HOME/.tmux.conf" && EXISTING+=("~/.tmux.conf")
wants kitty && [ -e "$KITTY_CFG/kitty.conf" ] && ! cmp -s "$REPO/kitty/kitty.conf" "$KITTY_CFG/kitty.conf" && EXISTING+=("$KITTY_CFG/kitty.conf")
if [ ${#EXISTING[@]} -gt 0 ]; then
  echo
  info "Você já tem configurações em: ${EXISTING[*]}"
  info "Vou guardar uma cópia delas em ~/.modernizer-terminal-backup/ antes de trocar."
  if wants zsh && [ -e "$HOME/.zshrc" ] && ! cmp -s "$REPO/zsh/zshrc" "$HOME/.zshrc"; then
    info "Seus aliases e ajustes atuais deixam de valer. Depois, copie o que quiser manter para ~/.zshrc.local."
  fi
fi
ask "Posso começar?" s || { info "Tudo bem, nada foi alterado."; exit 0; }

[ -r "$REPO/deps.lock" ] || die "Não encontrei o arquivo deps.lock ao lado do install.sh." "Baixe o projeto completo de novo e rode ./install.sh."
mkdir -p "$(dirname "$LOG")" "$BIN" || die "Não consegui criar pastas em $HOME." "Confira se o seu usuário pode gravar nessa pasta."
: >"$LOG"
TMP="$(mktemp -d)" || die "Não consegui criar uma pasta temporária."
KITTY_TMP=""
trap 'rm -rf "$TMP" ${KITTY_TMP:+"$KITTY_TMP"}' EXIT
trap 'die "Instalação interrompida." "Rode ./install.sh de novo para continuar de onde parou."' INT

# A fonte é útil para os três módulos, mas no WSL ela precisa ficar no Windows.
WANT_FONT=0
{ wants kitty || { [ "$GUI" = 1 ] && [ "$WSL" = 0 ]; }; } && WANT_FONT=1

TOTAL=2
for m in zsh tmux kitty; do wants "$m" && TOTAL=$((TOTAL + 1)); done
{ wants zsh || wants tmux; } && TOTAL=$((TOTAL + 1))
[ "$WANT_FONT" = 1 ] && TOTAL=$((TOTAL + 1))
WANT_DESKTOP=0
wants kitty && [ "$GUI" = 1 ] && [ "$WSL" = 0 ] && { WANT_DESKTOP=1; TOTAL=$((TOTAL + 1)); }

fetch() { curl -fsSL --retry 3 --connect-timeout 15 --speed-limit 1024 --speed-time 60 "$1" -o "$2"; }
# locked <nome> [arquitetura] → preenche DEP_VER, DEP_SUM e DEP_URL a partir do deps.lock.
locked() {
  local a="${2:-$ARCH}"
  [ "$a" = arm64 ] && a=aarch64
  read -r DEP_VER DEP_SUM DEP_URL < <(awk -v n="$1" -v a="$a" '$1 == n && $2 == a {print $3, $4, $5}' "$REPO/deps.lock") \
    || { echo "sem download automático de $1 para a arquitetura $ARCH"; return 1; }
}

# fetch_dep <nome> <arquivo>: baixa a versão fixada e confere o SHA-256.
fetch_dep() {
  local sum
  locked "$1" && fetch "$DEP_URL" "$2" || return 1
  sum="$(sha256sum <"$2" | cut -d' ' -f1)"
  [ "$sum" = "$DEP_SUM" ] && return 0
  rm -f "$2"
  echo "O arquivo de $1 veio diferente do esperado e não foi usado. Tente de novo mais tarde."
  echo "SHA-256 esperado: $DEP_SUM; recebido: $sum"
  return 1
}

# clone <url> <destino> [commit]
clone() {
  [ -d "$2" ] && return 0
  [ -n "${3:-}" ] || { git clone --depth=1 -q "$1" "$2"; return; }
  git init -q "$2" || return 1
  { git -C "$2" remote add origin "$1" && git -C "$2" fetch -q --depth=1 origin "$3" \
    && git -C "$2" -c advice.detachedHead=false checkout -q --detach FETCH_HEAD; } \
    || { rm -rf "$2"; return 1; }
}

# ---------------------------------------------------------------- 1. pacotes
step "Preparando o sistema"

CAN_ROOT=0
if [ "$SKIP_PACKAGES" = 0 ] && [ -n "$PM" ]; then
  if [ "$(id -u)" = 0 ]; then CAN_ROOT=1
  elif has sudo; then
    if [ "$INTERACTIVE" = 1 ] && ! sudo -n true 2>/dev/null; then
      info "Preciso da sua senha para instalar programas. Ela não aparece enquanto você digita."
    fi
    if sudo -n true 2>/dev/null || { [ "$INTERACTIVE" = 1 ] && sudo -v; }; then CAN_ROOT=1
    else warn "Não consegui permissão de administrador. Vou seguir com o que dá para instalar sem ela."; fi
  else
    warn "O comando 'sudo' não existe neste sistema."
    todo "Falta o sudo" "Entre como administrador (su -) e instale o sudo."
  fi
elif [ -z "$PM" ]; then
  warn "Não sei instalar pacotes automaticamente em $DISTRO. No final eu mostro o que estiver faltando."
fi

PKGS=(git curl ca-certificates tar gzip diffutils)
wants zsh && PKGS+=(zsh bat fd ripgrep file unzip chsh cnf)
wants tmux && PKGS+=(tmux python3 procps)
if wants tmux && [ "$GUI" = 1 ] && [ "$WSL" = 0 ]; then
  if [ -n "${WAYLAND_DISPLAY:-}" ]; then PKGS+=(wl-clipboard); else PKGS+=(xclip); fi
fi
[ "$WANT_FONT" = 1 ] && PKGS+=(fontconfig xz)
wants kitty && PKGS+=(xz gl)

pm_install() {
  case "$PM" in
    apt) as_root env DEBIAN_FRONTEND=noninteractive apt-get install -y "$@" ;;
    dnf) as_root dnf install -y "$@" ;;
    pacman) as_root pacman -S --needed --noconfirm "$@" ;;
  esac
}
pm_refresh() {
  case "$PM" in
    apt) as_root apt-get update ;;
    *) true ;;
  esac
}
# Se o lote falhar por causa de um pacote, instala os demais um a um.
pm_install_all() {
  pm_install "$@" && return 0
  local p rc=0
  for p in "$@"; do pm_install "$p" || { echo "pacote indisponível: $p"; rc=1; }; done
  return $rc
}

if [ "$CAN_ROOT" = 1 ]; then
  LIST=()
  for p in "${PKGS[@]}"; do
    # shellcheck disable=SC2207
    LIST+=($(pkg "$p"))
  done
  info "Isso pode levar alguns minutos."
  [ "$PM" != apt ] || run "Atualizando a lista de programas" pm_refresh \
    || warn "Confira sua internet. Vou tentar com a lista que já existe."
  if ! run "Instalando os programas necessários" pm_install_all "${LIST[@]}"; then
    warn "Alguns programas não foram instalados. Vou tentar alternativas."
    # No Arch, atualizar só a lista de pacotes pode quebrar o sistema.
    [ "$PM" = pacman ] && todo "Atualizar o sistema" "Rode: sudo pacman -Syu
Depois rode: ./install.sh"
  fi
fi

for c in git curl tar sha256sum; do
  if [ -n "$PM" ] && [ "$c" != sha256sum ]; then fix="$(how "$c" "")"; else fix="Instale '$c' pelo gerenciador de pacotes da sua distribuição."; fi
  has "$c" || die "Falta o programa '$c', necessário para continuar." "$fix" "Depois rode ./install.sh de novo."
done
curl -fsSLI --connect-timeout 15 -o /dev/null https://github.com 2>>"$LOG" \
  || die "Não consegui acessar a internet (github.com)." "Confira sua conexão e rode ./install.sh de novo."
ok "Conexão com a internet"

# ---------------------------------------------------------------- 2. ferramentas
# get_tool <nome>: baixa o binário oficial para ~/.local/bin.
get_tool() {
  local name=$1 dir bin b bins=("$1")
  dir="$(mktemp -d "$TMP/XXXX")" || return 1
  fetch_dep "$name" "$dir/pkg" || return 1
  case "$DEP_URL" in
    *.zip) unzip -q "$dir/pkg" -d "$dir" || return 1 ;;
    *) tar -xzf "$dir/pkg" -C "$dir" || return 1 ;;
  esac
  # O yazi vem acompanhado do comando auxiliar "ya".
  [ "$name" = yazi ] && bins=(ya yazi)
  for b in "${bins[@]}"; do
    bin="$(find "$dir" -type f -name "$b" | head -n 1)"
    { [ -n "$bin" ] && install -m 755 "$bin" "$BIN/$b"; } || return 1
  done
  hash -r
}

tool_ok() {
  case "$1" in
    fzf) fzf --zsh >/dev/null 2>&1 ;;   # o fzf de distros antigas não tem essa opção
    bat) has bat || has batcat ;;
    fd) has fd || has fdfind ;;
    *) has "$1" ;;
  esac
}

if wants zsh || wants tmux; then
  step "Instalando ferramentas de terminal"
  TOOLS=(fzf)
  wants zsh && TOOLS+=(eza zoxide bat fd rg tldr yazi btop)
  for t in "${TOOLS[@]}"; do
    if tool_ok "$t"; then ok "$t já está instalado"
    else run "Baixando $t" get_tool "$t" || true; fi
  done
fi

# ---------------------------------------------------------------- arquivos
# keep_original <destino>: guarda uma única vez como o arquivo era antes do projeto.
keep_original() {
  local dst=$1 rel=${1#"$HOME"/}
  rel=${rel#/}
  { [ -e "$ORIGINAL/$rel" ] || [ -L "$ORIGINAL/$rel" ] || grep -qxF "$rel" "$ORIGINAL/ausentes.txt" 2>/dev/null; } && return 0
  mkdir -p "$ORIGINAL" || die "Não consegui criar a pasta $ORIGINAL."
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    # Copia à parte para que uma cópia interrompida não passe por original.
    { mkdir -p "$(dirname "$ORIGINAL/$rel")" && rm -rf "$TMP/orig" && cp -a "$dst" "$TMP/orig" && mv "$TMP/orig" "$ORIGINAL/$rel"; } \
      || die "Não consegui guardar o backup original de $dst." "O arquivo original não foi alterado."
  else
    echo "$rel" >>"$ORIGINAL/ausentes.txt" || die "Não consegui registrar o backup original de $dst."
  fi
}

# install_file <origem no repo> <destino>: guarda backup de qualquer arquivo diferente.
install_file() {
  local src="$REPO/$1" dst="$2" bak
  keep_original "$dst"
  cmp -s "$src" "$dst" && return 0
  mkdir -p "$(dirname "$dst")" || die "Não consegui criar a pasta de $dst."
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    bak="$BACKUP/${dst#"$HOME"/}"
    { mkdir -p "$(dirname "$bak")" && mv "$dst" "$bak"; } || die "Não consegui guardar o backup de $dst." "O arquivo original não foi alterado."
  fi
  cp -p "$src" "$dst" || die "Não consegui copiar $dst."
}

# plugin <descrição> <repo> <destino> [commit]
plugin() {
  if [ -d "$3" ]; then ok "$1 já está instalado"; return 0; fi
  run "Baixando $1" clone "https://github.com/$2" "$3" "${4:-}" \
    || die "Não consegui baixar $1." "Confira sua internet e rode ./install.sh de novo. Suas configurações deste item não foram trocadas."
}

# ---------------------------------------------------------------- zsh
ZSH_DONE=0
current_shell() { getent passwd "$USER_NAME" 2>/dev/null | cut -d: -f7 || echo "${SHELL:-}"; }

if wants zsh; then
  step "Configurando o Zsh"
  if ! has zsh; then
    warn "Pulei o Zsh porque o programa não está instalado."
    todo "Instalar o Zsh" "$(how zsh https://github.com/ohmyzsh/ohmyzsh/wiki/Installing-ZSH)
Depois rode: ./install.sh zsh"
  else
    OMZ="$HOME/.oh-my-zsh"
    plugin "Oh My Zsh" ohmyzsh/ohmyzsh "$OMZ"
    plugin "o tema Powerlevel10k" romkatv/powerlevel10k "$OMZ/custom/themes/powerlevel10k"
    plugin "o complemento fzf-tab" Aloxaf/fzf-tab "$OMZ/custom/plugins/fzf-tab"
    plugin "as sugestões automáticas" zsh-users/zsh-autosuggestions "$OMZ/custom/plugins/zsh-autosuggestions"
    plugin "as cores dos comandos" zsh-users/zsh-syntax-highlighting "$OMZ/custom/plugins/zsh-syntax-highlighting"
    # Adianta o download que o tema faria na primeira abertura.
    run "Preparando o indicador do Git" "$OMZ/custom/themes/powerlevel10k/gitstatus/install" || true
    install_file zsh/p10k.zsh "$HOME/.p10k.zsh"
    install_file zsh/zshrc "$HOME/.zshrc"
    ok "Configuração do Zsh aplicada"
    ZSH_DONE=1

    ZSH_BIN="$(command -v zsh)"
    OLD_SHELL="$(current_shell)"
    case "$OLD_SHELL" in
      */zsh) ok "O Zsh já é o seu shell padrão" ;;
      *)
        if ask "Usar o Zsh sempre que abrir o terminal?" s; then
          if [ "$CAN_ROOT" = 1 ] && has chsh; then
            grep -qx "$ZSH_BIN" /etc/shells || echo "$ZSH_BIN" | as_root tee -a /etc/shells >/dev/null
            { run "Definindo o Zsh como shell padrão" as_root chsh -s "$ZSH_BIN" "$USER_NAME" && SHELL_CHANGED=1; } \
              || todo "Tornar o Zsh o shell padrão" "Rode: chsh -s $ZSH_BIN"
          elif has chsh && [ "$INTERACTIVE" = 1 ] && chsh -s "$ZSH_BIN"; then
            ok "Zsh definido como shell padrão"; SHELL_CHANGED=1
          else
            todo "Tornar o Zsh o shell padrão" "Rode: chsh -s $ZSH_BIN"
          fi
        fi ;;
    esac
    if [ "${SHELL_CHANGED:-0}" = 1 ] && [ -n "$OLD_SHELL" ] && [ ! -s "$ORIGINAL/shell-anterior.txt" ]; then
      { mkdir -p "$ORIGINAL" && echo "$OLD_SHELL" >"$ORIGINAL/shell-anterior.txt"; } \
        || warn "Não consegui guardar o seu shell anterior. Para voltar a ele, rode: chsh -s $OLD_SHELL"
    fi
  fi
fi

# ---------------------------------------------------------------- tmux
TMUX_DONE=0
tmux_supported() {
  local v; v="$(tmux -V 2>/dev/null | sed 's/^tmux //')"
  case "$v" in
    next-*|master) return 0 ;;
    [0-2].*|3.0*|3.1*) return 1 ;;
    *) return 0 ;;
  esac
}

if wants tmux; then
  step "Configurando o tmux"
  if ! has tmux; then
    warn "Pulei o tmux porque o programa não está instalado."
    todo "Instalar o tmux" "$(how tmux https://github.com/tmux/tmux/wiki/Installing)
Depois rode: ./install.sh tmux"
  elif ! tmux_supported; then
    warn "Pulei o tmux: a versão $(tmux -V) é antiga e precisa ser 3.2 ou mais nova."
    todo "Atualizar o tmux para 3.2 ou mais novo" "Siga https://github.com/tmux/tmux/wiki/Installing e depois rode ./install.sh tmux"
  else
    plugin "o gerenciador de complementos do tmux" tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
    if [ ! -d "$HOME/.tmux/plugins/tmux" ]; then
      locked dracula-tmux any || die "O commit do tema Dracula não está no deps.lock." "Baixe o projeto completo de novo e rode ./install.sh."
    fi
    plugin "o tema Dracula do tmux" dracula/tmux "$HOME/.tmux/plugins/tmux" "${DEP_VER:-}"
    for f in palette.sh tab-style.sh show-cheatsheet.sh cheatsheet.txt cheatsheet.en.txt; do
      install_file "tmux/$f" "$HOME/.tmux/$f"
    done
    install_file tmux/tmux.conf "$HOME/.tmux.conf"
    ok "Configuração do tmux aplicada"
    TMUX_DONE=1
    if tmux list-sessions >/dev/null 2>&1; then
      todo "Recarregar o tmux que já estava aberto" "Rode: tmux source-file ~/.tmux.conf"
    fi
  fi
fi

# ---------------------------------------------------------------- fontes
has_font() { grep -qxF "$1" <<<"$(fc-list : family 2>/dev/null | tr ',' '\n')"; }

get_font() {
  local pack prefix dir variant=NerdFontMono style pats=()
  IFS=: read -r pack prefix _ <<<"$1"
  [ "$prefix" = Symbols ] && variant=NerdFont
  dir="$DATA/fonts/${prefix}NerdFont"
  fetch "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/$pack.tar.xz" "$TMP/font.tar.xz" || return 1
  mkdir -p "$dir" || return 1
  # Nem toda fonte tem itálico, então padrões sem correspondência são ignorados.
  for style in Regular Bold Italic BoldItalic; do pats+=("${prefix}${variant}-$style.[ot]tf"); done
  tar -xJf "$TMP/font.tar.xz" -C "$dir" --wildcards "${pats[@]}" 2>/dev/null
  [ -n "$(find "$dir" -name '*-Regular.*')" ] || { echo "fonte não encontrada em $pack"; return 1; }
  rm -f "$TMP/font.tar.xz"
  ! has fc-cache || fc-cache -f "$DATA/fonts"
}

if [ "$WANT_FONT" = 1 ]; then
  step "Instalando as fontes Nerd Font"
  info "São seis fontes. O download pode chegar a 130 MB."
  for entry in "${FONTS[@]}" "$SYMBOLS"; do
    family="${entry##*:}"
    if has_font "$family"; then ok "$family já está instalada"
    elif ! run "Baixando $family" get_font "$entry"; then
      if has xz; then todo "Instalar a fonte $family" "Rode ./install.sh de novo ou baixe em https://www.nerdfonts.com/font-downloads"
      else todo "Instalar as fontes" "$(how xz https://tukaani.org/xz/)
Depois rode: ./install.sh"; break; fi
    fi
  done

  FONT="${FONTS[0]##*:}"
  if wants kitty; then
    if [ -s "$KITTY_CFG/fonts.conf" ]; then
      ok "Mantive a fonte que você já escolheu para o kitty"
    else
      if [ "$INTERACTIVE" = 1 ]; then
        echo; info "${B}Qual fonte você quer usar no kitty?${N} (dá para trocar depois com Ctrl+Shift+F4)"
        n=0
        for entry in "${FONTS[@]}"; do n=$((n + 1)); info "  $n) ${entry##*:}"; done
        while true; do
          read -r -p "  Escolha [1]: " n || die "Instalação cancelada."
          n="${n:-1}"
          case "$n" in [1-6]) FONT="${FONTS[n-1]##*:}"; break ;; esac
          info "Digite um número de 1 a 6."
        done
      fi
      keep_original "$KITTY_CFG/fonts.conf"
      mkdir -p "$KITTY_CFG" && echo "font_family $FONT" >"$KITTY_CFG/fonts.conf"
      ok "Fonte do kitty: $FONT"
    fi
  else
    todo "Selecionar a fonte no seu terminal" "Nas preferências do terminal, escolha uma das fontes instaladas, como '$FONT'."
  fi
elif [ "$WSL" = 1 ]; then
  todo "Instalar a fonte com ícones no Windows" "No PowerShell, rode: winget install DEVCOM.JetBrainsMonoNerdFont
Depois, no Windows Terminal, abra Configurações > seu perfil > Aparência e escolha 'JetBrainsMono Nerd Font Mono'."
fi

# ---------------------------------------------------------------- kitty
KITTY_DONE=0 KITTY_OK=0
kitty_works() { "$1" +runpy 'import kitty.fast_data_types' >>"$LOG" 2>&1; }
kitty_old() {
  local minor
  minor="$(kitty --version 2>/dev/null | sed -n 's/^kitty 0\.\([0-9]*\).*/\1/p')"
  [ -n "$minor" ] && [ "$minor" -lt 46 ]   # a paleta de comandos chegou no kitty 0.46
}
# kitty_outdated <instalada> <fixada>: verdadeiro só se a instalada for mais antiga.
kitty_outdated() {
  [ -n "$1" ] && [ -n "$2" ] && [ "$1" != "$2" ] && [ "$(printf '%s\n' "$1" "$2" | sort -V | head -n 1)" = "$1" ]
}

# get_kitty: testa a versão nova ao lado da antiga e só então faz a troca.
get_kitty() {
  local rc=1
  fetch_dep kitty "$TMP/kitty.txz" || return 1
  KITTY_TMP="$(mktemp -d "$APP.tmp.XXXXXX")" || return 1
  if mkdir "$KITTY_TMP/new" && tar -C "$KITTY_TMP/new" -xJof "$TMP/kitty.txz"; then
    if ! kitty_works "$KITTY_TMP/new/bin/kitty"; then
      echo "Esta versão do kitty não funciona neste sistema."
    elif [ ! -e "$APP" ] || mv "$APP" "$KITTY_TMP/old"; then
      if mv "$KITTY_TMP/new" "$APP"; then rc=0
      elif [ -e "$KITTY_TMP/old" ]; then mv "$KITTY_TMP/old" "$APP"; fi
    fi
  fi
  rm -rf "$KITTY_TMP" "$TMP/kitty.txz"
  KITTY_TMP=""
  return $rc
}

if wants kitty; then
  step "Configurando o kitty"
  APP="$HOME/.local/kitty.app" KITTY_NEW=0
  version="$(kitty --version 2>/dev/null || true)"
  installed="$(printf '%s' "$version" | sed -n 's/^kitty \([0-9][0-9.]*\).*/\1/p')"
  pinned=""; locked kitty >/dev/null && pinned="${DEP_VER#v}"
  if [ -z "$version" ]; then
    info "O download tem cerca de 45 MB."
    run "Baixando o kitty" get_kitty || true
    KITTY_NEW=1
  elif kitty_old || kitty_outdated "$installed" "$pinned"; then
    info "Seu kitty ($installed) está desatualizado. O download tem cerca de 45 MB."
    if ! run "Atualizando o kitty${pinned:+ para $pinned}" get_kitty; then
      warn "Não consegui atualizar o kitty. Mantive a versão $installed."
      # Abaixo de 0.46 a pendência é registrada mais adiante.
      kitty_old || todo "Atualizar o kitty para $pinned" "Rode ./install.sh kitty de novo ou veja https://sw.kovidgoyal.net/kitty/binary/"
    fi
    KITTY_NEW=1
  else
    ok "O kitty ${installed:+$installed }já está instalado e atualizado"
  fi

  # Se a versão oficial não funcionar neste sistema, usa a da distribuição.
  if [ "$KITTY_NEW" = 1 ] && [ "$CAN_ROOT" = 1 ] && ! { if [ -x "$APP/bin/kitty" ]; then kitty_works "$APP/bin/kitty"; else has kitty && kitty_works kitty; fi; }; then
    if run "Instalando o kitty da sua distribuição" pm_install kitty; then
      rm -rf "$APP"
      rm -f "$BIN/kitty" "$BIN/kitten" "$DATA/applications/kitty.desktop"
      hash -r
    fi
  fi

  missing=""
  if [ -x "$APP/bin/kitty" ]; then
    ln -sf "$APP/bin/kitty" "$APP/bin/kitten" "$BIN/"
    mkdir -p "$DATA/applications"
    sed -e "s|^Icon=kitty$|Icon=$APP/share/icons/hicolor/256x256/apps/kitty.png|" \
        -e "s|^\(Try\)\{0,1\}Exec=kitty|\1Exec=$APP/bin/kitty|" \
        "$APP/share/applications/kitty.desktop" > "$DATA/applications/kitty.desktop"
    hash -r
    # Só importam as bibliotecas do tipo de sessão em uso (Wayland ou X11).
    skip=kitty.glfw-wayland.so
    [ -n "${WAYLAND_DISPLAY:-}" ] && skip=kitty.glfw-x11.so
    missing="$(LD_LIBRARY_PATH="$APP/lib:$APP/lib/kitty" find "$APP/lib" -name 'kitty.*.so' ! -name "$skip" -exec ldd {} + 2>/dev/null | awk '/not found/ {print $1}' | sort -u | tr '\n' ' ')"
    [ -z "$missing" ] || warn "Faltam bibliotecas gráficas para o kitty abrir: ${missing% }"
    [ -z "$missing" ] || todo "Faltam bibliotecas gráficas para o kitty abrir (${missing% })" "$(how gl https://sw.kovidgoyal.net/kitty/binary/)"
  fi

  if has kitty; then
    install_file kitty/dracula.conf "$KITTY_CFG/dracula.conf"
    install_file kitty/palette.py "$KITTY_CFG/palette.py"
    install_file kitty/tab_bar.py "$KITTY_CFG/tab_bar.py"
    install_file kitty/kitty.conf "$KITTY_CFG/kitty.conf"
    ok "Configuração do kitty aplicada"
    KITTY_DONE=1
    if ! kitty_works kitty; then
      warn "O kitty foi instalado, mas não conseguiu iniciar."
      todo "O kitty não inicia" "Atualize o sistema e os drivers de vídeo. Para ver o erro, rode: kitty"
    elif [ -z "$missing" ]; then
      KITTY_OK=1
    fi
    if kitty_old; then
      warn "Seu kitty é anterior à versão 0.46, então a paleta de comandos (Ctrl+Shift+F3) não funciona."
      todo "Atualizar o kitty para 0.46 ou mais novo" "Veja como instalar em: https://sw.kovidgoyal.net/kitty/binary/"
    fi
  elif ! has xz; then
    todo "Instalar o kitty" "$(how xz https://tukaani.org/xz/)
Depois rode: ./install.sh kitty"
  else
    todo "Instalar o kitty" "Confira sua internet e rode: ./install.sh kitty
Ajuda: https://sw.kovidgoyal.net/kitty/binary/"
  fi
fi

# ---------------------------------------------------------------- ambiente
if [ "$WANT_DESKTOP" = 1 ]; then
  step "Integrando o kitty ao seu ambiente"
  if [ "$KITTY_DONE" = 0 ]; then
    warn "Pulei esta etapa porque o kitty não foi instalado."
  elif [ "$KITTY_OK" = 0 ]; then
    warn "Pulei esta etapa porque o kitty ainda não consegue abrir."
    todo "Integrar o kitty ao seu ambiente" "Resolva o problema do kitty indicado acima e rode: ./install.sh kitty"
  elif ask "Usar o kitty como terminal padrão e abrir com Ctrl+Alt+T?" s; then
    # Usado por versões novas do GNOME; nem toda distribuição tem o pacote.
    if [ "$CAN_ROOT" = 1 ] && ! has xdg-terminal-exec; then pm_install xdg-terminal-exec >>"$LOG" 2>&1 </dev/null || true; fi
    bash "$REPO/desktop.sh" || todo "Concluir a integração do kitty" "Defina o kitty como terminal padrão e crie o atalho Ctrl+Alt+T nas configurações do sistema.
Comando para o atalho: $(command -v kitty)"
  fi
fi

# ---------------------------------------------------------------- conferência
step "Conferindo se está tudo certo"
[ "$ZSH_DONE$TMUX_DONE$KITTY_DONE" = 000 ] && info "Nenhuma ferramenta extra para conferir."

check() {  # check <ok?> <nome> <instrução>
  if [ "$1" = 0 ]; then ok "$2"; else warn "$2"; todo "Falta: $2" "$3"; fi
}
if [ "$ZSH_DONE" = 1 ] || [ "$TMUX_DONE" = 1 ]; then
  tool_ok fzf; check $? "fzf (busca e paleta de comandos)" "$(how fzf https://github.com/junegunn/fzf#installation)"
fi
if [ "$ZSH_DONE" = 1 ]; then
  tool_ok eza;    check $? "eza (listagem de arquivos)" "$(how eza https://github.com/eza-community/eza/blob/main/INSTALL.md)"
  tool_ok zoxide; check $? "zoxide (atalho para pastas)" "$(how zoxide https://github.com/ajeetdsouza/zoxide#installation)"
  tool_ok bat;    check $? "bat (visualização de arquivos)" "$(how bat https://github.com/sharkdp/bat#installation)"
  tool_ok fd;     check $? "fd (busca de arquivos)" "$(how fd https://github.com/sharkdp/fd#installation)"
  tool_ok rg;     check $? "ripgrep (busca de texto nos arquivos)" "$(how ripgrep https://github.com/BurntSushi/ripgrep#installation)"
  tool_ok tldr;   check $? "tldr (exemplos de uso dos comandos)" "$(how tldr https://github.com/tldr-pages/tlrc#installation)"
  tool_ok yazi;   check $? "yazi (gerenciador de arquivos)" "$(how yazi https://yazi-rs.github.io/docs/installation)"
  if has yazi; then has file; check $? "file (identificação de arquivos no yazi)" "$(how file https://www.darwinsys.com/file/)"; fi
  tool_ok btop;   check $? "btop (monitor de CPU, memória e processos)" "$(how btop https://github.com/aristocratos/btop#installation)"
fi
if [ "$TMUX_DONE" = 1 ]; then
  has python3; check $? "Python (guia de atalhos do tmux)" "$(how python3 https://www.python.org/downloads/)"
  { has top && has free; }; check $? "top e free (indicadores de CPU e memória)" "$(how procps https://gitlab.com/procps-ng/procps)"
  if [ "$GUI" = 1 ] && [ "$WSL" = 0 ]; then
    if [ -n "${WAYLAND_DISPLAY:-}" ]; then has wl-copy; check $? "wl-copy (copiar do tmux)" "$(how wl-clipboard https://github.com/bugaevc/wl-clipboard)"
    else has xclip; check $? "xclip (copiar do tmux)" "$(how xclip https://github.com/astrand/xclip)"; fi
  fi
fi

if [ "$KITTY_DONE" = 1 ]; then
  has_font "${SYMBOLS##*:}"; check $? "Ícones do eza no kitty" "Rode ./install.sh kitty de novo para baixar a fonte de ícones."
fi

# ---------------------------------------------------------------- final
if [ "$ZSH_DONE$TMUX_DONE$KITTY_DONE" = 000 ]; then
  printf '\n%s%sNada foi configurado.%s\n' "$B" "$R" "$N"
elif [ ${#TODO[@]} -eq 0 ]; then
  printf '\n%s%sTudo pronto!%s\n' "$B" "$G" "$N"
else
  printf '\n%s%sInstalação concluída.%s\n' "$B" "$G" "$N"
fi

if [ ${#TODO[@]} -gt 0 ]; then
  printf '\n%s%sO que falta fazer:%s\n' "$B" "$Y" "$N"
  i=0
  for item in "${TODO[@]}"; do
    i=$((i + 1))
    printf '  %d. %s%s%s\n' "$i" "$B" "${item%%$'\n'*}" "$N"
    printf '%s\n' "${item#*$'\n'}" | sed 's/^/     /'
  done
  info "${D}Detalhes técnicos: $LOG${N}"
fi
[ "$ZSH_DONE$TMUX_DONE$KITTY_DONE" = 000 ] && exit 1

printf '\n%sPrimeiros passos:%s\n' "$B" "$N"
[ "$KITTY_DONE" = 1 ] && info "Abra o ${B}kitty${N} pelo menu de aplicativos. ${B}Ctrl+Shift+F3${N} mostra todos os comandos e ${B}Ctrl+Shift+F4${N} troca a fonte."
if [ "$ZSH_DONE" = 1 ]; then
  [ "$KITTY_DONE" = 1 ] || info "Feche e abra o terminal, ou digite ${B}exec zsh${N}."
  [ "${SHELL_CHANGED:-0}" = 1 ] && info "Se o Zsh não abrir sozinho, saia da sua sessão do sistema e entre de novo."
  info "${B}Ctrl+R${N} busca comandos antigos e ${B}→${N} aceita a sugestão."
  has tldr && info "${B}tldr <comando>${N} mostra exemplos de uso, como em tldr tar."
  has yazi && info "${B}y${N} abre o gerenciador de arquivos. Lá dentro, ${B}F1${N} mostra os atalhos e ${B}q${N} sai."
  has btop && info "${B}btop${N} mostra o uso de CPU, memória e disco. ${B}q${N} sai."
fi
if [ "$TMUX_DONE" = 1 ]; then
  info "Digite ${B}tmux${N}. Lá dentro, ${B}Alt+P${N} abre a paleta e ${B}Ctrl+B${N} seguido de ${B}?${N} mostra os atalhos."
fi
[ -d "$BACKUP" ] && info "Suas configurações antigas estão em $BACKUP"
[ -d "$ORIGINAL" ] && info "O que existia antes da primeira instalação está guardado em $ORIGINAL"
[ "$ZSH_DONE" = 1 ] && [ -s "$ORIGINAL/shell-anterior.txt" ] \
  && info "Para voltar ao seu shell anterior, rode: chsh -s $(cat "$ORIGINAL/shell-anterior.txt")"
echo

if [ "$INTERACTIVE" = 1 ]; then
  if [ "$KITTY_OK" = 1 ] && [ "$GUI" = 1 ]; then
    if ask "Abrir o kitty agora?" s; then
      [ "$ZSH_DONE" = 1 ] && export SHELL="$ZSH_BIN"
      (cd "$HOME" && setsid kitty >/dev/null 2>&1 </dev/null &) || true
    fi
  elif [ "$ZSH_DONE" = 1 ] && ask "Entrar no Zsh agora?" s; then
    rm -rf "$TMP"
    exec zsh
  fi
fi
exit 0
