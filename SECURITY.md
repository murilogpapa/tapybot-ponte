# Segurança / Security

## Português

### Como avisar de uma falha

Se você achou uma falha de segurança na ponte do TapyBot, **não abra issue** (elas ficam
desligadas neste repositório) e não publique antes de nos avisar. Use o aviso privado de
vulnerabilidade do GitHub deste repositório (aba **Security**, "Report a vulnerability"), ou o
e-mail de segurança do TapyBot em `tapybot.app`. Conte o que viu, a versão e como reproduzir.

### Como uma versão é retirada

- Uma versão ruim é **marcada como pré-lançamento**: ela sai da posição de "Latest", e as pontes e
  a página de download deixam de enxergá-la como a versão atual.
- **Com release imutável**, um arquivo já publicado **não pode ser trocado nem apagado**. Então o
  conserto é **sempre uma versão nova** (número maior), publicada e assinada do mesmo jeito. As
  pontes só aceitam versões **maiores** que a instalada.
- Se a falha for de segurança, a versão nova pode sair marcada como **urgente**, e as pontes a
  instalam mais rápido (sempre respeitando que nunca se instala durante uma impressão controlada).

### Como conferir uma versão

Todas as versões são assinadas. Veja o passo a passo no `README.md` e a chave pública em `PUBKEY.txt`.
Arquivo que não passa na conferência não deve ser instalado: avise.

## English

### How to report a flaw

If you found a security flaw in the TapyBot bridge, **do not open an issue** (they are turned off
in this repository) and do not disclose it before telling us. Use GitHub private vulnerability
reporting for this repository (**Security** tab, "Report a vulnerability"), or the TapyBot security
e-mail listed on `tapybot.app`. Tell us what you saw, the version and how to reproduce it.

### How a version is withdrawn

- A bad version is **marked as pre-release**: it leaves the "Latest" slot, and bridges and the
  download page stop treating it as the current version.
- **With immutable releases**, a published file **cannot be replaced or deleted**. So the fix is
  **always a new version** (higher number), published and signed the same way. Bridges only accept
  **higher** versions than the installed one.
- If the flaw is a security one, the new version may be flagged as **urgent**, and bridges install
  it faster (still never during a controlled print).

### How to verify a version

Every version is signed. See the steps in `README.en.md` and the public key in `PUBKEY.txt`.
A file that fails verification must not be installed: report it.
