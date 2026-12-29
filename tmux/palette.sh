#!/usr/bin/env bash
# =============================================================================
# Paleta de comandos do tmux, no espirito do Ctrl+Shift+P do VSCode.
#
# A lista sai do proprio tmux (list-keys -N), entao a paleta acompanha o que
# estiver na config: nao existe uma segunda lista para manter em dia. Aparece
# toda acao que tenha nota -N nas tabelas prefix e root; as ligacoes de mouse,
# que nao tem nota, ficam de fora sozinhas. Os textos seguem o idioma do
# sistema; as notas -N conhecidas sao traduzidas so na exibicao.
#
# Uso: palette.sh            abre a paleta
#      palette.sh --cmd T K  imprime o comando da tecla K na tabela T
#                                    (usado pelo preview do fzf)
#      palette.sh --list     imprime a lista de acoes
#      palette.sh --conf     grava no tmux os textos traduzidos do tmux.conf
# =============================================================================
set -uo pipefail

export PATH="$HOME/.local/bin:$PATH"

# -----------------------------------------------------------------------------
# Idioma
# Para adicionar um idioma: inclua o codigo em IDIOMAS e crie a funcao
# idioma_<codigo> com os mesmos textos. TRAD traduz cada nota -N pelo texto
# exato; notas desconhecidas aparecem como estao. Use so ASCII nas notas,
# porque o printf do bash alinha por bytes.
# -----------------------------------------------------------------------------
IDIOMAS="pt en"
declare -A TRAD=()

