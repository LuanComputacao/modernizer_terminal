#!/usr/bin/env bash
# Verifica as configurações num HOME temporário, sem tocar nas suas.
# Usa os plugins já instalados em ~ quando existem.
# Uso: ./test.sh [--strict]   (--strict falha se alguma verificação for pulada)
set -euo pipefail

STRICT=0
case "$*" in
  "") ;;
  --strict) STRICT=1 ;;
  *) echo "Uso: ./test.sh [--strict]" >&2; exit 2 ;;
esac

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REAL_HOME=$HOME
T="$(mktemp -d)"
SOCK="mt-test-$$"
cleanup() { tmux -L "$SOCK" kill-server 2>/dev/null || true; rm -rf "$T" 2>/dev/null || { sleep 1; rm -rf "$T" || true; }; }
trap cleanup EXIT

fail() { echo "FALHOU: $*" >&2; exit 1; }
ok() { echo "ok: $*"; }
has() { command -v "$1" >/dev/null 2>&1; }
skip() { echo "pulado: $*"; [ "$STRICT" = 0 ] || fail "verificação obrigatória com --strict"; }

for f in "$REPO"/*.sh "$REPO"/.github/scripts/*.sh "$REPO"/tmux/palette.sh "$REPO"/tmux/tab-style.sh; do bash -n "$f"; done
python3 -c 'import ast,sys; ast.parse(open(sys.argv[1]).read())' "$REPO/tmux/show-cheatsheet.sh"
grep -q 'Paleta' <<<"$("$REPO/tmux/show-cheatsheet.sh" </dev/null)" || fail "guia de atalhos vazio"
ok "sintaxe dos scripts"

# Guia sem TTY sai completo mesmo com poucas colunas.
guia=$(COLUMNS=40 "$REPO/tmux/show-cheatsheet.sh" </dev/null)
grep -q 'tmux ls lista todas' <<<"$guia" || fail "guia sem TTY foi cortado"

# Guia num pty estreito: cada linha cabe na tela, com cabeçalho e rodapé.
python3 - "$REPO/tmux/show-cheatsheet.sh" <<'EOF' || fail "guia de atalhos em tela estreita"
import fcntl, os, pty, re, runpy, select, struct, sys, termios, time, unicodedata

def largura(s):
    s = re.sub(r"\x1b\[[0-9;?]*[A-Za-z]", "", s)
    return sum(2 if unicodedata.east_asian_width(c) in "WF" else 1 for c in s)

corta = runpy.run_path(sys.argv[1])["truncate"]
cor = "\x1b[38;2;1;2;3m"
for texto, n, esperado in [
    (cor + "abc\x1b[0m", 3, "abc"),
    (cor + "abcdef\x1b[0m", 4, "abc…"),
    (cor + "界界界\x1b[0m", 4, "界…"),
    ("e\u0301e\u0301e\u0301", 2, "e\u0301…"),
]:
    r = corta(texto, n)
    assert re.sub(r"\x1b\[[0-9;]*m", "", r) == esperado, (texto, n, r)
    assert not texto.startswith(cor) or r.startswith(cor) and r.endswith("\x1b[0m"), r

for cols in (80, 60, 30):
    pid, fd = pty.fork()
    if pid == 0:
        fcntl.ioctl(0, termios.TIOCSWINSZ, struct.pack("HHHH", 24, cols, 0, 0))
        env = {k: v for k, v in os.environ.items() if k not in ("COLUMNS", "LINES")}
        os.execve(sys.argv[1], [sys.argv[1]], env)
    buf, fim = b"", time.time() + 10
    while time.time() < fim:
        if select.select([fd], [], [], 0.3)[0]:
            try:
                parte = os.read(fd, 65536)
            except OSError:
                break
            if not parte:
                break
            buf += parte
        elif b"\x1b[H" in buf:
            break
    os.write(fd, b"q")
    while select.select([fd], [], [], 2)[0]:
        try:
            if not os.read(fd, 65536):
                break
        except OSError:
            break
    os.waitpid(pid, 0)
    tela = buf.decode().split("\x1b[H", 1)[1].split("\x1b[?1006l")[0].split("\r\n")
    assert len(tela) == 24, (cols, len(tela))
    assert all(largura(l) <= cols for l in tela), (cols, tela)
    assert largura(tela[0]) == cols and largura(tela[-1]) == cols, (cols, tela[0], tela[-1])
    assert "Atalhos" in tela[0] and "Fechar" in tela[-1], (cols, tela[0], tela[-1])
    assert "Alt + p" in tela[7], (cols, tela[7])
EOF
ok "guia de atalhos em tela estreita"

mkdir -p "$T/.tmux" "$T/.config/kitty" "$T/instalador"
unset TMUX XDG_CACHE_HOME XDG_CONFIG_HOME XDG_DATA_HOME XDG_STATE_HOME ZDOTDIR CURSOR_AGENT

# Instalador: checagens offline num HOME vazio.
inst() { env -u SUDO_USER HOME="$T/instalador" "$REPO/install.sh" "$@" </dev/null 2>&1; }
versao=$(inst --version) || fail "install.sh --version: $versao"
grep -Eq '^Modernizer Terminal [0-9]+\.[0-9]+\.[0-9]+' <<<"$versao" || fail "install.sh --version respondeu: $versao"
# --skip-packages limita o estrago caso a recusa deixe de funcionar.
! saida=$(inst --skip-packages zsh tmux) || fail "install.sh rodou sem TTY e sem --yes"
grep -q -- '--yes' <<<"$saida" || fail "install.sh sem TTY não pediu --yes: $saida"
[ -z "$(ls -A "$T/instalador")" ] || fail "install.sh sem TTY alterou o HOME"

awk '
function erro(m) { print "deps.lock: " m > "/dev/stderr"; ruim = 1 }
function hex(s, n) { return length(s) == n && s !~ /[^0-9a-f]/ }
/^#/ || NF == 0 { next }
{
  k = $1 " " $2
  if (NF != 5 || (k in visto)) erro("linha " NR " inválida ou repetida")
  visto[k] = 1
  if ($1 == "dracula-tmux") {
    if ($2 != "any" || !hex($3, 40) || $4 != "-" || $5 != "https://github.com/dracula/tmux") erro("linha " NR " inválida")
  } else if ($3 !~ /^v?[0-9]/ || !hex($4, 64) || $5 !~ /^https:\/\// || !index($5, "/" $3 "/")) {
    erro("linha " NR " inválida")
  }
}
END {
  n = split("fzf eza zoxide bat fd rg tldr kitty", t, " ")
  for (i = 1; i <= n; i++) {
    if (!((t[i] " x86_64") in visto)) erro("falta " t[i] " x86_64")
    if (!((t[i] " aarch64") in visto)) erro("falta " t[i] " aarch64")
  }
  if (!(("dracula-tmux any") in visto)) erro("falta dracula-tmux")
  exit ruim
}' "$REPO/deps.lock" || fail "deps.lock"
eval "$(sed -n '/^kitty_outdated()/,/^}/p' "$REPO/install.sh")"
kitty_outdated 0.48.2 0.51.1 && kitty_outdated 0.9.0 0.51.1 || fail "kitty antigo não seria atualizado"
! kitty_outdated 0.51.1 0.51.1 && ! kitty_outdated 0.52.0 0.51.1 && ! kitty_outdated 0.48.0 "" || fail "kitty seria atualizado sem necessidade"
ok "instalador e deps.lock"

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
      "zsh -ic 'print -r -- \$MT_LOCAL \$SAVEHIST \$(whence -w gst) \$(whence -w gundo)' >$T/out 2>$T/err; touch $T/done"
    for _ in $(seq 60); do [ -e "$T/done" ] && break; sleep 0.25; done
    tmux -L "$SOCK" kill-server 2>/dev/null || true
    [ ! -s "$T/err" ] || fail "zsh: $(cat "$T/err")"
    [ "$(cat "$T/out")" = 'carregado 50000 gst: alias gundo: alias' ] || fail "zsh respondeu: $(cat "$T/out")"
  else
    skip "carga do zsh (falta ~/.oh-my-zsh ou tmux)"
  fi
  ok "zsh"
else
  skip "zsh (zsh não instalado)"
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
  else
    skip "estilo das abas e .tmux.conf.local com plugins (falta ~/.tmux/plugins)"
  fi
  ok "$(tmux -V)"

  # ~/.tmux.conf.local carrega uma vez, depois do TPM e do estilo das abas.
  para_tmux() {
    tm kill-server 2>/dev/null || true
    for _ in $(seq 40); do tm has-session 2>/dev/null || break; sleep 0.05; done
  }
  confere_local() { # $1 cenário, $2 cargas esperadas
    local visto
    visto="$(tm show -gqv @mt-cargas)|$(tm show -gv status-interval)|$(tm show -gv status-left)|$(tm show -gv window-status-current-format)"
    [ "$visto" = "$2|7|pessoal|aba-pessoal" ] || fail ".local ($1): $visto"
    case "$(tm show -gqv @mt-antes)" in *bg=#bd93f9*) ;; *) fail ".local ($1) carregou antes do estilo das abas" ;; esac
  }
  testa_local() {
    para_tmux
    tm -f "$T/.tmux.conf" new-session -d -s t -c "$T" 'sleep 60'
    confere_local "$1, abertura" x
    tm set -g status-left trocado
    tm set -g window-status-current-format trocado
    # Conecta um cliente num pty e aperta Ctrl-b r.
    HOME=$T TERM=xterm-256color python3 - "$SOCK" <<'EOF' || fail "recarregar com Ctrl-b r ($1)"
import os, pty, select, signal, subprocess, sys, time
cmd = ["tmux", "-L", sys.argv[1]]
def tm(*a):
    return subprocess.run(cmd + list(a), capture_output=True, text=True).stdout.strip()
pid, fd = pty.fork()
if pid == 0:
    os.execvp("tmux", cmd + ["attach", "-t", "t"])
def espera(cond):
    fim = time.time() + 5
    while time.time() < fim:
        if cond():
            return True
        if select.select([fd], [], [], 0.05)[0]:
            os.read(fd, 65536)
    return False
try:
    assert espera(lambda: tm("list-clients"))
    os.write(fd, b"\x02r")
    assert espera(lambda: tm("show", "-gqv", "@mt-cargas") != "x")
finally:
    os.kill(pid, signal.SIGKILL)
    os.waitpid(pid, 0)
EOF
    confere_local "$1, reload" xx
  }
  cat > "$T/.tmux.conf.local" <<'EOF'
set -gF @mt-antes '#{window-status-current-format}'
set -g status-interval 7
set -g status-left pessoal
setw -g window-status-current-format aba-pessoal
set -ga @mt-cargas x
EOF
  if [ -L "$T/.tmux/plugins" ]; then
    testa_local "plugins instalados"
    sleep 1 # nada em segundo plano pode sobrescrever depois
    confere_local "plugins instalados, depois do reload" xx
    para_tmux
    rm "$T/.tmux/plugins"
    if [ -x "$REAL_HOME/.tmux/plugins/tpm/tpm" ]; then
      mkdir "$T/.tmux/plugins"
      ln -s "$REAL_HOME/.tmux/plugins/tpm" "$T/.tmux/plugins/tpm"
      testa_local "sem Dracula"
      para_tmux
      rm -r "$T/.tmux/plugins"
    else
      skip ".tmux.conf.local sem Dracula (falta o TPM)"
    fi
  fi
  testa_local "sem TPM"
  para_tmux
  mkdir -p "$T/.tmux/plugins/tpm"
  # TPM falso que imita o Dracula e depois falha.
  cat > "$T/.tmux/plugins/tpm/tpm" <<'EOF'
#!/bin/sh
tmux set -g status-interval 5
tmux set -g status-left tema
tmux setw -g window-status-current-format '#[bg=#6272a4] #I'
tmux set -g @mt-tema sim
echo falhou
exit 1
EOF
  chmod +x "$T/.tmux/plugins/tpm/tpm"
  testa_local "TPM com falha"
  [ "$(tm show -gqv @mt-tema)" = sim ] || fail "TPM não foi executado"
  sleep 1
  confere_local "TPM com falha, depois do reload" xx
  ok "tmux.conf.local"
else
  skip "tmux (tmux não instalado)"
fi

if has kitty; then
  cp "$REPO"/kitty/*.conf "$REPO/kitty/palette.py" "$T/.config/kitty/"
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
  # A dica do kitty_mod abre a paleta e o atalho continua listado como command_palette.
  kitty +runpy "
import runpy
from kitty.config import load_config
from kitty.constants import version
if tuple(version) >= (0, 46):
    from kittens.command_palette.main import collect_keys_data
    k = runpy.run_path('$T/.config/kitty/palette.py')
    d = k['add_hint'](collect_keys_data(load_config('$T/.config/kitty/kitty.conf')), 'Ctrl+Shift')
    cats = d['modes']['']
    dica = cats[d['category_order'][''][0]][0]
    assert dica['key'] == 'kitty_mod = Ctrl+Shift', dica
    pal = [b['key'] for bs in cats.values() for b in bs if b['action'] == 'command_palette']
    assert pal == ['ctrl+shift+f3'], pal
" || fail "dica do kitty_mod na paleta"
  ok "kitty"
else
  skip "kitty (kitty não instalado)"
fi
