# Modernizer Terminal — abas do kitty separadas por um espaço.
# Carregado por "tab_bar_style custom" no kitty.conf.
from kitty.tab_bar import as_rgb, draw_title

# Quadrados pixelados do Nerd Fonts (nf-ple-pixelated_squares_big).
LEFT = '\ue0c7'
RIGHT = '\ue0c6'
GAP = ' '


def draw_tab(draw_data, screen, tab, before, max_tab_length, index, is_last, extra_data):
    cur = screen.cursor
    tab_fg, tab_bg = cur.fg, cur.bg
    bar_bg = as_rgb(int(draw_data.default_bg))
    style = cur.bold, cur.italic

    gap = '' if is_last else GAP
    limit = before + max(max_tab_length - len(RIGHT) - len(gap), 3)

    cur.bold = cur.italic = False
    cur.fg, cur.bg = tab_bg, bar_bg
    screen.draw(LEFT)

    cur.bold, cur.italic = style
    cur.fg, cur.bg = tab_fg, tab_bg
    screen.draw(' ')
    draw_title(draw_data, screen, tab, index, max(limit - cur.x - 1, 1))
    cur.fg, cur.bg = tab_fg, tab_bg
    if cur.x > limit - 1:
        cur.x = limit - 2
        screen.draw('…')
    screen.draw(' ')

    cur.bold = cur.italic = False
    cur.fg, cur.bg = tab_bg, bar_bg
    screen.draw(RIGHT)
    end = cur.x
    if gap:
        screen.draw(gap)
    return end