idioma_pt() {
  local n
  T_TITULO=' Paleta de comandos '
  T_CABECALHO='Enter executa  ·  Esc cancela'
  T_SEM_FZF=$'\n  fzf nao encontrado no PATH.\n  Instale em: https://github.com/junegunn/fzf\n\n  (qualquer tecla fecha)\n'
  T_RECARREGADO='tmux.conf recarregado'
  T_GUIA=' Atalhos tmux '
  # Notas padrao do tmux (3.2a e 3.8a).
  TRAD=(
    ["Send the prefix key"]="Enviar a tecla de prefixo"
    ["Rotate through the panes"]="Girar os quadros de posicao"
    ["Rotate through the panes in reverse"]="Girar os quadros no sentido inverso"
    ["Suspend the current client"]="Suspender o cliente atual"
    ["Select next layout"]="Proximo layout"
    ["Break pane to a new window"]="Mover quadro para uma nova aba"
    ["Split window vertically"]="Split em cima/embaixo"
    ["Split window horizontally"]="Split lado a lado"
    ["List all paste buffers"]="Listar todos os buffers de copia"
    ["Rename current session"]="Renomear sessao atual"
    ["Kill current window"]="Fechar aba atual"
    ["Prompt for window index to select"]="Perguntar o numero da aba a abrir"
    ["Switch to previous client"]="Ir para a sessao anterior"
    ["Switch to next client"]="Ir para a proxima sessao"
    ["Switch to the last client"]="Ir para a ultima sessao"
    ["Rename current window"]="Renomear aba atual"
    ["Delete the most recent paste buffer"]="Apagar o buffer de copia mais recente"
    ["Move the current window"]="Mover a aba atual"
    ["Describe key binding"]="Descrever um atalho"
    ["Prompt for a command"]="Digitar um comando"
    ["Move to the previously active pane"]="Voltar ao quadro anterior"
    ["Choose a paste buffer from a list"]="Escolher um buffer de copia na lista"
    ["List key bindings"]="Listar atalhos"
    ["Customize options"]="Personalizar opcoes"
    ["Choose a client from a list"]="Escolher um cliente na lista"
    ["Choose and detach a client from a list"]="Escolher um cliente para desconectar"
    ["Spread panes out evenly"]="Distribuir os quadros por igual"
    ["Clear the marked pane"]="Limpar a marcacao do quadro"
    ["Enter copy mode"]="Entrar no modo copia"
    ["Paste the most recent paste buffer"]="Colar o buffer de copia mais recente"
    ["Create a new window"]="Criar nova aba"
    ["Detach the current client"]="Desconectar do tmux (detach)"
    ["Search for a pane"]="Buscar um quadro"
    ["Display window information"]="Mostrar informacoes da aba"
    ["Select the previously current window"]="Voltar a ultima aba"
    ["Toggle the marked pane"]="Marcar ou desmarcar o quadro"
    ["Select the next window"]="Ir para a proxima aba"
    ["Select the next pane"]="Ir para o proximo quadro"
    ["Select the previous window"]="Ir para a aba anterior"
    ["Display pane numbers"]="Mostrar os numeros dos quadros"
    ["Redraw the current client"]="Redesenhar a tela"
    ["Choose a session from a list"]="Escolher uma sessao na lista"
    ["Show a clock"]="Mostrar relogio"
    ["Choose a window from a list"]="Escolher uma aba na lista"
    ["Kill the active pane"]="Fechar o quadro atual"
    ["Zoom the active pane"]="Zoom no quadro atual"
    ["Swap the active pane with the pane above"]="Trocar com o quadro anterior"
    ["Swap the active pane with the pane below"]="Trocar com o proximo quadro"
    ["Show messages"]="Mostrar mensagens"
    ["Reset so the visible part of the window follows the cursor"]="Fazer a area visivel seguir o cursor"
    ["Enter copy mode and scroll up"]="Entrar no modo copia e rolar para cima"
    ["Select the pane above the active pane"]="Ir para o quadro acima"
    ["Select the pane below the active pane"]="Ir para o quadro abaixo"
    ["Select the pane to the left of the active pane"]="Ir para o quadro a esquerda"
    ["Select the pane to the right of the active pane"]="Ir para o quadro a direita"
    ["Set the even-horizontal layout"]="Layout lado a lado por igual"
    ["Set the even-vertical layout"]="Layout empilhado por igual"
    ["Set the main-horizontal layout"]="Layout com quadro principal em cima"
    ["Set the main-vertical layout"]="Layout com quadro principal a esquerda"
    ["Select the tiled layout"]="Layout em grade"
    ["Set the main-horizontal-mirrored layout"]="Layout com quadro principal embaixo"
    ["Set the main-vertical-mirrored layout"]="Layout com quadro principal a direita"
    ["Select the next window with an alert"]="Proxima aba com alerta"
    ["Select the previous window with an alert"]="Aba anterior com alerta"
    ["Resize the pane up by 5"]="Redimensionar quadro para cima em 5"
    ["Resize the pane down by 5"]="Redimensionar quadro para baixo em 5"
    ["Resize the pane left by 5"]="Redimensionar quadro para a esquerda em 5"
    ["Resize the pane right by 5"]="Redimensionar quadro para a direita em 5"
    ["Resize the pane up"]="Redimensionar quadro para cima"
    ["Resize the pane down"]="Redimensionar quadro para baixo"
    ["Resize the pane left"]="Redimensionar quadro para a esquerda"
    ["Resize the pane right"]="Redimensionar quadro para a direita"
    ["Move the visible part of the window up"]="Mover a area visivel da aba para cima"
    ["Move the visible part of the window down"]="Mover a area visivel da aba para baixo"
    ["Move the visible part of the window left"]="Mover a area visivel da aba para a esquerda"
    ["Move the visible part of the window right"]="Mover a area visivel da aba para a direita"
    ["Switch to a window"]="Alternar para uma aba"
    ["Switch to a session"]="Alternar para uma sessao"
    ["New floating pane"]="Novo quadro flutuante"
    ["Display window menu"]="Mostrar menu da aba"
    ["Display pane menu"]="Mostrar menu do quadro"
    ["Toggle pane between floating and tiled"]="Alternar quadro entre flutuante e fixo"
    ["Change the pane title"]="Alterar o titulo do quadro"
    ["Move a floating pane"]="Mover um quadro flutuante"
  )
  for n in {0..9}; do TRAD["Select window $n"]="Ir para a aba $n"; done
}

