#!/usr/bin/env bash
# Uso do mantenedor: regenera o deps.lock com as versões estáveis atuais.
# ./update-deps.sh [commit do dracula/tmux]   (padrão: HEAD do upstream)
# Requer curl, git, jq e sha256sum.
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT
get() { curl -fsSL --retry 3 --connect-timeout 15 "$@"; }

cat >"$TMP/lock" <<'EOF'
# Dependências fixadas pelo install.sh. Para atualizar: ./update-deps.sh
# nome arquitetura versão sha256 url
EOF

# pin <nome> <repo>: baixa os arquivos das duas arquiteturas e confere o hash.
pin() {
  local name=$1 repo=$2 tag v arch go file url sum digest sums
  get "https://api.github.com/repos/$repo/releases/latest" >"$TMP/rel.json"
  tag="$(jq -r .tag_name "$TMP/rel.json")" v=${tag#v}
  sums="$(jq -r '.assets[] | select(.name | endswith("checksums.txt")) | .browser_download_url' "$TMP/rel.json")"
  : >"$TMP/sums"
  [ -z "$sums" ] || get "$sums" >"$TMP/sums"
  for arch in x86_64 aarch64; do
    go=amd64; [ "$arch" = aarch64 ] && go=arm64
    case "$name" in
      fzf) file="fzf-$v-linux_$go.tar.gz" ;;
      eza) if [ "$arch" = x86_64 ]; then file=eza_x86_64-unknown-linux-musl.tar.gz; else file=eza_aarch64-unknown-linux-gnu.tar.gz; fi ;;
      zoxide) file="zoxide-$v-$arch-unknown-linux-musl.tar.gz" ;;
      rg) file="ripgrep-$tag-$arch-unknown-linux-musl.tar.gz" ;;
      tldr) file="tlrc-$tag-$arch-unknown-linux-musl.tar.gz" ;;
      yazi) file="yazi-$arch-unknown-linux-musl.zip" ;;
      btop) file="btop-$arch-unknown-linux-musl.tar.gz" ;;
      kitty) file="kitty-$v-${arch/aarch64/arm64}.txz" ;;
      *) file="$name-$tag-$arch-unknown-linux-musl.tar.gz" ;;
    esac
    url="$(jq -er --arg f "$file" '.assets[] | select(.name == $f) | .browser_download_url' "$TMP/rel.json")" \
      || { echo "Arquivo $file não encontrado em $repo $tag" >&2; exit 1; }
    digest="$(jq -r --arg f "$file" '.assets[] | select(.name == $f) | .digest // ""' "$TMP/rel.json")"
    echo "Baixando $file" >&2
    get "$url" -o "$TMP/pkg"
    sum="$(sha256sum "$TMP/pkg" | cut -d' ' -f1)"
    if [ -n "$digest" ] && [ "$digest" != "sha256:$sum" ]; then
      echo "SHA-256 de $file difere do GitHub ($digest)" >&2; exit 1
    fi
    if [ -s "$TMP/sums" ] && ! grep -qx "$sum  $file" "$TMP/sums"; then
      echo "SHA-256 de $file difere dos checksums oficiais" >&2; exit 1
    fi
    [ -n "$digest" ] || [ -s "$TMP/sums" ] || echo "Aviso: $file sem checksum publicado para conferir" >&2
    echo "$name $arch $tag $sum $url" >>"$TMP/lock"
  done
}

pin fzf junegunn/fzf
pin eza eza-community/eza
pin zoxide ajeetdsouza/zoxide
pin bat sharkdp/bat
pin fd sharkdp/fd
pin rg BurntSushi/ripgrep
pin tldr tldr-pages/tlrc
pin yazi sxyazi/yazi
pin btop aristocratos/btop
pin kitty kovidgoyal/kitty

commit="${1:-$(git ls-remote https://github.com/dracula/tmux HEAD | cut -f1)}"
git init -q "$TMP/dracula"
git -C "$TMP/dracula" fetch -q --depth=1 https://github.com/dracula/tmux "$commit"
commit="$(git -C "$TMP/dracula" rev-parse FETCH_HEAD)"
cat >>"$TMP/lock" <<EOF
# Plugin fixado por commit: nome arquitetura commit - url
dracula-tmux any $commit - https://github.com/dracula/tmux
EOF

cat "$TMP/lock" >"$REPO/deps.lock"
echo "deps.lock atualizado." >&2
