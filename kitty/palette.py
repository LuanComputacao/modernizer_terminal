# Modernizer Terminal — paleta de comandos do kitty com a dica do kitty_mod e os splits.
# Usa a paleta original do kitty e acrescenta essas opções no topo.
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
    boss.run_kitten_with_metadata(
        'command-palette', input_data=data, window=boss.window_id_map.get(target_window_id))
