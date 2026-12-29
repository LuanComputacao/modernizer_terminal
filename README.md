# Modernizer Terminal

Configurações prontas para **Zsh**, **tmux** e **kitty**, com tema Dracula, paleta de comandos e `Shift+Enter` para quebrar linha em CLIs de IA.

## Instalação

Abra o terminal e cole estes comandos:

```bash
git clone <url-deste-repositório> modernizer-terminal
cd modernizer-terminal
./install.sh
```

O instalador explica cada passo e faz algumas perguntas. Para aceitar a resposta sugerida, aperte `Enter`. Se ele pedir sua senha, digite e aperte `Enter`: por segurança, nada aparece na tela enquanto você digita.

Ele faz tudo sozinho:

1. Instala os programas necessários.
2. Baixa os temas, os complementos e seis fontes Nerd Font.
3. Guarda uma cópia das suas configurações atuais em `~/.modernizer-terminal-backup/`.
4. Aplica as novas configurações e, se você aceitar, define o Zsh como shell padrão e o kitty como terminal padrão.
5. Confere se está tudo certo e explica como resolver o que tiver faltado.

Se o comando `git` não existir, instale-o antes com `sudo apt install git` (Ubuntu/Debian), `sudo dnf install git` (Fedora) ou `sudo pacman -S git` (Arch).

### Opções

```bash
./install.sh tmux              # instala só um módulo
./install.sh zsh kitty         # combina módulos
./install.sh --yes             # aceita tudo sem perguntar
./install.sh --skip-packages   # não instala pacotes do sistema
```

Para atualizar as configurações, rode `git pull` e `./install.sh` de novo.

### Sistemas suportados

A instalação automática funciona em distribuições baseadas em Debian/Ubuntu (22.04 ou mais novo), Fedora e Arch, incluindo o WSL. Em outras distribuições Linux, o instalador aproveita o que já existe e indica o que instalar.

Sem argumentos, o kitty só é instalado em um desktop Linux. No WSL, use o Windows Terminal.

## Zsh

Oh My Zsh com Powerlevel10k, autossugestões, realce de sintaxe e histórico de 50 mil comandos.

| Atalho ou comando | Ação |
|---|---|
| `Ctrl+R` | Buscar no histórico |
| `Ctrl+T` | Buscar um arquivo, com prévia |
| `Alt+C` | Buscar uma pasta e entrar nela |
| `Tab` | Completar com busca e prévia (`<` e `>` trocam de grupo) |
| `→` | Aceitar a sugestão |
| `Esc Esc` | Adicionar `sudo` ao comando |
| `z <trecho>` / `zi` | Pular para uma pasta frequente |
| `ls`, `ll`, `la`, `lt` | Listagens com `eza` |
| `cat` | Mostrar arquivos com `bat` |

## tmux

| Atalho | Ação |
|---|---|
| `Alt+P` ou `Ctrl+B P` | Paleta de comandos |
| `Ctrl+B ?` | Guia completo de atalhos |
| `Alt+←/→`, `Alt+1…9` | Trocar de aba |
| `Ctrl+B c` | Nova aba |
| `Ctrl+B \|` / `Ctrl+B -` | Dividir a tela |
| `Ctrl+B h/j/k/l` | Mover o foco entre painéis |
| `Ctrl+B [` | Rolar e copiar (`v` seleciona, `y` copia) |
| `Ctrl+B r` | Recarregar a configuração |

A paleta lista todo atalho que tenha uma nota. Para incluir um atalho seu, use `bind -N "Descrição" ...`.

## kitty

| Atalho | Ação |
|---|---|
| `Ctrl+Alt+T` | Abrir o kitty (criado só se o atalho estiver livre) |
| `Ctrl+Shift+F3` | Paleta de comandos |
| `Ctrl+Shift+F4` | Trocar a fonte |
| `Ctrl+Shift+T` | Nova aba |
| `Ctrl+Shift+Enter` | Novo painel |
| `Ctrl+Shift+C` / `V` | Copiar / colar |
| `Ctrl+Shift+=` / `-` | Aumentar / diminuir a fonte |

O instalador define o kitty como terminal padrão no GNOME, KDE, Cinnamon, MATE e XFCE. Em outros ambientes, ele grava `~/.config/xdg-terminals.list` e mostra como criar o atalho. Para conferir esses ajustes, rode `./desktop.sh --check`.

### Fontes e ícones

Fontes instaladas: JetBrains Mono, Fira Code, Caskaydia Cove, Iosevka, Victor Mono e Monaspice Neon, todas na versão Nerd Font Mono. A fonte escolhida fica em `~/.config/kitty/fonts.conf`.

Os ícones do `eza` já vêm ligados no kitty e no tmux. No kitty, eles usam a fonte `Symbols Nerd Font` e dois espaços de folga, para aparecerem maiores com qualquer fonte.

## Shift+Enter em CLIs de IA

Quando um programa aberto direto no kitty ativa o protocolo de teclado do kitty, ele recebe o `Shift+Enter` original. Nos outros casos, inclusive dentro do tmux, o kitty envia `Alt+Enter`, que muitas CLIs de IA aceitam como quebra de linha.

O tmux também vem com `extended-keys` ligado para outros terminais que enviam essas teclas. Se você usa outro terminal e o atalho não funcionar, use `Alt+Enter`.

## Ajustes pessoais

Guarde seus ajustes nestes arquivos. O instalador não mexe neles.

| Programa | Arquivo |
|---|---|
| Zsh | `~/.zshrc.local` (veja `zsh/zshrc.local.example`) |
| tmux | `~/.tmux.conf.local` |
| kitty | `~/.config/kitty/local.conf` |

## Desfazer

Remova os arquivos instalados e devolva ao lugar os que estão em `~/.modernizer-terminal-backup/<data>/`.

## Testes

```bash
./test.sh
```

Os testes rodam em uma pasta temporária e não alteram as suas configurações.
