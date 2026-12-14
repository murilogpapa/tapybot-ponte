# TapyBot Bridge: versões da ponte

Este repositório publica **só os instaladores da ponte do TapyBot**, o programa que roda no
computador da oficina e conversa com as máquinas (impressoras 3D, laser e outras).

**Não tem código-fonte do app aqui.** Só as releases, a chave pública e o workflow que assina
cada versão. Issues, Discussions, Wiki, Projects e PRs ficam desligados.

English: [README.en.md](README.en.md)

## Onde baixar

- O jeito mais simples é a página de download do site, em `tapybot.app`: ela detecta o seu
  sistema e mostra o botão certo.
- Ou pegue direto na aba **Releases** deste repositório. A versão estável mais nova é a marcada
  como **Latest**.

Arquivos de cada versão (o `<v>` é o número da versão):

| Sistema | Arquivo |
|---|---|
| Windows | `tapybot-ponte_<v>_windows_x64-setup.exe` (instalador comum) e `tapybot-ponte_<v>_windows_x64.msi` (para TI de empresa) |
| macOS | `tapybot-ponte_<v>_macos_universal.dmg` (só nas versões construídas com o Mac ligado, veja abaixo) |
| Linux | `tapybot-ponte_<v>_linux_x64.deb` e `tapybot-ponte_<v>_linux_x64.AppImage` |
| Raspberry Pi (64 bits) | `tapybot-ponte_<v>_linux_arm64_headless.tar.gz` (instalado pelo comando do site) |

A ponte se atualiza sozinha: ela lê o `latest.json` e confere a assinatura antes de instalar.

## Conferir a assinatura à mão (opcional)

Tudo o que importa é assinado com a chave do updater do TapyBot. A chave **pública** está em
[`PUBKEY.txt`](PUBKEY.txt).

1. Confira a lista de hashes: baixe `SHA256SUMS` e `SHA256SUMS.sig` e verifique a assinatura com o
   [minisign](https://jedisct1.github.io/minisign/) (o `PUBKEY.txt` já está no formato do minisign; só o `.sig` está em base64):

   ```sh
   base64 -d SHA256SUMS.sig > SHA256SUMS.minisig
   minisign -V -p PUBKEY.txt -m SHA256SUMS -x SHA256SUMS.minisig
   ```

2. Confira o arquivo que você baixou contra a lista (rode na pasta onde estão os arquivos):

   ```sh
   sha256sum -c --ignore-missing SHA256SUMS
   ```

   No macOS: `shasum -a 256 -c SHA256SUMS` (avisa dos arquivos que você não baixou, é normal).

Se a verificação falhar, **não instale** e avise pelo [`SECURITY.md`](SECURITY.md).

## Licença

Uso permitido com o TapyBot, sem código-fonte. Veja [`LICENSE-USO.md`](LICENSE-USO.md).

## Nota de manutenção: o Mac

O build do Mac está **pronto mas desligado** até existirem as credenciais da Apple. Enquanto isso, as
releases têm só Windows e Linux: o `latest.json` não tem `darwin-aarch64` nem `darwin-x86_64`, o
`downloads.json` não tem `macos-universal` e o `SHA256SUMS` não lista nada do Mac. Para ligar:

1. criar os 6 secrets `APPLE_CERTIFICATE`, `APPLE_CERTIFICATE_PASSWORD`, `APPLE_SIGNING_IDENTITY`,
   `APPLE_API_ISSUER`, `APPLE_API_KEY` e `APPLE_API_PRIVATE_KEY` no ambiente `ponte-build` do
   repositório privado de build;
2. definir a variable `PONTE_MAC_ENABLED=true` nesse repositório;
3. a primeira release com Mac passa a listar `darwin-aarch64` e `darwin-x86_64` no `latest.json`.