idioma_en() {
  local n
  T_TITULO=' Command palette '
  T_CABECALHO='Enter runs  ·  Esc cancels'
  T_SEM_FZF=$'\n  fzf not found in PATH.\n  Install it from: https://github.com/junegunn/fzf\n\n  (press any key to close)\n'
  T_RECARREGADO='tmux.conf reloaded'
  T_GUIA=' tmux shortcuts '
  # Notas do tmux.conf deste projeto.
  TRAD=(
    ["Recarregar config"]="Reload config"
    ["Guia de atalhos (Cheatsheet)"]="Shortcut guide (Cheatsheet)"
    ["Lista bruta de teclas"]="Raw key list"
    ["Paleta de comandos"]="Command palette"
    ["Pasta e processo da aba"]="Window folder and process"
    ["Nova aba"]="New window"
    ["Proxima aba"]="Next window"
    ["Aba anterior"]="Previous window"
    ["Ultima aba"]="Last window"
    ["Relogio"]="Clock"
    ["Aba anterior (sem prefixo)"]="Previous window (no prefix)"
    ["Proxima aba (sem prefixo)"]="Next window (no prefix)"
    ["Split lado a lado"]="Split side by side"
    ["Split em cima/embaixo"]="Split top/bottom"
    ["Split lado a lado (classico)"]="Split side by side (classic)"
    ["Split em cima/embaixo (classico)"]="Split top/bottom (classic)"
    ["Quadro a esquerda"]="Pane to the left"
    ["Quadro abaixo"]="Pane below"
    ["Quadro acima"]="Pane above"
    ["Quadro a direita"]="Pane to the right"
    ["Encolher quadro a esquerda"]="Resize pane left"
    ["Encolher quadro abaixo"]="Resize pane down"
    ["Encolher quadro acima"]="Resize pane up"
    ["Encolher quadro a direita"]="Resize pane right"
  )
  for n in {1..9}; do TRAD["Ir para a aba $n (sem prefixo)"]="Go to window $n (no prefix)"; done
}

# Mesmas regras do kitty/palette.py e do show-cheatsheet.sh.
detecta_idioma() {
  local base=${LC_ALL:-${LC_MESSAGES:-${LANG:-}}} cand cod suportado
  local -a cands=()
  IDIOMA=en
  # Como no gettext, o locale C ignora LANGUAGE.
  case $base in '' | C | POSIX | C.*) return 0 ;; esac
  [ -z "${LANGUAGE:-}" ] || IFS=: read -r -a cands <<<"$LANGUAGE"
  cands+=("$base")
  for cand in "${cands[@]}"; do
    cod=${cand%%[_.@-]*}
    cod=${cod,,}
    for suportado in $IDIOMAS; do
      [ "$cod" = "$suportado" ] && { IDIOMA=$cod; return 0; }
    done
  done
}

detecta_idioma
"idioma_$IDIOMA"

if [ "${1:-}" = "--conf" ]; then
  tmux set -g @mt-msg-reload "$T_RECARREGADO" \; set -g @mt-title-help "$T_GUIA"
  exit
fi

US=$'\x1f'   # separa o texto visivel dos campos internos (tabela e tecla)

# O tmux 3.7+ aceita list-keys -F e mudou a saida padrao; versoes antigas nao.
FORMATO=0
tmux list-keys -F x -T prefix >/dev/null 2>&1 && FORMATO=1

