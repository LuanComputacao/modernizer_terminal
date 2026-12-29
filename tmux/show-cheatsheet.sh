#!/usr/bin/env python3
"""
Visualizador interativo do Cheatsheet do Tmux com cores Dracula TrueColor.
Suporta rolagem (↑/↓, j/k, PgUp/PgDn, g/G, Espaço) e fecha imediatamente
com 'Esc' ou 'q' (sem o bloqueio de Esc do less).
"""
import os
import re
import sys
import tty
import termios
import select
import shutil
import unicodedata

# Paleta Dracula (ANSI TrueColor)
RESET   = "\033[0m"
BOLD    = "\033[1m"
DIM     = "\033[2m"
PURPLE  = "\033[38;2;189;147;249m"
PINK    = "\033[38;2;255;121;198m"
CYAN    = "\033[38;2;139;233;253m"
GREEN   = "\033[38;2;80;250;123m"
YELLOW  = "\033[38;2;241;250;140m"
COMMENT = "\033[38;2;98;114;164m"
FG      = "\033[38;2;248;248;242m"
BG_BAR  = "\033[48;2;68;71;90m"
BG_PILL = "\033[48;2;40;42;54m"


def colorize_line(raw: str, width: int) -> str:
    line = raw.rstrip("\r\n")
    stripped = line.strip()

    if not stripped:
        return ""

    # Comentários / cabeçalho inicial
    if stripped.startswith("#"):
        text = stripped.lstrip("# ").strip()
        if text.startswith("===="):
            return f"  {COMMENT}{'─' * min(width - 4, 86)}{RESET}"
        return f"  {COMMENT}{text}{RESET}"

    # Título de seção: [NOME DA SEÇÃO]
    if stripped.startswith("[") and stripped.endswith("]"):
        title = stripped[1:-1]
        rule_len = max(4, min(width - len(title) - 8, 86 - len(title) - 4))
        return f"  {BOLD}{PURPLE}▍ {title}{RESET} {COMMENT}{'─' * rule_len}{RESET}"

    # Linha de atalho: "  <teclas>   [*] <descrição>"
    m = re.match(r"^(\s{2})(.+?)(\s{3,})(\*\s+)?(.*)$", line)
    if m:
        indent, keys, gap, star, desc = m.groups()
        # Destaca modificadores (Ctrl-b, Alt) em rosa, conectores em cinza e teclas em ciano
        keys_colored = f"{BOLD}{CYAN}{keys}{RESET}"
        keys_colored = re.sub(
            r"\b(Ctrl-b|Alt|Ctrl-[ud])\b",
            f"{BOLD}{PINK}\\1{CYAN}",
            keys_colored,
        )
        keys_colored = re.sub(
            r"(\s+/\s+|\s+ou\s+)",
            f"{RESET}{COMMENT}\\1{BOLD}{CYAN}",
            keys_colored,
        )
        key_col = f"{indent}{keys_colored}{gap}"

        # Destaca trechos entre parênteses na descrição
        desc_colored = re.sub(
            r"(\([^)]+\))",
            f"{COMMENT}\\1{RESET}{FG}",
            desc,
        )
        if star:
            return f"{key_col}{BOLD}{GREEN}★ {RESET}{FG}{desc_colored}{RESET}"
        return f"{key_col}{FG}{desc_colored}{RESET}"

    return f"{FG}{line}{RESET}"


def load_lines(filepath: str, width: int) -> list:
    if not os.path.isfile(filepath):
        return [f"  {PINK}Arquivo não encontrado: {filepath}{RESET}"]
    with open(filepath, "r", encoding="utf-8") as f:
        return [colorize_line(l, width) for l in f.readlines()]


def read_key(fd: int) -> str:
    ch = os.read(fd, 1).decode("utf-8", errors="ignore")
    if ch == "\x1b":
        # Aguarda 25ms para diferenciar tecla Esc pura de sequências (setas, PgUp, etc.)
        if select.select([fd], [], [], 0.025)[0]:
            seq = os.read(fd, 8).decode("utf-8", errors="ignore")
            return "\x1b" + seq
        return "ESC"
    return ch


# Sequências ANSI: CSI (cores), OSC (links) e escapes de dois caracteres.
ANSI_RE = re.compile(r"(\x1b\[[0-?]*[ -/]*[@-~]|\x1b\][^\x07\x1b]*(?:\x07|\x1b\\)|\x1b[@-Z\\-_])")
ELLIPSIS = "…"


def char_width(ch: str) -> int:
    """Colunas ocupadas por um caractere no terminal."""
    if unicodedata.combining(ch) or unicodedata.category(ch) in ("Mn", "Me", "Cf", "Cc"):
        return 0
    return 2 if unicodedata.east_asian_width(ch) in ("W", "F") else 1


def cells(text: str):
    """Percorre o texto devolvendo (trecho, largura); ANSI tem largura 0."""
    prev = 0
    for i, part in enumerate(ANSI_RE.split(text)):
        if i % 2:
            yield part, 0
            continue
        for ch in part:
            w = char_width(ch)
            if ch == "\ufe0f" and prev == 1:
                w, prev = 1, 2  # seletor de emoji alarga o caractere anterior
            elif w:
                prev = w
            yield ch, w


def visible_width(text: str) -> int:
    return sum(w for _, w in cells(text))


def truncate(text: str, width: int) -> str:
    """Corta o texto em `width` colunas, preservando as sequências ANSI."""
    if visible_width(text) <= width:
        return text
    if width <= 0:
        return ""
    out, used = [], 0
    for part, w in cells(text):
        if used + w > width - 1:
            break
        out.append(part)
        used += w
    return "".join(out) + ELLIPSIS + RESET


