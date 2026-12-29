#!/usr/bin/env bash
# Verifica as configurações num HOME temporário, sem tocar nas suas.
# Usa os plugins já instalados em ~ quando existem.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REAL_HOME=$HOME
T="$(mktemp -d)"
SOCK="mt-test-$$"
cleanup() { tmux -L "$SOCK" kill-server 2>/dev/null || true; rm -rf "$T" 2>/dev/null || { sleep 1; rm -rf "$T" || true; }; }
trap cleanup EXIT

fail() { echo "FALHOU: $*" >&2; exit 1; }
ok() { echo "ok: $*"; }
has() { command -v "$1" >/dev/null 2>&1; }

for f in "$REPO/install.sh" "$REPO/desktop.sh" "$REPO"/tmux/palette.sh "$REPO"/tmux/tab-style.sh; do bash -n "$f"; done
python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$REPO/tmux/show-cheatsheet.sh"
grep -q 'Paleta' <<<"$("$REPO/tmux/show-cheatsheet.sh" </dev/null)" || fail "guia de atalhos vazio"
ok "sintaxe dos scripts"

mkdir -p "$T/.tmux" "$T/.config/kitty"
unset TMUX XDG_CACHE_HOME XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME ZDOTDIR CURSOR_AGENT

if has zsh; then
  zsh -n "$REPO/zsh/zshrc"
  zsh -n "$REPO/zsh/p10k.zsh"
  if [ -d "$REAL_HOME/.oh-my-zsh" ] && has tmux; then
    ln -s "$REAL_HOME/.oh-my-zsh" "$T/.oh-my-zsh"
    cp "$REPO/zsh/zshrc" "$T/.zshrc"
    cp "$REPO/zsh/p10k.zsh" "$T/.p10k.zsh"
    echo 'MT_LOCAL=carregado' > "$T/.zshrc.local"
    # O fzf exige um terminal de verdade, então o zsh roda dentro do tmux.
    HOME=$T ZSH_DISABLE_COMPFIX=true tmux -L "$SOCK" -f /dev/null new-session -d \
      "zsh -ic 'print -r -- \$MT_LOCAL \$SAVEHIST \$(whence -w gst)' >$T/out 2>$T/err; touch $T/done"
    for _ in $(seq 60); do [ -e "$T/done" ] && break; sleep 0.25; done
    tmux -L "$SOCK" kill-server 2>/dev/null || true
    [ ! -s "$T/err" ] || fail "zsh: $(cat "$T/err")"
    [ "$(cat "$T/out")" = 'carregado 50000 gst: alias' ] || fail "zsh respondeu: $(cat "$T/out")"
  fi
  ok "zsh"
fi

if has tmux; then
  cp "$REPO/tmux/tmux.conf" "$T/.tmux.conf"
  cp "$REPO"/tmux/*.sh "$REPO/tmux/cheatsheet.txt" "$T/.tmux/"
  [ -d "$REAL_HOME/.tmux/plugins" ] && ln -s "$REAL_HOME/.tmux/plugins" "$T/.tmux/plugins"
  tm() { HOME=$T tmux -L "$SOCK" "$@"; }
  tm -f "$T/.tmux.conf" new-session -d -s t -c "$T" -x 120 -y 40
  tm source-file "$T/.tmux.conf" || fail "tmux.conf com erro"
  [ "$(tm show -gv extended-keys)" = on ] || fail "extended-keys"
  [ "$(tm show -gv base-index)" = 1 ] || fail "base-index"
  [ "$(tm show-environment -g EZA_ICONS_AUTO)" = EZA_ICONS_AUTO=1 ] || fail "ícones do eza no tmux"
  pal() { TMUX="$(tm display -p '#{socket_path}'),0,0" "$T/.tmux/palette.sh" "$@"; }
  [ "$(pal --cmd prefix c)" = 'new-window -c "#{pane_current_path}"' ] || fail "paleta não leu o atalho"
  [ "$(pal --cmd prefix '"')" = 'split-window -v -c "#{pane_current_path}"' ] || fail "paleta não leu a tecla de aspas"
  lista=$(pal --list)
  grep -q '^Nova aba *C-b c ' <<<"$lista" || fail "paleta sem atalho com prefixo"
  grep -q '^Proxima aba (sem prefixo) *M-Right ' <<<"$lista" || fail "paleta sem atalho sem prefixo"
  if [ -d "$T/.tmux/plugins" ]; then
    for _ in $(seq 40); do
      case "$(tm show -gv window-status-current-format)" in *bg=#bd93f9*) break ;; esac
      sleep 0.25
    done
    case "$(tm show -gv window-status-current-format)" in *bg=#bd93f9*) ;; *) fail "estilo das abas" ;; esac
    tm rename-window -t t:1 minha-aba
    case "$(tm display -p -t t:1 '#{T:window-status-current-format}')" in *minha-aba*) ;; *) fail "aba renomeada" ;; esac
  fi
  ok "$(tmux -V)"
fi

if has kitty; then
  cp "$REPO"/kitty/*.conf "$T/.config/kitty/"
  echo 'font_size 13.0' > "$T/.config/kitty/local.conf"
  echo 'font_family Iosevka Nerd Font Mono' > "$T/.config/kitty/fonts.conf"
  kitty +runpy "
from kitty.config import load_config
bad = []
o = load_config('$T/.config/kitty/kitty.conf', accumulate_bad_lines=bad)
assert not bad, bad
assert o.font_size == 13.0 and o.scrollback_lines == 10000
assert 'Iosevka' in str(o.font_family), o.font_family
assert o.env.get('EZA_ICONS_AUTO') == '1' and o.symbol_map
assert str(o.background) == 'Color(40, 42, 54)' or tuple(o.background) == (40, 42, 54), o.background
" || fail "kitty.conf"
  ok "kitty"
fi
