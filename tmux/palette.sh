#!/usr/bin/env bash
# =============================================================================
# Paleta de comandos do tmux, no espirito do Ctrl+Shift+P do VSCode.
#
# A lista sai do proprio tmux (list-keys -N), entao a paleta acompanha o que
# estiver na config: nao existe uma segunda lista para manter em dia. Aparece
# toda acao que tenha nota -N nas tabelas prefix e root; as ligacoes de mouse,
# que nao tem nota, ficam de fora sozinhas.
#
# Uso: palette.sh            abre a paleta
#      palette.sh --cmd T K  imprime o comando da tecla K na tabela T
#                                    (usado pelo preview do fzf)
#      palette.sh --list     imprime a lista de acoes
# =============================================================================
set -uo pipefail

export PATH="$HOME/.local/bin:$PATH"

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
  printf '\n  fzf nao encontrado no PATH.\n  Instale em: https://github.com/junegunn/fzf\n\n  (qualquer tecla fecha)\n'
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
  --border-label=' Paleta de comandos ' \
  --prompt='  ' --pointer='>' \
  --header='Enter executa  ·  Esc cancela' --header-first \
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