# Devolve so o comando tmux ligado a <tabela> <tecla>.
cmd_da_tecla() {
  local tabela=$1 tecla=$2 linha resto k
  if [ "$FORMATO" = 1 ]; then
    while IFS="$US" read -r k resto; do
      [ "$k" = "$tecla" ] && { printf '%s' "$resto"; return 0; }
    done < <(tmux list-keys -T "$tabela" -F "#{key_string}$US#{key_command}" 2>/dev/null)
    return 1
  fi
  # list-keys de uma tecla so imprime: bind-key [flags] -T <tabela> <tecla> <comando>
  linha=$(tmux list-keys -T "$tabela" "$tecla" 2>/dev/null) || return 1
  [ -n "$linha" ] || return 1
  resto=${linha#*"-T $tabela "}
  printf '%s' "${resto#* }"
}

# Lista "<tecla><US><nota>" das acoes com nota.
notas_da_tabela() {
  local tabela=$1 linha tecla nota
  if [ "$FORMATO" = 1 ]; then
    tmux list-keys -N -T "$tabela" -F "#{key_string}$US#{key_note}" 2>/dev/null
    return
  fi
  while IFS= read -r linha; do
    [ -n "$linha" ] || continue
    tecla=${linha%%[[:space:]]*}
    nota=${linha#"$tecla"}
    nota=${nota#"${nota%%[![:space:]]*}"}
    printf '%s%s%s\n' "$tecla" "$US" "$nota"
  done < <(tmux list-keys -N -T "$tabela" 2>/dev/null)
}

if [ "${1:-}" = "--cmd" ]; then
  cmd_da_tecla "${2:-}" "${3:-}"
  exit 0
fi

if ! command -v fzf >/dev/null 2>&1; then
  printf '%s' "$T_SEM_FZF"
  read -rsn1
  exit 1
fi

# Uma linha por acao: "<descricao> <atalho>" + tabela + tecla escondidos.
monta_lista() {
  local tabela tecla nota atalho prefixo
  prefixo=$(tmux show-options -gv prefix)
  for tabela in prefix root; do
    while IFS="$US" read -r tecla nota; do
      [ -n "$nota" ] || continue
      nota=${TRAD[$nota]:-$nota}
      if [ "$tabela" = prefix ]; then
        atalho="$prefixo $tecla"
      else
        atalho="$tecla"
      fi
      printf '%-44s %-12s%s%s%s%s\n' "$nota" "$atalho" "$US" "$tabela" "$US" "$tecla"
    done < <(notas_da_tabela "$tabela")
  done
}

if [ "${1:-}" = "--list" ]; then
  monta_lista
  exit 0
fi

escolha=$(monta_lista | sort -f | fzf \
  --delimiter="$US" --with-nth=1 \
  --layout=reverse --info=inline --border=rounded \
  --border-label="$T_TITULO" \
  --prompt='  ' --pointer='>' \
  --header="$T_CABECALHO" --header-first \
  --preview "'$0' --cmd {2} {3}" \
  --preview-window='down,3,wrap,border-top' \
  --color='bg+:#44475a,fg+:#f8f8f2,gutter:-1,border:#6272a4,label:#bd93f9,prompt:#50fa7b,pointer:#ff79c6,header:#6272a4,info:#bd93f9,hl:#ff79c6,hl+:#ff79c6') || exit 0

[ -n "$escolha" ] || exit 0

resto=${escolha#*"$US"}
tabela=${resto%%"$US"*}
tecla=${escolha##*"$US"}

comando=$(cmd_da_tecla "$tabela" "$tecla") || exit 0
[ -n "$comando" ] || exit 0

# O comando vai para um arquivo e roda via source-file: assim o tmux faz o
# parsing com as regras dele e nenhuma aspa da config precisa ser reescapada.
# run-shell -b adia a execucao para depois que este popup fechar, senao acoes
# que abrem popup ou menu (a lista de atalhos, por exemplo) colidiriam com ele.
arquivo=$(mktemp "${TMPDIR:-/tmp}/tmux-paleta.XXXXXX")
printf '%s\n' "$comando" >"$arquivo"
tmux run-shell -b "sleep 0.15; tmux source-file '$arquivo'; rm -f '$arquivo'"
