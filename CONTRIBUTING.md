# Como contribuir

## Pull requests

O `main` só recebe mudanças vindas do branch `development`. Para contribuir, abra o pull request para o `development`.

Quando há um pull request para o `development` ou para o `main`, o GitHub Actions roda o ShellCheck e os testes.

## Testes

```bash
./test.sh            # avisa quais testes foram pulados
./test.sh --strict   # falha se algum teste for pulado
```

Os testes rodam em uma pasta temporária e não alteram as suas configurações.

## Manutenção

`./update-deps.sh` atualiza as versões fixadas em `deps.lock`. Ele precisa do `jq`.

Para lançar uma versão, atualize `VERSION` em `install.sh`, faça o commit e envie uma tag `vX.Y.Z` com o mesmo número. Por exemplo, para `VERSION=1.4.0`:

```bash
git tag v1.4.0
git push origin v1.4.0
```

A tag faz o GitHub Actions testar a instalação completa no Ubuntu 22.04, no Debian 12, no Fedora e no Arch e publicar a release.
