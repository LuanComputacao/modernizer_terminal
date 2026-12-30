# Modernizer Terminal

Um terminal pronto para o Linux, com sugestões enquanto você digita, busca rápida, paletas de comandos e o tema Dracula. Um único instalador configura tudo:

- **kitty:** a janela do terminal.
- **Zsh:** o programa que interpreta os comandos que você digita.
- **tmux:** abas e painéis que continuam abertos mesmo se você fechar a janela.
- **Ferramentas extras:** para buscar, navegar pelos arquivos e monitorar o sistema.

![Modernizer Terminal em uso: painéis do tmux, busca com fzf, paleta do tmux, yazi e paleta do kitty dividindo a tela](docs/imagens/apresentacao.gif)

## Sumário

- [Requisitos](#requisitos)
- [Instalação](#instalação)
- [Primeiros passos](#primeiros-passos)
- [Zsh](#zsh)
  - [Atalhos do Git](#atalhos-do-git)
- [Ferramentas](#ferramentas)
  - [Gerenciador de arquivos yazi](#gerenciador-de-arquivos-yazi)
- [tmux](#tmux)
- [kitty](#kitty)
- [Fontes, idioma e outros ajustes](#fontes-idioma-e-outros-ajustes)
  - [Fontes e ícones](#fontes-e-ícones)
  - [Idioma](#idioma)
  - [Shift+Enter em CLIs de IA](#shiftenter-em-clis-de-ia)
- [Ajustes pessoais](#ajustes-pessoais)
- [Atualizar](#atualizar)
- [Problemas comuns](#problemas-comuns)
- [Desfazer](#desfazer)
- [O que é instalado](#o-que-é-instalado)
- [Contribuir](#contribuir)
- [Licença e créditos](#licença-e-créditos)

## Requisitos

A instalação automática funciona no Debian 12 ou mais novo, no Ubuntu 22.04 ou mais novo, no Fedora e no Arch, incluindo o WSL. Em outras distribuições Linux, o instalador aproveita o que já existe e indica o que instalar.

O instalador funciona só no Linux. No Windows, use o WSL. O macOS não é suportado.

Você precisa do `git`. Se ele não estiver instalado, use `sudo apt install git` (Ubuntu/Debian), `sudo dnf install git` (Fedora) ou `sudo pacman -S git` (Arch).

A instalação completa baixa cerca de 200 MB, sem contar os pacotes do sistema.

No WSL, o kitty fica de fora. Use o Windows Terminal e instale a fonte manualmente no Windows:

1. No PowerShell, rode `winget install DEVCOM.JetBrainsMonoNerdFont`.
2. No Windows Terminal, abra Configurações > seu perfil > Aparência e escolha `JetBrainsMono Nerd Font Mono`.

<details>
<summary>Detalhes técnicos</summary>

- **Versões mínimas:** tmux 3.2, fzf 0.48 e kitty 0.46. O instalador baixa o fzf quando for preciso. Se o tmux for antigo, atualize-o antes.
- **kitty:** sem argumentos, só é instalado em um desktop Linux. O instalador baixa o kitty se ele não estiver instalado e o atualiza se a sua versão for mais antiga que a fixada em `deps.lock`. Versões mais novas são mantidas.
- **Arquiteturas:** os downloads automáticos funcionam em x86_64 e aarch64.
- **Integridade:** os binários e o kitty baixados pelo instalador têm versão fixa, e a integridade de cada arquivo é conferida por SHA-256.

</details>

## Instalação

Abra o terminal e cole estes comandos:

```bash
git clone https://github.com/LuanComputacao/modernizer_terminal.git modernizer-terminal
cd modernizer-terminal
./install.sh
```

Rode o instalador com o seu usuário comum, sem `sudo`.

O instalador explica cada passo e faz algumas perguntas. Para aceitar a resposta sugerida, aperte `Enter`. Se ele pedir sua senha, digite e aperte `Enter`: por segurança, nada aparece na tela enquanto você digita.

Ele faz tudo sozinho:

1. Instala os programas necessários.
2. Baixa os temas, os complementos (plugins) e seis fontes Nerd Font.
3. Guarda uma cópia das suas configurações atuais em `~/.modernizer-terminal-backup/`.
4. Aplica as novas configurações e, se você aceitar, define o Zsh como shell padrão e o kitty como terminal padrão.
5. Confere se está tudo certo e explica como resolver o que tiver faltado.

<details>
<summary>Como é a instalação</summary>

![Instalação completa do Modernizer Terminal, do download do projeto até a mensagem "Tudo pronto!"](docs/imagens/instalacao.gif)

</details>

<details>
<summary>Opções avançadas</summary>

```bash
./install.sh tmux              # instala só um módulo
./install.sh zsh kitty         # combina módulos
./install.sh --yes             # aceita tudo sem perguntar
./install.sh --skip-packages   # não instala pacotes do sistema
./install.sh --version         # mostra a versão do instalador
```

Fora de um terminal interativo, como em CI, Docker ou `ssh host comando`, a opção `--yes` é obrigatória.

</details>

## Primeiros passos

Abra o kitty pelo menu de aplicativos. Se o atalho `Ctrl+Alt+T` foi criado, use esse atalho.

Se o Zsh não aparecer, saia da sessão do sistema e entre de novo, ou digite `exec zsh`.

**Como ler os atalhos:** `Ctrl+Shift+T` quer dizer apertar as três teclas juntas. `Ctrl+B c` quer dizer apertar e soltar `Ctrl+B` e, depois, apertar `c`.

Experimente:

1. Digite `ll` para listar os arquivos com detalhes e ícones.
2. Aperte `Ctrl+T` para buscar um arquivo e `Esc` para sair da busca.
3. Digite `y` para abrir o gerenciador de arquivos. `F1` mostra os atalhos e `q` sai.
4. Aperte `Ctrl+Shift+F3` para ver os comandos do kitty.

Para abrir o tmux, digite `tmux`. Para sair e deixar tudo aberto, aperte `Ctrl+B` e depois `d`. Para voltar, digite `tmux attach`.

Use os painéis do tmux quando quiser deixar o trabalho aberto depois de fechar a janela. Use os painéis do kitty para dividir a tela só enquanto a janela estiver aberta.

## Zsh

Enquanto você digita, o Zsh sugere comandos do histórico e destaca erros. Ele guarda até 50 mil comandos.

| Atalho | Ação |
|---|---|
| `Ctrl+R` | Buscar no histórico |
| `Ctrl+T` | Buscar um arquivo, com prévia |
| `Alt+C` | Buscar uma pasta e entrar nela |
| `Tab` | Completar com busca e prévia (`<` e `>` trocam de grupo) |
| `→` | Aceitar a sugestão |
| `Esc Esc` | Adicionar `sudo` ao comando |

<details>
<summary>Sugestões e realce de sintaxe &nbsp;<b><kbd>→</kbd></b></summary>

![Zsh destacando um comando errado e completando uma sugestão](docs/imagens/zsh-sugestoes.gif)

</details>

<details>
<summary>Busca no histórico &nbsp;<b><kbd>Ctrl+R</kbd></b></summary>

![Busca de um comando antigo no histórico com o fzf](docs/imagens/fzf-historico.gif)

</details>

<details>
<summary>Busca de arquivos &nbsp;<b><kbd>Ctrl+T</kbd></b></summary>

![Busca de arquivos com o fzf e prévia do conteúdo](docs/imagens/fzf-arquivos.gif)

</details>

<details>
<summary>Busca de pastas &nbsp;<b><kbd>Alt+C</kbd></b></summary>

![Busca de uma pasta com o fzf e entrada nela](docs/imagens/fzf-pastas.gif)

</details>

<details>
<summary>Completar com prévia &nbsp;<b><kbd>Tab</kbd></b></summary>

![Complemento com Tab mostrando a prévia dos arquivos](docs/imagens/zsh-tab.gif)

</details>

### Atalhos do Git

| Atalho | Comando |
|---|---|
| `gst` | `git status` |
| `gaa` | `git add --all` |
| `gco <branch>` / `gcb <branch>` | Trocar de branch / criar um branch |
| `gcmsg "mensagem"` | `git commit -m` |
| `gp` / `gl` | `git push` / `git pull` |
| `glog` | Histórico resumido, com gráfico |
| `gundo` | Desfazer o último commit e manter as alterações |

<details>
<summary>Atalhos do Git em uso &nbsp;<b><kbd>gst</kbd></b></summary>

![Atalhos do Git preparando um commit e mostrando o histórico](docs/imagens/git-atalhos.gif)

</details>

## Ferramentas

| Comando | Ação |
|---|---|
| `z <trecho>` | Pular para uma pasta que você já visitou |
| `zi` | Buscar uma pasta frequente e escolher na lista |
| `ls` | Listar arquivos com cores e ícones |
| `ll` | Listar com detalhes: tamanho, data e permissões |
| `la` | Listar tudo, inclusive arquivos ocultos |
| `lt` | Mostrar as pastas em árvore |
| `cat` | Mostrar o conteúdo dos arquivos com cores |
| `fd <nome>` | Encontrar arquivos e pastas pelo nome |
| `rg <texto>` | Buscar texto dentro dos arquivos |
| `tldr <comando>` | Ver exemplos práticos de um comando |
| `y` | Abrir o gerenciador de arquivos yazi |
| `btop` | Monitorar o sistema (`F1` mostra os atalhos e `q` sai) |

<details>
<summary>Pular entre pastas com o zoxide &nbsp;<b><kbd>z</kbd></b> ou <b><kbd>zi</kbd></b></summary>

![zoxide levando a pastas visitadas com z e zi](docs/imagens/zoxide.gif)

</details>

<details>
<summary>Listar e ver arquivos com eza e bat &nbsp;<b><kbd>ll</kbd></b> ou <b><kbd>cat</kbd></b></summary>

![Listagens do eza com ícones e arquivo colorido pelo bat](docs/imagens/eza-bat.gif)

</details>

<details>
<summary>Encontrar arquivos e texto com fd e rg &nbsp;<b><kbd>fd</kbd></b> ou <b><kbd>rg</kbd></b></summary>

![fd encontrando arquivos pelo nome e rg encontrando texto](docs/imagens/fd-rg.gif)

</details>

<details>
<summary>Exemplos de comandos com o tldr &nbsp;<b><kbd>tldr</kbd></b></summary>

![tldr mostrando exemplos de uso de um comando](docs/imagens/tldr.gif)

</details>

<details>
<summary>Monitorar o sistema com o btop &nbsp;<b><kbd>btop</kbd></b></summary>

![btop mostrando CPU, memória, rede e processos](docs/imagens/btop.gif)

</details>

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

<details>
<summary>Gerenciador de arquivos yazi &nbsp;<b><kbd>y</kbd></b></summary>

![Navegação entre pastas no yazi com prévia de texto e imagem](docs/imagens/yazi.gif)

</details>

## tmux

O tmux divide o terminal em abas e painéis e mantém o trabalho aberto. O [guia de atalhos](tmux/cheatsheet.txt) chama os painéis de "quadros". O mouse funciona: clique para focar um painel e role para ver o histórico.

| Atalho | Ação |
|---|---|
| `Alt+P` ou `Ctrl+B Shift+P` | Paleta de comandos |
| `Ctrl+B ?` | Guia completo de atalhos |
| `Alt+←` / `Alt+→` | Aba anterior / próxima aba |
| `Alt+1` a `Alt+9` | Ir direto para uma aba |
| `Ctrl+B c` | Nova aba |
| `Ctrl+B \|` | Dividir a tela lado a lado |
| `Ctrl+B -` | Dividir a tela em cima/embaixo |
| `Ctrl+B h`, `j`, `k` ou `l` | Mover o foco para a esquerda, baixo, cima ou direita |
| `Ctrl+B z` | Ampliar o painel atual; aperte de novo para voltar |
| `Ctrl+B x` | Fechar o painel atual (`y` confirma) |
| `Ctrl+B [` | Rolar e copiar (`v` seleciona, `y` copia) |
| `Ctrl+B r` | Recarregar a configuração |
| `Ctrl+B d` | Sair do tmux e deixar tudo aberto |

<details>
<summary>Painéis e abas &nbsp;<b><kbd>Ctrl+B</kbd></b> <b><kbd>|</kbd></b></summary>

![Divisão da tela em painéis e troca de abas no tmux](docs/imagens/tmux-paineis.gif)

</details>

<details>
<summary>Paleta de comandos &nbsp;<b><kbd>Alt+P</kbd></b> ou <b><kbd>Ctrl+B</kbd></b> <b><kbd>Shift+P</kbd></b></summary>

![Paleta do tmux buscando e executando uma divisão de tela](docs/imagens/tmux-paleta.gif)

</details>

<details>
<summary>Guia de atalhos &nbsp;<b><kbd>Ctrl+B</kbd></b> <b><kbd>?</kbd></b></summary>

![Guia de atalhos do tmux sendo rolado](docs/imagens/tmux-atalhos.gif)

</details>

## kitty

O kitty é a janela do terminal, com abas e painéis.

| Atalho | Ação |
|---|---|
| `Ctrl+Alt+T` | Abrir o kitty (criado só se o atalho estiver livre) |
| `Ctrl+Shift+F3` | Paleta de comandos |
| `Ctrl+Shift+F4` | Trocar a fonte |
| `Ctrl+Shift+T` | Nova aba |
| `Ctrl+Shift+←` / `Ctrl+Shift+→` | Aba anterior / próxima aba |
| `Ctrl+Shift+Enter` | Novo painel |
| `Ctrl+Shift+D` | Dividir a tela lado a lado |
| `Ctrl+Shift+I` | Dividir a tela em cima/embaixo |
| `Ctrl+Shift+Y` | Girar a divisão |
| `Ctrl+Shift+]` / `Ctrl+Shift+[` | Próximo painel / painel anterior |
| `Ctrl+Shift+W` | Fechar o painel |
| `Ctrl+Shift+C` / `Ctrl+Shift+V` | Copiar / colar |
| `Ctrl+Shift+=` / `Ctrl+Shift+-` | Aumentar / diminuir a fonte |

A paleta abre centralizada na janela do kitty, por cima dos painéis. Na paleta, muitos atalhos aparecem com `kitty_mod`, que por padrão é `Ctrl+Shift`. A [dica no topo da paleta](kitty/palette.py) mostra a combinação em uso, mesmo se você a trocar em `local.conf`.

As opções de dividir a tela e girar a divisão também estão na paleta: busque por `split`. O painel criado por elas abre na mesma pasta do atual.

As [abas do kitty](kitty/tab_bar.py) ficam separadas por um espaço e têm cantos pixelados com símbolos do Nerd Fonts.

O instalador define o kitty como terminal padrão no GNOME, KDE, Cinnamon, MATE e XFCE, mas só se o kitty conseguir abrir. Em outros ambientes, ele grava `~/.config/xdg-terminals.list` e mostra como criar o atalho. Para conferir esses ajustes, rode `./desktop.sh --check`.

<details>
<summary>Paleta de comandos &nbsp;<b><kbd>Ctrl+Shift+F3</kbd></b></summary>

![Paleta do kitty centralizada na janela, por cima dos painéis](docs/imagens/kitty-paleta.gif)

</details>

<details>
<summary>Dividir a tela &nbsp;<b><kbd>Ctrl+Shift+D</kbd></b></summary>

![Divisão da tela do kitty em painéis e rotação da divisão](docs/imagens/kitty-splits.gif)

</details>

<details>
<summary>Seletor de fontes &nbsp;<b><kbd>Ctrl+Shift+F4</kbd></b></summary>

![Troca de fonte no seletor do kitty](docs/imagens/kitty-fontes.gif)

</details>

## Fontes, idioma e outros ajustes

### Fontes e ícones

Fontes instaladas: JetBrains Mono, Fira Code, Caskaydia Cove, Iosevka, Victor Mono e Monaspice Neon, todas na versão Nerd Font Mono. A fonte escolhida fica em `~/.config/kitty/fonts.conf`.

Os ícones do `eza` já vêm ligados no kitty e no tmux. No kitty, eles usam a fonte `Symbols Nerd Font` e dois espaços de folga, para aparecerem maiores com qualquer fonte.

As fontes também são instaladas sem o kitty quando você usa um desktop Linux, fora do WSL.

### Idioma

A paleta de comandos e o [guia de atalhos](tmux/cheatsheet.en.txt) do tmux, assim como a dica e as opções de dividir a tela na paleta do kitty, seguem o idioma do sistema. Há textos em português e em inglês; para qualquer outro idioma, é usado o inglês.

O restante da paleta do kitty continua em inglês, porque o kitty não oferece traduções.

### Shift+Enter em CLIs de IA

Em programas de IA no terminal, `Shift+Enter` costuma quebrar a linha sem enviar a mensagem.

Quando o programa aberto direto no kitty pede as teclas no formato próprio do kitty, ele recebe o `Shift+Enter` original. Nos outros casos, inclusive dentro do tmux, o kitty envia `Alt+Enter`, que muitas CLIs de IA aceitam como quebra de linha.

O tmux também vem com `extended-keys` ligado para outros terminais que enviam essas teclas. Se você usa outro terminal e o atalho não funcionar, use `Alt+Enter`.

## Ajustes pessoais

Guarde seus ajustes nestes arquivos. O instalador não mexe neles.

| Programa | Arquivo |
|---|---|
| Zsh | `~/.zshrc.local` (veja `zsh/zshrc.local.example`) |
| tmux | `~/.tmux.conf.local` |
| kitty | `~/.config/kitty/local.conf` |

O `~/.tmux.conf.local` é carregado depois do tema, então o que estiver nele prevalece. Por isso, as opções `@dracula-*` e `@plugin` chegam tarde demais e não funcionam nesse arquivo.

A paleta do tmux lista todo atalho que tenha uma nota. Para incluir um atalho seu, use `bind -N "Descrição" ...`.

## Atualizar

Para atualizar as configurações:

```bash
cd modernizer-terminal
git pull
./install.sh
```

## Problemas comuns

| Problema | O que fazer |
|---|---|
| A instalação terminou com pendências | Siga a lista "O que falta fazer" no final. Os detalhes estão em `~/.cache/modernizer-terminal/install.log`. Depois rode `./install.sh` de novo. |
| O Zsh não abre | Saia da sessão do sistema e entre de novo, ou digite `exec zsh`. |
| Os ícones aparecem quebrados | No kitty, rode `./install.sh kitty`. Em outro terminal, escolha uma fonte Nerd Font nas preferências dele. No WSL, veja [Requisitos](#requisitos). |
| O kitty não foi instalado | Ele só é instalado automaticamente em um desktop Linux. Para instalar mesmo assim, rode `./install.sh kitty`. |
| `Ctrl+Alt+T` não abre o kitty | O atalho só é criado se estiver livre. Abra o kitty pelo menu, ou associe o atalho nas configurações de teclado. |
| `Shift+Enter` não quebra a linha | Use `Alt+Enter`. |

## Desfazer

Siga estes passos. Os dois últimos são opcionais.

1. [Volte ao shell anterior](#voltar-ao-shell-anterior).
2. [Restaure as configurações](#restaurar-as-configurações).
3. Feche o tmux e o terminal e abra de novo. Se o shell mudou, saia da sessão do sistema e entre outra vez.
4. [Desfaça o terminal padrão e o atalho](#terminal-padrão-e-atalho) `Ctrl+Alt+T`, se o instalador os tiver criado.
5. Opcional: [remova o que sobrou](#remover-o-que-sobrou-opcional), como programas, fontes e complementos que você não usava antes.
6. Opcional: [apague o backup](#apagar-o-backup-opcional) quando tiver certeza de que está tudo certo.

### Voltar ao shell anterior

Cole este comando. Se ele pedir sua senha, digite e aperte `Enter`.

```bash
s=~/.modernizer-terminal-backup/original/shell-anterior.txt
if [ -s "$s" ]; then chsh -s "$(< "$s")"; else echo "O instalador não trocou o seu shell."; fi
```

### Restaurar as configurações

O estado anterior à primeira instalação fica em `~/.modernizer-terminal-backup/original/`:

- As cópias dos seus arquivos ficam no mesmo caminho que tinham na sua pasta pessoal. Por exemplo, `~/.zshrc` está em `original/.zshrc`.
- `ausentes.txt` lista os arquivos que não existiam antes.
- `shell-anterior.txt` guarda o seu shell antigo, se o instalador o tiver trocado.

A restauração devolve os seus arquivos antigos e apaga os que o instalador criou. Qualquer mudança que você tenha feito nesses arquivos depois da instalação será perdida. Os [ajustes pessoais](#ajustes-pessoais) continuam onde estão.

<details>
<summary>Comandos para restaurar</summary>

Cole o bloco inteiro no terminal.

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

Se aparecer `Ignorado`, aquele arquivo estava fora da sua pasta pessoal ou em um local inesperado, e nada foi alterado nele. Isso acontece, por exemplo, quando `XDG_CONFIG_HOME` aponta para fora da pasta pessoal. Nesse caso, restaure o arquivo à mão.

</details>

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

<details>
<summary>Comandos para remover</summary>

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

</details>

### Apagar o backup (opcional)

O backup continua guardado. Quando tiver certeza de que está tudo certo, você pode apagá-lo com `rm -rf ~/.modernizer-terminal-backup`. Assim, uma nova instalação guarda o estado atual.

## O que é instalado

Cada módulo traz os itens abaixo. O que já estiver instalado é aproveitado, com as exceções descritas em [Requisitos](#requisitos).

### Módulo Zsh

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

### Módulo tmux

| Item | O que faz |
|---|---|
| [tmux](https://github.com/tmux/tmux) | Divide o terminal em abas e painéis e mantém as sessões abertas. |
| [TPM](https://github.com/tmux-plugins/tpm) | Gerencia e carrega os complementos do tmux. |
| [Dracula para tmux](https://github.com/dracula/tmux) | Aplica o tema Dracula e mostra CPU, memória, bateria e hora. |

O projeto também traz três recursos próprios: a [paleta de comandos](tmux/palette.sh), que busca e executa ações; o [guia de atalhos](tmux/cheatsheet.txt), aberto pelo [visualizador](tmux/show-cheatsheet.sh); e o [estilo das abas](tmux/tab-style.sh).

### Módulo kitty

| Item | O que faz |
|---|---|
| [kitty](https://github.com/kovidgoyal/kitty) | Aplicativo de terminal rápido, com abas e painéis. |
| [Dracula para kitty](https://github.com/dracula/kitty) | Aplica as cores do tema Dracula ao kitty. |
| [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts) | Fontes com os ícones usados no prompt e nas listagens. |

### Ferramentas de terminal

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

## Contribuir

Para contribuir, abra um pull request para o branch `development`. Os testes e o processo de manutenção estão em [CONTRIBUTING.md](CONTRIBUTING.md).

## Licença e créditos

O Modernizer Terminal usa a [licença MIT](LICENSE). Os arquivos de terceiros incluídos, [`kitty/dracula.conf`](kitty/dracula.conf) (do [Dracula para kitty](https://github.com/dracula/kitty)) e [`zsh/p10k.zsh`](zsh/p10k.zsh) (do [Powerlevel10k](https://github.com/romkatv/powerlevel10k)), mantêm as licenças e os créditos originais, que estão escritos nos próprios arquivos.

<details>
<summary>Projetos baixados pelo instalador</summary>

O instalador baixa estes projetos, cada um com a sua própria licença:

- **MIT:** [Oh My Zsh](https://github.com/ohmyzsh/ohmyzsh), [Powerlevel10k](https://github.com/romkatv/powerlevel10k), [fzf-tab](https://github.com/Aloxaf/fzf-tab), [zsh-autosuggestions](https://github.com/zsh-users/zsh-autosuggestions), [TPM](https://github.com/tmux-plugins/tpm), [Dracula para tmux](https://github.com/dracula/tmux), [fzf](https://github.com/junegunn/fzf), [zoxide](https://github.com/ajeetdsouza/zoxide), [yazi](https://github.com/sxyazi/yazi) e [tlrc](https://github.com/tldr-pages/tlrc) (cliente do `tldr`)
- **MIT ou Unlicense:** [ripgrep](https://github.com/BurntSushi/ripgrep)
- **MIT ou Apache 2.0:** [bat](https://github.com/sharkdp/bat) e [fd](https://github.com/sharkdp/fd)
- **BSD de 3 cláusulas:** [zsh-syntax-highlighting](https://github.com/zsh-users/zsh-syntax-highlighting)
- **Apache 2.0:** [btop](https://github.com/aristocratos/btop)
- **GPL 3.0:** [kitty](https://github.com/kovidgoyal/kitty)
- **EUPL 1.2:** [eza](https://github.com/eza-community/eza)
- **[Várias licenças](https://github.com/ryanoasis/nerd-fonts/blob/master/LICENSE):** [Nerd Fonts](https://github.com/ryanoasis/nerd-fonts)

</details>
