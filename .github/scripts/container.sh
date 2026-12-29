#!/usr/bin/env bash
# Instala o projeto num contêiner descartável, como usuário comum, e roda os testes.
# Uso: .github/scripts/container.sh <imagem> <modo>
#   3.2       zsh e tmux da distro (3.2), kitty do deps.lock, sem fontes
#   atual     igual, com o tmux oficial compilado
#   completo  instalação completa de zsh, tmux e kitty
set -euo pipefail

TMUX_VER=3.8a
TMUX_SUM=fabf29af2d69e2760f3d07aed912f281907290a25ec4459e31e4b8cff154d0c9
SELF=.github/scripts/container.sh

fail() { echo "FALHOU: $*" >&2; exit 1; }
[ $# -eq 2 ] || fail "uso: $SELF <imagem> <3.2|atual|completo>"
case "$2" in 3.2|atual|completo) ;; *) fail "modo desconhecido: $2" ;; esac

if [ "$1" != --dentro ]; then
  REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
  exec docker run --rm -v "$REPO:/repo:ro" -w /repo "$1" bash "$SELF" --dentro "$2"
fi
# Esta parte altera o sistema e só pode rodar dentro do contêiner.
[ -f /.dockerenv ] && [ "$PWD" = /repo ] || fail "rode fora de um contêiner informando a imagem"
MODO=$2

if [ "$(id -u)" = 0 ]; then
  if command -v apt-get >/dev/null; then
    apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq sudo >/dev/null
  elif command -v dnf >/dev/null; then
    dnf install -y -q sudo
  elif command -v pacman >/dev/null; then
    pacman -Syu --noconfirm --needed sudo >/dev/null
  else
    fail "distribuição não suportada"
  fi
  useradd -m -s /bin/bash teste
  echo 'teste ALL=(ALL) NOPASSWD:ALL' >/etc/sudoers.d/teste
  chmod 440 /etc/sudoers.d/teste
  exec sudo -u teste -H bash "$SELF" --dentro "$MODO"
fi

export PATH="$HOME/.local/bin:$PATH" LANG=C.UTF-8
unset DISPLAY WAYLAND_DISPLAY
LOG="$HOME/.cache/modernizer-terminal/install.log"
trap '[ $? = 0 ] || [ ! -f "$LOG" ] || tail -n 60 "$LOG" >&2' EXIT

baixa() { # baixa <url> <sha256> <arquivo>
  curl -fsSL --retry 3 --connect-timeout 15 "$1" -o "$3"
  echo "$2  $3" | sha256sum -c -
}
instala() {
  local saida
  saida="$(mktemp)"
  ./install.sh --yes "$@" </dev/null | tee "$saida"
  # O instalador sai com 0 mesmo quando deixa pendências.
  grep -qx 'Tudo pronto!' "$saida" || fail "o instalador deixou pendências"
}
read -r KITTY_VER KITTY_SUM KITTY_URL < <(awk -v a="$(uname -m)" '$1 == "kitty" && $2 == a {print $3, $4, $5}' deps.lock)

if [ "$MODO" = completo ]; then
  instala zsh tmux kitty
  if [ -x "$HOME/.local/kitty.app/bin/kitty" ]; then
    case "$(kitty --version)" in "kitty ${KITTY_VER#v} "*) ;; *) fail "kitty diferente do deps.lock" ;; esac
    echo "kitty oficial em uso"
  # No Arch, o kitty oficial pode não iniciar (em dez/2026: símbolo ausente na
  # libfontconfig). Só nesse caso o pacote da distribuição é aceito.
  elif command -v pacman >/dev/null && grep -q 'Esta versão do kitty não funciona neste sistema' "$LOG"; then
    pacman -Qo "$(command -v kitty)" || fail "o kitty não veio da distribuição"
    echo "kitty da distribuição em uso (o oficial não inicia neste Arch)"
  else
    fail "o kitty oficial não foi instalado"
  fi
else
  instala zsh tmux
  TMP="$(mktemp -d)"
  sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq xz-utils fontconfig >/dev/null
  if [ "$MODO" = atual ]; then
    sudo env DEBIAN_FRONTEND=noninteractive apt-get install -y -qq gcc make pkg-config bison libevent-dev libncurses-dev >/dev/null
    baixa "https://github.com/tmux/tmux/releases/download/$TMUX_VER/tmux-$TMUX_VER.tar.gz" "$TMUX_SUM" "$TMP/tmux.tgz"
    tar -xzf "$TMP/tmux.tgz" -C "$TMP"
    (cd "$TMP/tmux-$TMUX_VER" && ./configure && make -j"$(nproc)") >"$TMP/build.log" 2>&1 || { tail -n 40 "$TMP/build.log" >&2; fail "compilação do tmux"; }
    install -m 755 "$TMP/tmux-$TMUX_VER/tmux" "$HOME/.local/bin/tmux"
    hash -r
    [ "$(tmux -V)" = "tmux $TMUX_VER" ] || fail "esperado tmux $TMUX_VER, obtido $(tmux -V)"
  else
    case "$(tmux -V)" in "tmux 3.2"*) ;; *) fail "esperado tmux 3.2, obtido $(tmux -V)" ;; esac
  fi
  baixa "$KITTY_URL" "$KITTY_SUM" "$TMP/kitty.txz"
  mkdir "$HOME/.local/kitty.app"
  tar -C "$HOME/.local/kitty.app" -xJof "$TMP/kitty.txz"
  ln -s "$HOME/.local/kitty.app/bin/kitty" "$HOME/.local/bin/kitty"
fi

kitty --version
./test.sh --strict
