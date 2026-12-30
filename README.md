# Modernizer Terminal

Configurações prontas para **Zsh**, **tmux** e **kitty**, com tema Dracula, paleta de comandos e `Shift+Enter` para quebrar linha em CLIs de IA.

## Instalação

Abra o terminal e cole estes comandos:

```bash
git clone https://github.com/LuanComputacao/modernizer_terminal.git modernizer-terminal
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

### Como é a instalação

![Tela inicial do instalador no terminal](docs/imagens/instalacao-inicio.png)

<details>
<summary>Escolha da fonte</summary>

![Escolha da fonte durante a instalação](docs/imagens/instalacao-fonte.png)

</details>

<details>
<summary>Fim da instalação</summary>

![Tela final do instalador no terminal](docs/imagens/instalacao-fim.png)

</details>

### Opções

```bash
./install.sh tmux              # instala só um módulo
./install.sh zsh kitty         # combina módulos
./install.sh --yes             # aceita tudo sem perguntar
./install.sh --skip-packages   # não instala pacotes do sistema
./install.sh --version         # mostra a versão do instalador
```

Rode o instalador com o seu usuário comum, sem `sudo`. Ele pede a senha quando precisar.

Fora de um terminal interativo, como em CI, Docker ou `ssh host comando`, a opção `--yes` é obrigatória.

Para atualizar as configurações, rode `git pull` e `./install.sh` de novo.

### Sistemas suportados

A instalação automática funciona no Debian 12 ou mais novo, no Ubuntu 22.04 ou mais novo, no Fedora e no Arch, incluindo o WSL. Em outras distribuições Linux, o instalador aproveita o que já existe e indica o que instalar.

- **Versões mínimas:** tmux 3.2, fzf 0.48 e kitty 0.46. O instalador baixa o fzf quando for preciso. Se o tmux for antigo, atualize-o antes.
- **kitty:** o instalador baixa o kitty se ele não estiver instalado e o atualiza se a sua versão for mais antiga que a fixada em `deps.lock`. Versões mais novas são mantidas.
- **Arquiteturas:** os downloads automáticos funcionam em x86_64 e aarch64.
- **Download:** cerca de 200 MB na instalação completa, sem contar os pacotes do sistema.

Os binários e o kitty baixados pelo instalador têm versão fixa, e a integridade de cada arquivo é conferida por SHA-256.

Sem argumentos, o kitty só é instalado em um desktop Linux.

No WSL, use o Windows Terminal e instale a fonte manualmente no Windows:

1. No PowerShell, rode `winget install DEVCOM.JetBrainsMonoNerdFont`.
2. No Windows Terminal, abra Configurações > seu perfil > Aparência e escolha `JetBrainsMono Nerd Font Mono`.

## O que é instalado

Cada módulo traz os itens abaixo. O que já estiver instalado é aproveitado, com as exceções descritas em [Sistemas suportados](#sistemas-suportados).

**Zsh**

| Item | O que faz |
|---|---|
| [Zsh](https://sourceforge.net/p/zsh/code/ci/master/tree/) | Shell que interpreta os comandos digitados no terminal. |
| [Oh My Zsh](https://github.com/ohmyzsh/ohmyzsh) | Organiza a configuração, os temas e os complementos do Zsh. |
| [Powerlevel10k](https://github.com/romkatv/powerlevel10k) | Tema do prompt, com ícones e o estado do Git. |
| [fzf-tab](https://github.com/Aloxaf/fzf-tab) | Adiciona busca e prévia ao completar com `Tab`. |
| [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions) | Sugere comandos do histórico enquanto você digita. |
| [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting) | Colore os comandos e destaca erros de digitação. |
| [git](https://github.com/ohmyzsh/ohmyzsh/tree/master/plugins/git) | Complemento do Oh My Zsh com atalhos para comandos do Git. |
| [sudo](https://github.com/ohmyzsh/ohmyzsh/tree/master/plugins/sudo) | Complemento do Oh My Zsh que adiciona `sudo` com `Esc Esc`. |
| [command-not-found](https://github.com/ohmyzsh/ohmyzsh/tree/master/plugins/command-not-found) | Complemento do Oh My Zsh que indica o pacote de um comando ausente, quando o sistema oferece esse recurso. |

**tmux**

| Item | O que faz |
|---|---|
| [tmux](https://github.com/tmux/tmux) | Divide o terminal em abas e painéis e mantém as sessões abertas. |
| [TPM](https://github.com/tmux-plugins/tpm) | Gerencia e carrega os complementos do tmux. |
| [Dracula para tmux](https://github.com/dracula/tmux) | Aplica o tema Dracula e mostra CPU, memória, bateria e hora. |

O projeto também traz três recursos próprios: a [paleta de comandos](tmux/palette.sh), que busca e executa ações; o [guia de atalhos](tmux/cheatsheet.txt), aberto pelo [visualizador](tmux/show-cheatsheet.sh); e o [estilo das abas](tmux/tab-style.sh).

**kitty**

| Item | O que faz |
|---|---|
| [kitty](https://github.com/kovidgoyal/kitty) | Aplicativo de terminal rápido, com abas e painéis. |
| [Dracula para kitty](https://github.com/dracula/kitty) | Aplica as cores do tema Dracula ao kitty. |
| [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts) | Fontes com os ícones usados no prompt e nas listagens. |

As fontes também são instaladas sem o kitty quando você usa um desktop Linux, fora do WSL.

**Ferramentas de terminal**

| Item | O que faz |
|---|---|
| [fzf](https://github.com/junegunn/fzf) | Busca interativa no histórico, nos arquivos e na paleta do tmux. |
| [eza](https://github.com/eza-community/eza) | Lista arquivos com cores e ícones no lugar do `ls`. |
| [zoxide](https://github.com/ajeetdsouza/zoxide) | Leva você a pastas frequentes com parte do nome. |
| [bat](https://github.com/sharkdp/bat) | Mostra o conteúdo dos arquivos com cores no lugar do `cat`. |
| [fd](https://github.com/sharkdp/fd) | Encontra arquivos e pastas rapidamente. |
| [ripgrep](https://github.com/BurntSushi/ripgrep) | Busca texto dentro dos arquivos com o comando `rg`. |
| [tldr (tlrc)](https://github.com/tldr-pages/tlrc) | Mostra exemplos práticos de uso dos comandos. |
| [yazi](https://github.com/sxyazi/yazi) | Gerenciador de arquivos no terminal, com prévia do conteúdo. |
| [btop](https://github.com/aristocratos/btop) | Monitora o uso de CPU, memória, disco e rede e os processos em execução. |

Essas ferramentas vêm com o módulo Zsh. O módulo tmux, sozinho, instala apenas o fzf. Conforme o sistema, o instalador também adiciona pacotes de apoio, como `curl`, `python3`, `file`, `unzip` e `wl-clipboard` ou `xclip`.

## Zsh

Oh My Zsh com Powerlevel10k, autossugestões, realce de sintaxe e histórico de 50 mil comandos.

![Prompt do Zsh com informações do Git, ícones e sugestão de comando](docs/imagens/zsh-prompt.png)

<details>
<summary>Busca de arquivos &nbsp;<b><kbd>Ctrl+T</kbd></b></summary>

![Busca de arquivos no Zsh com prévia do conteúdo](docs/imagens/zsh-busca.png)

</details>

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
| `rg <texto>` | Buscar texto dentro dos arquivos |
| `tldr <comando>` | Ver exemplos práticos de um comando |
| `y` | Abrir o gerenciador de arquivos yazi |
| `btop` | Monitorar o sistema (`F1` mostra os atalhos e `q` sai) |

### Gerenciador de arquivos yazi

Digite `y` para abrir. Ao sair com `q`, o terminal fica na pasta em que você estava. Use `Shift+Q` para voltar à pasta de origem.

| Atalho | Ação |
|---|---|
| `F1` ou `~` | Ver, buscar e executar atalhos |
| `↑` / `↓` | Mover o cursor |
| `→` / `←` | Entrar na pasta / voltar |
| `Enter` | Abrir o arquivo |
| `Espaço` | Selecionar |
| `y` / `x` / `p` | Copiar / recortar / colar |
| `a` | Criar um arquivo (termine com `/` para criar uma pasta) |
| `r` | Renomear |
| `d` | Mover para a lixeira |
| `f` | Filtrar a lista |
| `.` | Mostrar ou esconder arquivos ocultos |
| `q` | Sair |

A prévia de imagens funciona no kitty, inclusive dentro do tmux. Para ver prévias de vídeos e PDFs, instale o `ffmpeg` e o `poppler` (`poppler-utils` no Debian e no Ubuntu) pelo gerenciador de pacotes da sua distribuição.

### Atalhos do Git

| Atalho | Comando |
|---|---|
| `gst` | `git status` |
| `gco <branch>` / `gcb <branch>` | Trocar de branch / criar um branch |
| `gcmsg "mensagem"` | `git commit -m` |
| `gp` / `gl` | `git push` / `git pull` |
| `glog` | Histórico resumido, com gráfico |
| `gundo` | Desfazer o último commit e manter as alterações |

## tmux

![tmux com abas e painéis](docs/imagens/tmux-paineis.png)

<details>
<summary>Paleta de comandos &nbsp;<b><kbd>Alt+P</kbd></b> ou <b><kbd>Ctrl+B</kbd></b> <b><kbd>Shift+P</kbd></b></summary>

![Paleta de comandos do tmux](docs/imagens/tmux-paleta.png)

</details>

<details>
<summary>Guia de atalhos &nbsp;<b><kbd>Ctrl+B</kbd></b> <b><kbd>?</kbd></b></summary>

![Guia de atalhos do tmux](docs/imagens/tmux-atalhos.png)

</details>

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

Paleta de comandos &nbsp;<b><kbd>Ctrl+Shift+F3</kbd></b>

![kitty com abas e a paleta de comandos aberta](docs/imagens/kitty-paleta.png)

<details>
<summary>Seletor de fontes &nbsp;<b><kbd>Ctrl+Shift+F4</kbd></b></summary>

![Seletor de fontes do kitty](docs/imagens/kitty-fontes.png)

</details>

| Atalho | Ação |
|---|---|
| `Ctrl+Alt+T` | Abrir o kitty (criado só se o atalho estiver livre) |
| `Ctrl+Shift+F3` | Paleta de comandos |
| `Ctrl+Shift+F4` | Trocar a fonte |
| `Ctrl+Shift+T` | Nova aba |
| `Ctrl+Shift+Enter` | Novo painel |
| `Ctrl+Shift+D` | Dividir a tela lado a lado |
| `Ctrl+Shift+I` | Dividir a tela em cima/embaixo |
| `Ctrl+Shift+Y` | Girar a divisão |
| `Ctrl+Shift+C` / `V` | Copiar / colar |
| `Ctrl+Shift+=` / `-` | Aumentar / diminuir a fonte |

A paleta abre centralizada na janela do kitty, por cima dos painéis. Na paleta, muitos atalhos aparecem com `kitty_mod`, que por padrão é `Ctrl+Shift`. A [dica no topo da paleta](kitty/palette.py) mostra a combinação em uso, mesmo se você a trocar em `local.conf`.

As opções de dividir a tela e girar a divisão também estão na paleta: busque por `split`. O painel criado por elas abre na mesma pasta do atual.

As [abas do kitty](kitty/tab_bar.py) ficam separadas por um espaço e têm cantos pixelados com símbolos do Nerd Fonts.

O instalador define o kitty como terminal padrão no GNOME, KDE, Cinnamon, MATE e XFCE, mas só se o kitty conseguir abrir. Em outros ambientes, ele grava `~/.config/xdg-terminals.list` e mostra como criar o atalho. Para conferir esses ajustes, rode `./desktop.sh --check`.

### Fontes e ícones

Fontes instaladas: JetBrains Mono, Fira Code, Caskaydia Cove, Iosevka, Victor Mono e Monaspice Neon, todas na versão Nerd Font Mono. A fonte escolhida fica em `~/.config/kitty/fonts.conf`.

Os ícones do `eza` já vêm ligados no kitty e no tmux. No kitty, eles usam a fonte `Symbols Nerd Font` e dois espaços de folga, para aparecerem maiores com qualquer fonte.

## Idioma

A paleta de comandos e o [guia de atalhos](tmux/cheatsheet.en.txt) do tmux, assim como a dica e as opções de split na paleta do kitty, seguem o idioma do sistema. Há textos em português e em inglês; para qualquer outro idioma, é usado o inglês.

O restante da paleta do kitty continua em inglês, porque o kitty não oferece traduções.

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

O `~/.tmux.conf.local` é carregado depois do tema, então o que estiver nele prevalece. Por isso, as opções `@dracula-*` e `@plugin` chegam tarde demais e não funcionam nesse arquivo.

## Desfazer

O estado anterior à primeira instalação fica em `~/.modernizer-terminal-backup/original/`:

- As cópias dos seus arquivos ficam no mesmo caminho que tinham na sua pasta pessoal. Por exemplo, `~/.zshrc` está em `original/.zshrc`.
- `ausentes.txt` lista os arquivos que não existiam antes.
- `shell-anterior.txt` guarda o seu shell antigo, se o instalador o tiver trocado.

### Voltar ao shell anterior

Cole este comando. Se ele pedir sua senha, digite e aperte `Enter`.

```bash
s=~/.modernizer-terminal-backup/original/shell-anterior.txt
if [ -s "$s" ]; then chsh -s "$(< "$s")"; else echo "O instalador não trocou o seu shell."; fi
```

### Restaurar as configurações

Cole o bloco inteiro no terminal. Ele devolve os seus arquivos antigos e apaga os que o instalador criou. Qualquer mudança que você tenha feito nesses arquivos depois da instalação será perdida. Os [ajustes pessoais](#ajustes-pessoais) continuam onde estão.

```bash
bash <<'EOF'
b="$HOME/.modernizer-terminal-backup/original"
[ -d "$b" ] || { echo "Não encontrei o backup em $b"; exit 1; }
k="${XDG_CONFIG_HOME:-$HOME/.config}"
k="${k%/}"; k="${k#"$HOME"/}/kitty"
{ find "$b" \( -type f -o -type l \) -printf '%P\n'; cat "$b/ausentes.txt" 2>/dev/null; } |
while IFS= read -r f; do
  case "$f" in
    ""|ausentes.txt|shell-anterior.txt) continue ;;
    /*|../*|*/../*|*/..) echo "Ignorado: $f"; continue ;;
    .zshrc|.p10k.zsh|.tmux.conf|.tmux/palette.sh|.tmux/tab-style.sh|.tmux/show-cheatsheet.sh|.tmux/cheatsheet.txt|.tmux/cheatsheet.en.txt|"$k"/kitty.conf|"$k"/dracula.conf|"$k"/palette.py|"$k"/tab_bar.py|"$k"/fonts.conf) ;;
    *) echo "Ignorado: $f"; continue ;;
  esac
  d="$HOME/$f"
  if [ -f "$b/$f" ] || [ -L "$b/$f" ]; then
    mkdir -p "$(dirname "$d")" && rm -f "$d" && cp -aT "$b/$f" "$d" && echo "Restaurado: ~/$f" || echo "Falhou: ~/$f"
  elif [ -f "$d" ] || [ -L "$d" ]; then
    rm -f "$d" && echo "Removido: ~/$f" || echo "Falhou: ~/$f"
  fi
