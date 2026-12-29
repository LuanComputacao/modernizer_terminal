#!/usr/bin/env bash
# Define o kitty como terminal padrão e cria o atalho Ctrl+Alt+T se ele estiver livre.
# Uso: desktop.sh            aplica os ajustes
#      desktop.sh --check    só confere, sem alterar nada
set -uo pipefail

CHECK=0
[ "${1:-}" = --check ] && CHECK=1
CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
DATA="${XDG_DATA_HOME:-$HOME/.local/share}"
KITTY="$(command -v kitty || true)"
[ -x "$HOME/.local/bin/kitty" ] && KITTY="$HOME/.local/bin/kitty"
RC=0

has()  { command -v "$1" >/dev/null 2>&1; }
ok()   { echo "  ✔ $*"; }
bad()  { echo "  ! $*"; RC=1; }
note() { echo "  → $*"; }

[ -n "$KITTY" ] || { bad "kitty não encontrado"; exit 1; }

case "${XDG_CURRENT_DESKTOP:-}" in
  *Cinnamon*|*X-Cinnamon*) DE=cinnamon ;;
  *MATE*) DE=mate ;;
  *KDE*) DE=kde ;;
  *XFCE*) DE=xfce ;;
  *GNOME*|*Budgie*|*Unity*) DE=gnome ;;
  *) DE=other ;;
esac

# Aceita <Control><Alt>t, <Primary><Alt>T, <Alt><Ctrl>t etc.
CTRL='<(control|ctrl|ctl|primary)>'
COMBO="(${CTRL}<alt>|<alt>${CTRL})t"
has_combo() { grep -qiE "(^|['/ ])${COMBO}([' ]|\$)"; }

gs_has() { gsettings list-keys "$1" 2>/dev/null | grep -qx "$2"; }
gs_get() { gsettings get "$1" "$2" 2>/dev/null; }
gs_set() { gsettings set "$1" "$2" "$3"; }

# Acrescenta um item a uma lista do gsettings.
gs_append() {
  local cur; cur="$(gs_get "$1" "$2")"
  case "$cur" in *"'$3'"*) return 0 ;; esac
  cur="${cur#@as }"
  if [ "$cur" = "[]" ]; then gs_set "$1" "$2" "['$3']"
  else gs_set "$1" "$2" "${cur%]}, '$3']"; fi
}

# ------------------------------------------------------------ terminal padrão
# Coloca kitty.desktop no topo de uma lista do xdg-terminal-exec.
prefer_kitty() {
  local f=$1
  mkdir -p "$(dirname "$f")"
  { echo kitty.desktop; [ -f "$f" ] && grep -vx 'kitty.desktop' "$f"; true; } >"$f.tmp" && mv "$f.tmp" "$f"
}

default_schema() {
  case "$DE" in
    gnome) echo org.gnome.desktop.default-applications.terminal ;;
    cinnamon) echo org.cinnamon.desktop.default-applications.terminal ;;
    mate) echo org.mate.applications-terminal ;;
  esac
}

KWRITE="" KREAD=""
if has kwriteconfig6; then KWRITE=kwriteconfig6 KREAD=kreadconfig6
elif has kwriteconfig5; then KWRITE=kwriteconfig5 KREAD=kreadconfig5; fi

