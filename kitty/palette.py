# Modernizer Terminal — paleta de comandos do kitty com a dica do kitty_mod e os splits.
# Usa a paleta original do kitty, acrescenta essas opções no topo e a centraliza na janela.
import json
import os
import re

from kittens.tui.handler import result_handler

SELF = 'kitten palette.py'

# Mesmos comandos dos atalhos em kitty.conf; mude os dois juntos.
SPLITS = {
    'side': 'combine : goto_layout splits : launch --location=vsplit --cwd=current',
    'stack': 'combine : goto_layout splits : launch --location=hsplit --cwd=current',
    'rotate': 'combine : goto_layout splits : layout_action rotate',
}

# Textos por idioma. Para adicionar um idioma, basta uma nova entrada aqui.
TEXTS = {
    'pt': {
        'title': 'Dica',
        'action': 'Segure {mod} e aperte a outra tecla',
        'help': 'Nos atalhos abaixo, kitty_mod quer dizer {mod}.',
        'splits_title': 'Dividir a tela em painéis',
        'side': ('Split lado a lado', 'Abre um novo painel ao lado do atual, na mesma pasta.'),
        'stack': ('Split em cima/embaixo', 'Abre um novo painel abaixo do atual, na mesma pasta.'),
        'rotate': ('Girar o split', 'Alterna a divisão atual entre lado a lado e em cima/embaixo.'),
        'old_title': 'kitty desatualizado',
        'old_msg': 'A paleta de comandos precisa do kitty 0.46 ou mais novo.',
    },
    'en': {
        'title': 'Tip',
        'action': 'Hold {mod} and press the other key',
        'help': 'In the shortcuts below, kitty_mod means {mod}.',
        'splits_title': 'Split the screen into panes',
        'side': ('Split side by side', 'Open a new pane beside the current one, in the same folder.'),
        'stack': ('Split top/bottom', 'Open a new pane below the current one, in the same folder.'),
        'rotate': ('Rotate split', 'Switch the current split between side by side and top/bottom.'),
        'old_title': 'outdated kitty',
        'old_msg': 'The command palette requires kitty 0.46 or newer.',
    },
}


def main(args):
    pass


def detect_lang(env=None):
    """Escolhe o idioma suportado a partir do locale do sistema."""
    if env is None:
        env = os.environ
    base = env.get('LC_ALL') or env.get('LC_MESSAGES') or env.get('LANG') or ''
    # Como no gettext, o locale C ignora LANGUAGE.
    if base in ('', 'C', 'POSIX') or base.startswith('C.'):
        return 'en'
    language = env.get('LANGUAGE')
    candidates = (language.split(':') if language else []) + [base]
    for cand in candidates:
        code = re.split(r'[_.@-]', cand, maxsplit=1)[0].lower()
        if code in TEXTS:
            return code
    return 'en'


def add_hint(data, mod, lang='en'):
    """Acrescenta no topo da paleta a explicação do kitty_mod."""
    modes = data['modes']
    cats = modes.setdefault('', {})
    order = data['category_order'].setdefault('', list(cats))
    if '' not in data['mode_order']:
        data['mode_order'].insert(0, '')

    # Mostra este atalho com o nome original da ação.
    ours = [b for bs in cats.values() for b in bs if b.get('definition') == SELF]
    if ours:
        for name, bs in cats.items():
            for b in bs[:]:
                if b['action'] == 'command_palette' and not b['key']:
                    bs.remove(b)
                    for o in ours:
                        o['help'], o['long_help'] = b['help'], b['long_help']
        for o in ours:
            o['action'] = o['action_display'] = 'command_palette'

    text = TEXTS[lang]
    title = text['title']
    cats[title] = [{
        'key': f'kitty_mod = {mod}',
        'action': 'no_op',
        'action_display': text['action'].format(mod=mod),
        'definition': '',  # Enter só fecha a paleta.
        'help': text['help'].format(mod=mod),
        'long_help': '',
    }]
    order.insert(0, title)
    return data