done
EOF
```

Depois, feche o tmux e o terminal e abra de novo. Se o shell mudou, saia da sessão do sistema e entre outra vez.

Se aparecer `Ignorado`, aquele arquivo estava fora da sua pasta pessoal ou em um local inesperado, e nada foi alterado nele. Isso acontece, por exemplo, quando `XDG_CONFIG_HOME` aponta para fora da pasta pessoal. Nesse caso, restaure o arquivo à mão.

O backup continua guardado. Quando tiver certeza de que está tudo certo, você pode apagá-lo com `rm -rf ~/.modernizer-terminal-backup`. Assim, uma nova instalação guarda o estado atual.

### Terminal padrão e atalho

Para desfazer o atalho `Ctrl+Alt+T`, abra as configurações de teclado do seu ambiente gráfico e remova o atalho que abre o kitty.

No KDE, Cinnamon, MATE e XFCE, escolha outro terminal na área de aplicativos padrão das configurações. No GNOME, que não tem essa opção, estes comandos voltam ao terminal padrão do sistema:

```bash
gsettings reset org.gnome.desktop.default-applications.terminal exec
gsettings reset org.gnome.desktop.default-applications.terminal exec-arg
```

Em qualquer ambiente, tire também o kitty da lista de terminais preferidos:

```bash
find ~/.config -maxdepth 1 -name '*xdg-terminals.list' -exec sed -i '/^kitty\.desktop$/d' {} +
```

### Remover o que sobrou (opcional)

Pacotes do sistema, complementos (plugins), fontes e binários continuam instalados. Remova só o que você não usava antes do Modernizer Terminal e não quer mais.

**Complementos do Zsh e do tmux:**

```bash
rm -rf ~/.oh-my-zsh ~/.tmux/plugins
```

**Fontes:**

```bash
rm -rf ~/.local/share/fonts/{JetBrainsMono,FiraCode,CaskaydiaCove,Iosevka,VictorMono,MonaspiceNe,Symbols}NerdFont
fc-cache -f
```

**Binários:**

```bash
rm -f ~/.local/bin/{fzf,eza,zoxide,bat,fd,rg,tldr,yazi,ya,btop}
```

**kitty baixado pelo instalador** (troque antes o terminal padrão):

```bash
rm -rf ~/.local/kitty.app
rm -f ~/.local/bin/kitty ~/.local/bin/kitten ~/.local/share/applications/kitty.desktop
```

**Pacotes do sistema:** use o gerenciador da sua distribuição, por exemplo `sudo apt remove tmux` (Ubuntu/Debian), `sudo dnf remove tmux` (Fedora) ou `sudo pacman -R tmux` (Arch). Troque `tmux` pelo pacote desejado e leia a lista do que será removido antes de confirmar. Só remova o `zsh` depois de voltar ao shell anterior.

## Testes

```bash
./test.sh            # avisa quais testes foram pulados
./test.sh --strict   # falha se algum teste for pulado
```

Os testes rodam em uma pasta temporária e não alteram as suas configurações. Quando há um pull request para o `development` ou para o `main`, o GitHub Actions roda o ShellCheck e os testes.

O `main` só recebe mudanças vindas do branch `development`. Para contribuir, abra o pull request para o `development`.

### Manutenção

`./update-deps.sh` atualiza as versões fixadas em `deps.lock`. Ele precisa do `jq`.

Para lançar uma versão, atualize `VERSION` em `install.sh`, faça o commit e envie uma tag `vX.Y.Z` com o mesmo número. Por exemplo, para `VERSION=1.1.0`:

```bash
git tag v1.1.0
git push origin v1.1.0
```

A tag faz o GitHub Actions testar a instalação completa no Ubuntu 22.04, no Debian 12, no Fedora e no Arch e publicar a release.

## Licença e créditos

O Modernizer Terminal usa a [licença MIT](LICENSE). Os arquivos de terceiros incluídos, [`kitty/dracula.conf`](kitty/dracula.conf) (do [Dracula para kitty](https://github.com/dracula/kitty)) e [`zsh/p10k.zsh`](zsh/p10k.zsh) (do [Powerlevel10k](https://github.com/romkatv/powerlevel10k)), mantêm as licenças e os créditos originais, que estão escritos nos próprios arquivos.

O instalador baixa estes projetos, cada um com a sua própria licença:

- **MIT:** [Oh My Zsh](https://github.com/ohmyzsh/ohmyzsh), [Powerlevel10k](https://github.com/romkatv/powerlevel10k), [fzf-tab](https://github.com/Aloxaf/fzf-tab), [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions), [TPM](https://github.com/tmux-plugins/tpm), [Dracula para tmux](https://github.com/dracula/tmux), [fzf](https://github.com/junegunn/fzf), [zoxide](https://github.com/ajeetdsouza/zoxide), [yazi](https://github.com/sxyazi/yazi) e [tlrc](https://github.com/tldr-pages/tlrc) (cliente do `tldr`)
- **MIT ou Unlicense:** [ripgrep](https://github.com/BurntSushi/ripgrep)
- **MIT ou Apache 2.0:** [bat](https://github.com/sharkdp/bat) e [fd](https://github.com/sharkdp/fd)
- **BSD de 3 cláusulas:** [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- **Apache 2.0:** [btop](https://github.com/aristocratos/btop)
- **GPL 3.0:** [kitty](https://github.com/kovidgoyal/kitty)
- **EUPL 1.2:** [eza](https://github.com/eza-community/eza)
- **[Várias licenças](https://github.com/ryanoasis/nerd-fonts/blob/master/LICENSE):** [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts)
