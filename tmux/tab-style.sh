#!/usr/bin/env bash
# Aplica formato de abas por cima do Dracula (que so destaca a janela atual).
# O tmux.conf chama este script depois que o TPM terminou e antes do
# ~/.tmux.conf.local. Por isso aplica uma vez so, sem esperar nem reaplicar:
# esperar atrasaria o reload e reaplicar sobrescreveria o formato pessoal.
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

tmux set-option -g status-interval 1
tmux set-option -g window-status-separator " "
tmux set-window-option -g window-status-format "$inactive"
tmux set-window-option -g window-status-current-format "$active"
tmux set-window-option -g window-status-style "fg=${WHITE},bg=${BAR}"
tmux set-window-option -g window-status-current-style "fg=${DARK},bg=${PURPLE},bold"
tmux set-window-option -g window-status-activity-style "fg=${YELLOW},bg=${DARK},bold"
tmux set-window-option -g window-status-bell-style "fg=${YELLOW},bg=${DARK},bold"
