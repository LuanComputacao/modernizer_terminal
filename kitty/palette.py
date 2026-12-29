# Modernizer Terminal — paleta de comandos do kitty com a dica do kitty_mod.
# Usa a paleta original do kitty e só acrescenta uma linha no topo.
import json

from kittens.tui.handler import result_handler

SELF = 'kitten palette.py'


def main(args):
    pass


def add_hint(data, mod):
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

    title = 'Dica'
    cats[title] = [{
        'key': f'kitty_mod = {mod}',
        'action': 'no_op',
        'action_display': f'Segure {mod} e aperte a outra tecla',
        'definition': '',  # Enter só fecha a paleta.
        'help': f'Nos atalhos abaixo, kitty_mod quer dizer {mod}.',
        'long_help': '',
    }]
    order.insert(0, title)
    return data


@result_handler(no_ui=True)
def handle_result(args, result, target_window_id, boss):
    if not hasattr(boss, 'command_palette'):
        boss.show_error('kitty desatualizado', 'A paleta de comandos precisa do kitty 0.46 ou mais novo.')
        return
    try:
        from kittens.command_palette.main import collect_keys_data
        from kitty.fast_data_types import get_options
        from kitty.types import mod_to_names

        opts = get_options()
        mod = '+'.join(n.capitalize() for n in mod_to_names(opts.kitty_mod))
        data = json.dumps(add_hint(collect_keys_data(opts), mod))
    except Exception:
        # Se o kitty mudar por dentro, abre a paleta original.
        boss.command_palette()
        return
    boss.run_kitten_with_metadata(
        'command-palette', input_data=data, window=boss.window_id_map.get(target_window_id))