def add_splits(data, layouts, lang='en'):
    """Acrescenta no topo da paleta as opções de split, com nomes claros."""
    # Respeita quem tirou o layout splits do enabled_layouts.
    if not any(x.split(':')[0] == 'splits' for x in layouts):
        return data
    text = TEXTS[lang]
    title = text['splits_title']
    cats, order = data['modes'][''], data['category_order']['']

    # Tira os atalhos da categoria original para mostrá-los aqui.
    keys = {}
    for cat, bs in list(cats.items()):
        for b in bs[:]:
            if b.get('definition') in SPLITS.values():
                keys.setdefault(b['definition'], b['key'])
                bs.remove(b)
        if not bs:
            del cats[cat]
            order.remove(cat)

    cats[title] = [{
        'key': keys.get(definition, ''),
        'action': 'combine',
        'action_display': text[name][0],
        'definition': definition,
        'help': text[name][1],
        'long_help': '',
        # Como os aliases, continua visível com "Hide unmapped" (F12) ligado.
        'alias': name,
    } for name, definition in SPLITS.items()]
    order.insert(0, title)
    return data


def centered_box(area, cell):
    """Calcula a caixa da paleta no centro da área (esquerda, topo, direita, base).

    Devolve (esquerda, topo, colunas, linhas, folga) ou None se a área for pequena demais.
    """
    left, top, right, bottom = area
    cw, ch = cell
    pad = cw
    # Deixa uma margem em volta, mas sem espremer a paleta em janelas pequenas.
    cols = min(100, max(76, (right - left) * 4 // 5 // cw), (right - left - 4 * pad) // cw)
    rows = min(28, max(16, (bottom - top) * 4 // 5 // ch), (bottom - top - 4 * pad) // ch)
    if cols < 40 or rows < 10:
        return None
    return (left + (right - left - cols * cw) // 2, top + (bottom - top - rows * ch) // 2, cols, rows, pad)


class Floating:
    """Mantém a paleta flutuando no centro da aba, por cima dos painéis.

    Usa funções internas do kitty. Se algo falhar, a paleta volta a ocupar o painel.
    """

    def __init__(self, boss, tab, overlay):
        import kitty.borders as borders
        from kitty.fast_data_types import get_options, set_window_padding, viewport_for_window
        from kitty.types import WindowGeometry
        from kitty.utils import color_as_int

        self.borders, self.get_options, self.color_as_int = borders, get_options, color_as_int
        self.set_padding, self.viewport, self.Geometry = set_window_padding, viewport_for_window, WindowGeometry
        if 'thickness' not in borders.Border._fields:
            raise RuntimeError('kitty sem bordas arredondadas')
        self.boss, self.tab, self.overlay = boss, tab, overlay
        self.muted = []
        self.box = None
        self.active = True

    def start(self):
        tab, overlay = self.tab, self.overlay
        self.place(overlay.geometry)
        self.hook(overlay, 'set_geometry', self.place)
        self.hook(tab, 'relayout_borders', self.relayout_borders)
        self.hook(tab, 'active_window_changed', self.active_window_changed)
        tab.mt_floating = self
        overlay.actions_on_close.insert(0, lambda w: self.stop())
        self.relayout_borders()

    def hook(self, obj, name, fn):
        def wrapper(*args):
            if self.overlay.destroyed or self.overlay not in self.tab.windows:
                self.stop()
            elif self.active:
                try:
                    return fn(*args)
                except Exception:
                    self.stop(restore=True)
            return getattr(type(obj), name)(obj, *args)
        setattr(obj, name, wrapper)

    def place(self, geometry):
        o = self.overlay
        area, _, _, _, cw, ch = self.viewport(o.os_window_id)
        self.box = centered_box((area.left, area.top, area.right, area.bottom), (cw, ch))
        self.cell = cw, ch
        o.show_title_bar = False
        if self.box is None:
            type(o).set_geometry(o, geometry)
        else:
            x, y, cols, rows, pad = self.box
            type(o).set_geometry(o, self.Geometry(x, y, x + cols * cw, y + rows * ch, cols, rows))
            self.set_padding(o.os_window_id, o.tab_id, o.id, pad, pad, pad, pad)
            # O layout continua enxergando a paleta no lugar do painel de origem.
            o.geometry = geometry

    def sync(self):
        """Mostra o painel de trás e tira o mouse de tudo que está atrás da paleta."""
        tab, o = self.tab, self.overlay
        group = tab.windows.group_for_window(o).windows
        shown = group[-1] is o and self.box is not None
        if shown:
            group[-2].set_visible_in_layout(True)
            for w in tab.windows:
                if w is not o:
                    # No kitty essa folga só afeta o clique; um valor enorme a desliga.
                    self.set_padding(w.os_window_id, w.tab_id, w.id, 1 << 20, 0, 0, 0)
                    if w not in self.muted:
                        self.muted.append(w)
        else:
            self.unmute()
        return shown

    def unmute(self):
        for w in self.muted:
            if not w.destroyed:
                w.update_effective_padding()
        self.muted = []

    def frame(self):
        x, y, cols, rows, pad = self.box
        cw, ch = self.cell
        opts = self.get_options()
        bg = self.overlay.screen.color_profile.default_bg or opts.background
        line = max(2, cw // 4)
        radius = max(4, cw // 2)

        def ring(grow, color, thickness, r):
            c = (self.color_as_int(color) << 8) | self.borders.BorderColor.window_bg
            return self.borders.Border(x - grow, y - grow, x + cols * cw + grow, y + rows * ch + grow,
                                       c, render=False, radius=r, thickness=thickness)
        # Só as bordas arredondadas são desenhadas por cima dos painéis.
        # A sobra de 1 px esconde a emenda suavizada entre as camadas.
        return [ring(pad + line, bg, pad + line + 1, radius), ring(pad + line, opts.active_tab_background, line, radius)]

    def relayout_borders(self):
        shown = self.sync()
        original = self.borders.set_borders_rects

        def with_frame(os_window_id, tab_id, rects):
            if shown:
                # Desliga o arraste das divisórias escondidas atrás da paleta.
                rects = [r._replace(border_type=0) for r in rects] + self.frame()
            original(os_window_id, tab_id, rects)

        self.borders.set_borders_rects = with_frame
        try:
            type(self.tab).relayout_borders(self.tab)
        finally:
            self.borders.set_borders_rects = original

    def active_window_changed(self):
        type(self.tab).active_window_changed(self.tab)
        self.sync()
        if self.tab.windows.group_for_window(self.overlay).windows[-1] is self.overlay and self.tab.active_window is not self.overlay:
            # O foco foi para outro painel: fecha a paleta.
            self.boss.mark_window_for_close(self.overlay)

    def stop(self, restore=False):
        if not self.active:
            return
        self.active = False
        for obj, name in ((self.overlay, 'set_geometry'), (self.tab, 'relayout_borders'),
                          (self.tab, 'active_window_changed'), (self.tab, 'mt_floating')):
            obj.__dict__.pop(name, None)
        self.unmute()
        if restore:
            self.tab.relayout()


def float_palette(boss, overlay):
    """Centraliza a paleta; em caso de erro, ela abre do jeito padrão do kitty."""
    floating = None
    try:
        tab = overlay.tabref()
        if tab.windows.group_for_window(overlay) not in tab.windows.groups:
            return  # Painéis fixos nas bordas (docks) ficam como estão.
        floating = Floating(boss, tab, overlay)
        floating.start()
    except Exception:
        if floating is not None:
            floating.stop(restore=True)


@result_handler(no_ui=True)
def handle_result(args, result, target_window_id, boss):
    lang = detect_lang()
    if not hasattr(boss, 'command_palette'):
        boss.show_error(TEXTS[lang]['old_title'], TEXTS[lang]['old_msg'])
        return
    try:
        from kittens.command_palette.main import collect_keys_data
        from kitty.fast_data_types import get_options
        from kitty.types import mod_to_names

        opts = get_options()
        mod = '+'.join(n.capitalize() for n in mod_to_names(opts.kitty_mod))
        keys = add_splits(collect_keys_data(opts), opts.enabled_layouts, lang)
        data = json.dumps(add_hint(keys, mod, lang))
    except Exception:
        # Se o kitty mudar por dentro, abre a paleta original.
        boss.command_palette()
        return
    host = boss.window_id_map.get(target_window_id)
    tab = host.tabref() if host is not None else None
    current = getattr(tab, 'mt_floating', None)
    if current is not None and current.overlay in tab.windows:
        return  # A paleta já está aberta nesta aba.
    overlay = boss.run_kitten_with_metadata('command-palette', input_data=data, window=host)
    if overlay is not None:
        float_palette(boss, overlay)
