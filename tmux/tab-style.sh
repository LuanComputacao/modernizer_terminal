#!/usr/bin/env bash
# Aplica formato de abas por cima do Dracula (que so destaca a janela atual).
# O tema carrega em background via TPM, entao esperamos o formato dele
# aparecer e so entao sobrescrevemos — e repetimos ate o nosso formato
# permanecer (o Dracula pode chegar atrasado).
set -u

BAR="#44475a"
DARK="#282a36"
PURPLE="#bd93f9"
WHITE="#f8f8f2"
YELLOW="#f1fa8c"

# Pasta (basename, ou ~ se for o home). Se nao for o shell, tambem o processo.
folder="#{?#{==:#{pane_current_path},${HOME}},~,#{b:pane_current_path}}"
proc="#{?#{m/r:^(zsh|bash|fish|sh)$,#{pane_current_command}},, · #{pane_current_command}}"
# Uma aba renomeada com Ctrl-b , mantem o nome escolhido.
label="#I #{?automatic-rename,${folder}${proc},#W}#{?window_zoomed_flag, Z,}#{?window_bell_flag, !,}"

inactive="#[fg=${DARK},bg=${BAR}]#[fg=${WHITE},bg=${DARK}] ${label} #[fg=${DARK},bg=${BAR}]"
active="#[fg=${PURPLE},bg=${BAR}]#[fg=${DARK},bg=${PURPLE},bold] ${label} #[fg=${PURPLE},bg=${BAR}]"

current_fmt() {
  tmux show-window-options -gv window-status-current-format 2>/dev/null || true
}

ours_applied() {
  case "$(current_fmt)" in
    *bg=#bd93f9*) return 0 ;;
    *) return 1 ;;
  esac
}

dracula_applied() {
  case "$(current_fmt)" in
    *bg=#6272a4*|*bg=#bd93f9*) return 0 ;;
    *) return 1 ;;
  esac
}

apply() {
  tmux set-option -g status-interval 1
  tmux set-option -g window-status-separator " "
  tmux set-window-option -g window-status-format "$inactive"
  tmux set-window-option -g window-status-current-format "$active"
  tmux set-window-option -g window-status-style "fg=${WHITE},bg=${BAR}"
  tmux set-window-option -g window-status-current-style "fg=${DARK},bg=${PURPLE},bold"
  tmux set-window-option -g window-status-activity-style "fg=${YELLOW},bg=${DARK},bold"
  tmux set-window-option -g window-status-bell-style "fg=${YELLOW},bg=${DARK},bold"
}

# Espera o servidor e o Dracula (ou timeout ~5s)
i=0
while [ "$i" -lt 50 ]; do
  if dracula_applied; then
    break
  fi
  sleep 0.1
  i=$((i + 1))
done

apply

# Reaplica enquanto o Dracula ainda puder sobrescrever
i=0
while [ "$i" -lt 20 ]; do
  sleep 0.25
  if ours_applied; then
    sleep 0.5
    if ours_applied; then
      exit 0
    fi
  fi
  apply
  i=$((i + 1))
done
