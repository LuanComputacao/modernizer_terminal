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

# Os testes de idioma não dependem do locale da máquina (o CI usa C.UTF-8).
# LC_MESSAGES escolhe o idioma sem mudar a codificação dos caracteres.
fixa_idioma() {
  [ -z "${LC_ALL:-}" ] || export LANG=$LC_ALL
  unset LC_ALL LANGUAGE
  export LC_MESSAGES=$1 2>/dev/null
}
# Roda um comando só com as variáveis de idioma informadas.
com_locale() { env -u LC_ALL -u LC_MESSAGES -u LANG -u LANGUAGE "$@" </dev/null 2>/dev/null; }
GUIA="$REPO/tmux/show-cheatsheet.sh"

grep -q 'Paleta' <<<"$(com_locale LC_MESSAGES=pt_BR.UTF-8 "$GUIA")" || fail "guia de atalhos vazio"
ok "sintaxe dos scripts"

# Guia sem TTY sai completo mesmo com poucas colunas.
guia=$(com_locale LC_MESSAGES=pt_BR.UTF-8 COLUMNS=40 "$GUIA")
grep -q 'tmux ls lista todas' <<<"$guia" || fail "guia sem TTY foi cortado"
guia=$(com_locale LC_MESSAGES=en_US.UTF-8 COLUMNS=40 "$GUIA")
grep -q 'tmux ls lists them all' <<<"$guia" || fail "guia em inglês sem TTY foi cortado"
# O conector "or" recebe a cor de conector.
grep -q $'\e\[38;2;98;114;164m  or  ' <<<"$guia" || fail "conector 'or' sem cor no guia"

# Sem o arquivo traduzido, o guia usa o original.
mkdir "$T/guia"
cp "$GUIA" "$REPO/tmux/cheatsheet.txt" "$T/guia/"
grep -q 'tmux ls lista todas' <<<"$(com_locale LC_MESSAGES=en_US.UTF-8 "$T/guia/show-cheatsheet.sh")" || fail "guia sem tradução não usou cheatsheet.txt"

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

# O guia traduzido mantém a estrutura e o alinhamento do original.
def estrutura(nome):
    forma = []
    with open(os.path.join(os.path.dirname(sys.argv[1]), nome), encoding="utf-8") as f:
        for l in f.read().splitlines():
            m = re.match(r"^(\s{2})(.+?)(\s{3,})(\*\s+)?(.*)$", l)
            if m:
                forma.append(("atalho", m.start(5), bool(m[4])))
            else:
                assert not l or l[0] in "#[", (nome, l)
                forma.append(l[:1])
    return forma
assert estrutura("cheatsheet.en.txt") == estrutura("cheatsheet.txt"), "estrutura de cheatsheet.en.txt"

idiomas = [("pt_BR.UTF-8", "Atalhos", "Fechar"), ("en_US.UTF-8", "Shortcut", "Close")]
for (loc, titulo, fechar), cols in [(i, c) for i in idiomas for c in (80, 60, 30)]:
    pid, fd = pty.fork()
    if pid == 0:
        fcntl.ioctl(0, termios.TIOCSWINSZ, struct.pack("HHHH", 24, cols, 0, 0))
        env = {k: v for k, v in os.environ.items() if k not in ("COLUMNS", "LINES", "LC_ALL", "LANGUAGE")}
        env["LC_MESSAGES"] = loc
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
    assert titulo in tela[0] and fechar in tela[-1], (cols, tela[0], tela[-1])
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
  n = split("fzf eza zoxide bat fd rg tldr yazi btop kitty", t, " ")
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
    # yazi falso: grava a pasta de destino para testar o comando y.
    mkdir -p "$T/.local/bin" "$T/destino"
    cat > "$T/.local/bin/yazi" <<'EOF'