def fit_bar(options: list, cols: int) -> str:
    """Monta uma barra de `cols` colunas com o primeiro par (esq, dir) que couber."""
    for left, right in options:
        pad = cols - visible_width(left) - visible_width(right)
        if pad >= 1:
            return f"{BG_BAR}{left}{RESET}{BG_BAR}{' ' * pad}{right}{RESET}"
    left = truncate(options[-1][0], cols)
    pad = cols - visible_width(left)
    return f"{BG_BAR}{left}{RESET}{BG_BAR}{' ' * pad}{RESET}"


def render(lines: list[str], offset: int, cols: int, rows: int) -> None:
    body_height = max(1, rows - 2)
    total = len(lines)
    max_off = max(0, total - body_height)
    offset = max(0, min(offset, max_off))

    out = ["\033[H"]  # cursor no topo

    # Barra superior: encurta a dica antes do título
    title = f"{BOLD}{PURPLE}"
    long_title = f"{title} ⌨  Guia de Atalhos do Tmux "
    short_title = f"{title} ⌨  Atalhos do Tmux "
    header = fit_bar(
        [
            (long_title, f"{GREEN} ★ = Mais úteis no dia a dia  ·  Alt-p abre a Paleta "),
            (long_title, f"{GREEN}★ = Mais úteis  ·  Alt-p Paleta "),
            (short_title, f"{GREEN}★ = Mais úteis  ·  Alt-p Paleta "),
            (short_title, f"{GREEN}★ = Mais úteis "),
            (short_title, ""),
            (f"{title} ⌨ Atalhos", ""),
        ],
        cols,
    )
    out.append(f"{header}\r\n")

    # Corpo
    visible = lines[offset : offset + body_height]
    for i in range(body_height):
        if i < len(visible):
            line = truncate(visible[i], cols)
            # Em alguns terminais, limpar após a última coluna apaga o caractere final.
            clear = "\033[K" if visible_width(line) < cols else ""
            out.append(f"{line}{clear}\r\n")
        else:
            out.append("\033[K\r\n")

    # Barra inferior (status + instruções de saída)
    if max_off > 0:
        pct = int(round((offset / max_off) * 100))
        span = f"{offset + 1}-{min(offset + body_height, total)}/{total}"
        pos_info = [f"{COMMENT} {span} ({pct}%) ", f"{COMMENT}{span} "]
    else:
        pos_info = [f"{COMMENT} {total} linhas "]

    close = f"{BOLD}{PINK} [Esc / q]{RESET}{BG_BAR}{FG} Fechar"
    scroll = f"{close}   {CYAN}[↑/↓ j/k]{FG} Rolar"
    page = f"{scroll}   {CYAN}[PgUp/PgDn]{FG} Página"
    full = f"{page}   {CYAN}[g/G]{FG} Topo/Fim"
    compact = f"{BOLD}{PINK} [q]{RESET}{BG_BAR}{FG} Fechar  {CYAN}[↑/↓]{FG} Rolar"
    options = [(left, right) for left in (full, page, scroll, compact, close) for right in pos_info]
    out.append(fit_bar(options + [(close, "")], cols))

    sys.stdout.write("".join(out))
    sys.stdout.flush()


def main() -> int:
    cheatsheet = os.path.join(os.path.dirname(os.path.abspath(__file__)), "cheatsheet.txt")
    if not sys.stdin.isatty() or not sys.stdout.isatty():
        cols = shutil.get_terminal_size((100, 40)).columns
        for line in load_lines(cheatsheet, cols):
            print(line)
        return 0

    fd = sys.stdin.fileno()
    old_settings = termios.tcgetattr(fd)
    offset = 0

    try:
        # Tela alternativa + ocultar cursor + habilitar mouse scroll
        sys.stdout.write("\033[?1049h\033[?25l\033[?1000h\033[?1006h\033[2J")
        sys.stdout.flush()
        tty.setraw(fd)

        while True:
            size = shutil.get_terminal_size((100, 40))
            cols, rows = size.columns, size.lines
            lines = load_lines(cheatsheet, cols)
            body_height = max(1, rows - 2)
            max_off = max(0, len(lines) - body_height)
            offset = max(0, min(offset, max_off))

            render(lines, offset, cols, rows)

            key = read_key(fd)
            if key in ("ESC", "q", "Q", "\x03", "\x04"):  # Esc, q, Ctrl-C, Ctrl-D
                break
            elif key in ("j", "\r", "\n", "\x1b[B", "\x1bOB"):
                offset += 1
            elif key in ("k", "\x1b[A", "\x1bOA"):
                offset -= 1
            elif key in (" ", "d", "\x04", "\x1b[6~"):  # Space, d, PgDn
                offset += max(1, body_height // 2)
            elif key in ("u", "b", "\x15", "\x1b[5~"):  # u, b, PgUp
                offset -= max(1, body_height // 2)
            elif key in ("g", "\x1b[H", "\x1b[1~"):
                offset = 0
            elif key in ("G", "\x1b[F", "\x1b[4~"):
                offset = max_off
            elif key.startswith("\x1b[<64;"):  # Mouse wheel up (SGR)
                offset -= 2
            elif key.startswith("\x1b[<65;"):  # Mouse wheel down (SGR)
                offset += 2
    finally:
        termios.tcsetattr(fd, termios.TCSADRAIN, old_settings)
        sys.stdout.write("\033[?1006l\033[?1000l\033[?25h\033[?1049l")
        sys.stdout.flush()

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
