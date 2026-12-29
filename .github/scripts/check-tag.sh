#!/usr/bin/env bash
# Confere se a tag corresponde à versão do install.sh.
# Uso: .github/scripts/check-tag.sh <tag>
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/../.."
versao="$(sed -n 's/^VERSION=//p' install.sh)"
[ -n "$versao" ] || { echo "FALHOU: VERSION não encontrada em install.sh" >&2; exit 1; }
[ "${1:-}" = "v$versao" ] || { echo "FALHOU: tag '${1:-}' diferente de v$versao" >&2; exit 1; }
echo "ok: tag v$versao"