set_default() {
  local f s
  prefer_kitty "$CFG/xdg-terminals.list"
  # Listas específicas do ambiente têm prioridade sobre a geral.
  for f in "$CFG"/*-xdg-terminals.list; do [ -f "$f" ] && prefer_kitty "$f"; done

  s="$(default_schema)"
  if [ -n "$s" ] && gs_has "$s" exec; then
    gs_set "$s" exec "$KITTY" && gs_set "$s" exec-arg -- || return 1
  fi
  case "$DE" in
    kde)
      [ -n "$KWRITE" ] || return 1
      "$KWRITE" --file kdeglobals --group General --key TerminalApplication "$KITTY" &&
        "$KWRITE" --file kdeglobals --group General --key TerminalService kitty.desktop || return 1 ;;
    xfce)
      mkdir -p "$DATA/xfce4/helpers" "$CFG/xfce4"
      cat >"$DATA/xfce4/helpers/kitty.desktop" <<EOF
[Desktop Entry]
Version=1.0
Encoding=UTF-8
Type=X-XFCE-Helper
Name=kitty
Icon=utilities-terminal
X-XFCE-Category=TerminalEmulator
X-XFCE-Commands=$KITTY;
X-XFCE-CommandsWithParameter=$KITTY -- %s;
EOF
      f="$CFG/xfce4/helpers.rc"
      { [ -f "$f" ] && grep -v '^TerminalEmulator=' "$f"; echo TerminalEmulator=kitty; } >"$f.tmp" && mv "$f.tmp" "$f" ;;
  esac
  return 0
}

current_default() {
  local s cur=""
  s="$(default_schema)"
  if [ -n "$s" ] && gs_has "$s" exec; then cur="$(gs_get "$s" exec | tr -d "'")"; fi
  case "$DE" in
    kde) [ -n "$KREAD" ] && cur="$("$KREAD" --file kdeglobals --group General --key TerminalApplication)" ;;
    xfce) cur="$(sed -n 's/^TerminalEmulator=//p' "$CFG/xfce4/helpers.rc" 2>/dev/null)" ;;
  esac
  # Em versões novas do GNOME vale a lista do xdg-terminal-exec.
  if [ -z "$cur" ] || { [ "$DE" = gnome ] && has xdg-terminal-exec; }; then
    cur="$(grep -m1 -v '^[#/]' "$CFG/xdg-terminals.list" 2>/dev/null)"
  fi
  echo "$cur"
}

[ "$CHECK" = 1 ] || set_default || bad "Não consegui definir o terminal padrão"
cur="$(current_default)"
case "$cur" in
  *kitty*) ok "kitty é o terminal padrão" ;;
  *) bad "kitty não é o terminal padrão (atual: ${cur:-não definido})" ;;
esac

# ------------------------------------------------------------ Ctrl+Alt+T
# combo_owner → descreve quem usa Ctrl+Alt+T; vazio se estiver livre.
combo_owner() {
  local p c
  case "$DE" in
    gnome)
      gs_get org.gnome.settings-daemon.plugins.media-keys terminal | has_combo && { echo "terminal padrão do sistema"; return; }
      for p in $(gs_get org.gnome.settings-daemon.plugins.media-keys custom-keybindings | tr -d "[],'"); do
        [ "$p" = "@as" ] && continue
        c="org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:$p"
        gs_get "$c" binding | has_combo && { gs_get "$c" command | tr -d "'"; return; }
      done
      gsettings list-recursively 2>/dev/null | grep -E '^org\.gnome\.(desktop\.wm|shell|settings-daemon|mutter)' | has_combo && echo "outro atalho do sistema" ;;
    cinnamon)
      gs_get org.cinnamon.desktop.keybindings.media-keys terminal | has_combo && { echo "terminal padrão do sistema"; return; }
      for p in $(gs_get org.cinnamon.desktop.keybindings custom-list | tr -d "[],'"); do
        c="org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/$p/"
        gs_get "$c" binding | has_combo && { gs_get "$c" command | tr -d "'"; return; }
      done
      gsettings list-recursively 2>/dev/null | grep '^org\.cinnamon' | has_combo && echo "outro atalho do sistema" ;;
    mate)
      gs_get org.mate.Marco.global-keybindings run-command-terminal | has_combo && { echo "terminal padrão do sistema"; return; }
      { gsettings list-recursively 2>/dev/null | grep '^org\.mate'; dconf dump /org/mate/ 2>/dev/null; } | has_combo && echo "outro atalho do sistema" ;;
    kde)
      # Só o primeiro campo depois do "=" é o atalho ativo.
      p="$(awk -F= '/^\[/ {g=$0} /^[^\[]*=/ {split($2,a,","); if (a[1] ~ /(^|\\t)Ctrl\+Alt\+T(\\t|$)/) print g" "$1}' "$CFG/kglobalshortcutsrc" 2>/dev/null | head -n1)"
      if [ -n "$p" ]; then echo "$p"; return; fi
      # O Konsole registra esse atalho por padrão.
      if [ -f /usr/share/kglobalaccel/org.kde.konsole.desktop ] && ! grep -q 'org.kde.konsole.desktop' "$CFG/kglobalshortcutsrc" 2>/dev/null; then
        echo "Konsole"
      fi ;;
    xfce)
      p=/commands/default
      [ "$(xfconf-query -c xfce4-keyboard-shortcuts -p /commands/custom/override 2>/dev/null)" = true ] && p=/commands/custom
      xfconf-query -c xfce4-keyboard-shortcuts -lv 2>/dev/null | grep -E "^($p|/xfwm4)/" | grep -iE "/${COMBO} " | awk '{$1=""; print substr($0,2)}' | head -n1 ;;
  esac
  return 0
}

add_combo() {
  local base c
  case "$DE" in
    gnome)
      base=/org/gnome/settings-daemon/plugins/media-keys/custom-keybindings/modernizer-kitty/
      c="org.gnome.settings-daemon.plugins.media-keys.custom-keybinding:$base"
      gs_set "$c" name "Abrir o kitty" && gs_set "$c" command "$KITTY" && gs_set "$c" binding '<Control><Alt>t' &&
        gs_append org.gnome.settings-daemon.plugins.media-keys custom-keybindings "$base" ;;
    cinnamon)
      c="org.cinnamon.desktop.keybindings.custom-keybinding:/org/cinnamon/desktop/keybindings/custom-keybindings/custom-kitty/"
      gs_set "$c" name "Abrir o kitty" && gs_set "$c" command "$KITTY" && gs_set "$c" binding "['<Primary><Alt>t']" &&
        gs_append org.cinnamon.desktop.keybindings custom-list custom-kitty ;;
    mate)
      # O MATE tem um único atalho de terminal; não substituo um que já exista.
      case "$(gs_get org.mate.Marco.global-keybindings run-command-terminal)" in
        "'disabled'"|"''") gs_set org.mate.Marco.global-keybindings run-command-terminal '<Control><Alt>t' ;;
        *) return 1 ;;
      esac ;;
    kde)
      [ "$KWRITE" = kwriteconfig6 ] || return 1
      "$KWRITE" --file kglobalshortcutsrc --group services --group kitty.desktop --key _launch Ctrl+Alt+T &&
        note "Saia da sessão e entre de novo para ativar o atalho." ;;
    xfce)
      xfconf-query -c xfce4-keyboard-shortcuts -n -t string -p '/commands/custom/<Primary><Alt>t' -s "$KITTY" ;;
  esac
}

if [ "$DE" = other ]; then
  bad "Não sei configurar atalhos em '${XDG_CURRENT_DESKTOP:-este ambiente}'"
  note "Nas configurações de teclado, associe Ctrl+Alt+T ao comando: $KITTY"
  exit 1
fi

owner="$(combo_owner)"
if [ -z "$owner" ] && [ "$CHECK" = 0 ]; then
  if add_combo; then ok "Atalho Ctrl+Alt+T criado para abrir o kitty"
  else bad "Não consegui criar o atalho Ctrl+Alt+T"; note "Nas configurações de teclado, associe Ctrl+Alt+T ao comando: $KITTY"; fi
  exit $RC
fi
case "$owner" in
  "") bad "O atalho Ctrl+Alt+T não existe" ;;
  *kitty*|"terminal padrão do sistema"|*TerminalEmulator*) ok "Ctrl+Alt+T abre o terminal ($owner)" ;;
  *) note "Ctrl+Alt+T já é usado por: $owner. Mantive esse atalho." ;;
esac
exit $RC