#!/bin/sh
for a; do case $a in --cwd-file=*) printf '%s' "$HOME/destino" > "${a#--cwd-file=}" ;; esac; done
EOF
    chmod +x "$T/.local/bin/yazi"
    # O fzf exige um terminal de verdade, então o zsh roda dentro do tmux.
    HOME=$T ZSH_DISABLE_COMPFIX=true tmux -L "$SOCK" -f /dev/null new-session -d \
      "zsh -ic 'print -r -- \$MT_LOCAL \$SAVEHIST \$(whence -w gst) \$(whence -w gundo); y; print -r -- \${PWD:t}' >$T/out 2>$T/err; touch $T/done"
    for _ in $(seq 60); do [ -e "$T/done" ] && break; sleep 0.25; done
    tmux -L "$SOCK" kill-server 2>/dev/null || true
    [ ! -s "$T/err" ] || fail "zsh: $(cat "$T/err")"
    [ "$(cat "$T/out")" = $'carregado 50000 gst: alias gundo: alias\ndestino' ] || fail "zsh respondeu: $(cat "$T/out")"
  else
    skip "carga do zsh (falta ~/.oh-my-zsh ou tmux)"
  fi
  ok "zsh"
else
  skip "zsh (zsh não instalado)"
fi

if has tmux; then
  fixa_idioma pt_BR.UTF-8
  cp "$REPO/tmux/tmux.conf" "$T/.tmux.conf"
  cp "$REPO"/tmux/*.sh "$REPO/tmux/cheatsheet.txt" "$REPO/tmux/cheatsheet.en.txt" "$T/.tmux/"
  # O palette.sh põe ~/.local/bin na frente do PATH: garante o mesmo tmux do servidor.
  mkdir -p "$T/.local/bin"
  ln -s "$(command -v tmux)" "$T/.local/bin/tmux"
  if has fzf; then ln -s "$(command -v fzf)" "$T/.local/bin/fzf"; fi
  [ -d "$REAL_HOME/.tmux/plugins" ] && ln -s "$REAL_HOME/.tmux/plugins" "$T/.tmux/plugins"
  tm() { HOME=$T tmux -L "$SOCK" "$@"; }
  tm -f "$T/.tmux.conf" new-session -d -s t -c "$T" -x 120 -y 40
  tm source-file "$T/.tmux.conf" || fail "tmux.conf com erro"
  [ "$(tm show -gv extended-keys)" = on ] || fail "extended-keys"
  [ "$(tm show -gv base-index)" = 1 ] || fail "base-index"
  grep -q ' TERM_PROGRAM$' <<<"$(tm show -g update-environment)" || fail "prévia de imagens do yazi no tmux"
  [ "$(tm show-environment -g EZA_ICONS_AUTO)" = EZA_ICONS_AUTO=1 ] || fail "ícones do eza no tmux"
  SOCK_PATH="$(tm display -p '#{socket_path}'),0,0"
  pal() { HOME=$T TMUX=$SOCK_PATH "$T/.tmux/palette.sh" "$@"; }
  [ "$(pal --cmd prefix c)" = 'new-window -c "#{pane_current_path}"' ] || fail "paleta não leu o atalho"
  [ "$(pal --cmd prefix '"')" = 'split-window -v -c "#{pane_current_path}"' ] || fail "paleta não leu a tecla de aspas"
  lista=$(pal --list)
  grep -q '^Nova aba *C-b c ' <<<"$lista" || fail "paleta sem atalho com prefixo"
  grep -q '^Proxima aba (sem prefixo) *M-Right ' <<<"$lista" || fail "paleta sem atalho sem prefixo"
  grep -q '^Desconectar do tmux (detach) *C-b d ' <<<"$lista" || fail "nota padrão do tmux sem tradução"
  [ "$(tm show -gv @mt-msg-reload)|$(tm show -gv @mt-title-help)" = 'tmux.conf recarregado| Atalhos tmux ' ] || fail "textos do tmux.conf em português"

  # Idioma da paleta e do guia em cada combinação de locale.
  confere_idioma() { # $1 idioma esperado; o resto são variáveis
    local esperado=$1 visto_pal visto_guia
    shift
    visto_pal=$(com_locale "$@" HOME="$T" TMUX="$SOCK_PATH" "$T/.tmux/palette.sh" --list)
    visto_guia=$(com_locale "$@" "$GUIA")
    case $esperado in
      pt) grep -q '^Nova aba ' <<<"$visto_pal" && grep -q 'Cria nova aba' <<<"$visto_guia" ;;
      en) grep -q '^New window ' <<<"$visto_pal" && grep -q 'Create a new window' <<<"$visto_guia" ;;
    esac || fail "idioma esperado $esperado com: $*"
  }
  confere_idioma pt LANG=pt_BR.UTF-8
  confere_idioma en LANG=en_US.UTF-8
  confere_idioma en LANG=fr_FR.UTF-8
  confere_idioma en LC_ALL=C.UTF-8 LANG=pt_BR.UTF-8 LANGUAGE=pt_BR
  confere_idioma pt LC_ALL=pt_BR.UTF-8 LC_MESSAGES=en_US.UTF-8 LANG=en_US.UTF-8
  confere_idioma en LC_MESSAGES=en_US.UTF-8 LANG=pt_BR.UTF-8
  confere_idioma pt LANG=en_US.UTF-8 LANGUAGE=fr:pt_BR
  confere_idioma en LANG=pt_BR.UTF-8 LANGUAGE=en_US:pt_BR

  # Toda nota -N do tmux.conf tem tradução; notas desconhecidas ficam iguais.
  tm bind -N "Nota pessoal de teste" -n F12 display-message teste
  lista_pt=$(pal --list)
  lista_en=$(com_locale LC_MESSAGES=en_US.UTF-8 HOME="$T" TMUX="$SOCK_PATH" "$T/.tmux/palette.sh" --list)
  grep -q '^Nota pessoal de teste *F12 ' <<<"$lista_pt" || fail "nota desconhecida mudou em pt"
  grep -q '^Nota pessoal de teste *F12 ' <<<"$lista_en" || fail "nota desconhecida mudou em en"
  grep -q '^Detach the current client *C-b d ' <<<"$lista_en" || fail "nota padrão do tmux mudou em en"
  tm unbind -n F12
  printf '%s\n' "$lista_pt" > "$T/lista_pt"
  printf '%s\n' "$lista_en" > "$T/lista_en"
  python3 - "$REPO/tmux/tmux.conf" "$T/lista_pt" "$T/lista_en" <<'EOF' || fail "tradução das notas do tmux.conf"
import re, sys
def le(arq):
    linhas = [l.split("\x1f") for l in open(arq, encoding="utf-8").read().splitlines()]
    return {(t, k): txt for txt, t, k in linhas}
pt, en = le(sys.argv[2]), le(sys.argv[3])
notas = set(re.findall(r'bind -N "([^"]+)"', open(sys.argv[1], encoding="utf-8").read()))
assert notas
for nota in sorted(notas):
    chaves = [c for c, txt in pt.items() if re.match(re.escape(nota) + r" +(C-b )?\S+ *$", txt)]
    assert chaves, f"nota ausente da paleta: {nota}"
    for c in chaves:
        assert en[c].strip() and en[c] != pt[c], f"nota sem tradução: {nota}"
EOF

  # O reload aplica o novo idioma aos textos do tmux.conf.
  tm set-environment -g LC_MESSAGES en_US.UTF-8
  tm source-file "$T/.tmux.conf" || fail "tmux.conf com erro em inglês"
  [ "$(tm show -gv @mt-msg-reload)|$(tm show -gv @mt-title-help)" = 'tmux.conf reloaded| tmux shortcuts ' ] || fail "textos do tmux.conf em inglês"
  ok "idioma da paleta e do guia"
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
  cp "$REPO"/kitty/*.conf "$REPO"/kitty/*.py "$T/.config/kitty/"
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
import runpy
assert o.tab_bar_style == 'custom' and callable(runpy.run_path('$T/.config/kitty/tab_bar.py')['draw_tab'])
assert str(o.background) == 'Color(40, 42, 54)' or tuple(o.background) == (40, 42, 54), o.background
" || fail "kitty.conf"
  # A dica do kitty_mod abre a paleta, no idioma certo, e o atalho continua listado como command_palette.
  kitty +runpy "
import runpy
from kitty.config import load_config
from kitty.constants import version
if tuple(version) >= (0, 46):
    from kittens.command_palette.main import collect_keys_data
    k = runpy.run_path('$T/.config/kitty/palette.py')
    for env, esperado in [
        ({'LANG': 'pt_BR.UTF-8'}, 'pt'),
        ({'LANG': 'en_US.UTF-8'}, 'en'),
        ({'LANG': 'fr_FR.UTF-8'}, 'en'),
        ({}, 'en'),
        ({'LC_ALL': 'pt_BR.UTF-8', 'LC_MESSAGES': 'en_US.UTF-8', 'LANG': 'en_US.UTF-8'}, 'pt'),
        ({'LC_MESSAGES': 'en_US.UTF-8', 'LANG': 'pt_BR.UTF-8'}, 'en'),
        ({'LANG': 'en_US.UTF-8', 'LANGUAGE': 'fr:pt_BR'}, 'pt'),
        ({'LANG': 'C.UTF-8', 'LANGUAGE': 'pt_BR'}, 'en'),
    ]:
        assert k['detect_lang'](env) == esperado, (env, esperado)
    opts = load_config('$T/.config/kitty/kitty.conf')
    assert k['add_hint'](collect_keys_data(opts), 'Ctrl+Shift')['category_order'][''][0] == 'Tip'
    for lang, titulo in [('pt', 'Dica'), ('en', 'Tip')]:
        d = k['add_hint'](collect_keys_data(opts), 'Ctrl+Shift', lang=lang)
        cats = d['modes']['']
        assert d['category_order'][''][0] == titulo, d['category_order']
        dica = cats[titulo][0]
        assert dica['key'] == 'kitty_mod = Ctrl+Shift', dica
        pal = [b['key'] for bs in cats.values() for b in bs if b['action'] == 'command_palette']
        assert pal == ['ctrl+shift+f3'], pal
        # Os splits ficam logo abaixo da dica e ativam o layout splits antes de agir.
        d = k['add_hint'](k['add_splits'](collect_keys_data(opts), opts.enabled_layouts, lang), 'Ctrl+Shift', lang)
        assert d['category_order'][''][:2] == [titulo, k['TEXTS'][lang]['splits_title']], d['category_order']
        splits = d['modes'][''][d['category_order'][''][1]]
        assert splits[0]['action_display'] == {'pt': 'Split lado a lado', 'en': 'Split side by side'}[lang], splits
        assert [b['key'] for b in splits] == ['kitty_mod+d', 'kitty_mod+i', 'kitty_mod+y'], splits
        todos = [b['definition'] for bs in d['modes'][''].values() for b in bs]
        assert all(todos.count(b['definition']) == 1 for b in splits), splits
        assert all(d['modes'][''][c] for c in d['category_order'][''])
        for b, fim in zip(splits, ['--location=vsplit --cwd=current', '--location=hsplit --cwd=current', 'layout_action rotate'], strict=True):
            assert b['definition'].startswith('combine : goto_layout splits : ') and b['definition'].endswith(fim), b
            assert b['alias'] and len(opts.alias_map.resolve_aliases(b['definition'])) == 2, b
    assert len(k['add_splits'](collect_keys_data(opts), ['tall'])['category_order']['']) == len(collect_keys_data(opts)['category_order'][''])
    # A caixa da paleta fica no centro, cabe na área e some em janelas minúsculas.
    box = k['centered_box']
    assert box((0, 0, 2000, 1000), (10, 20)) == (500, 220, 100, 28, 10), box((0, 0, 2000, 1000), (10, 20))
    x, y, cols, rows, pad = box((0, 30, 700, 450), (10, 20))
    assert x >= pad and y >= 30 + pad and x + cols * 10 + pad <= 700 and y + rows * 20 + pad <= 450
    assert box((0, 0, 300, 200), (10, 20)) is None
    k['float_palette'](None, object())  # Falha interna não pode impedir a paleta de abrir.
    if tuple(version) >= (0, 49):
        # Avisa se uma versão nova do kitty mudar o que a paleta flutuante usa.
        k['Floating'](None, None, None)
        from kitty.tabs import Tab
        from kitty.window import Window
        assert all(hasattr(Tab, n) for n in ('relayout', 'relayout_borders', 'active_window_changed'))
        assert all(hasattr(Window, n) for n in ('set_geometry', 'set_visible_in_layout', 'update_effective_padding'))
" || fail "dica do kitty_mod, splits e posição da paleta"
  ok "kitty"
else
  skip "kitty (kitty não instalado)"
fi
