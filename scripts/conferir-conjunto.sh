#!/usr/bin/env bash
# Confere o CONJUNTO de arquivos de um rascunho (docs/api/ponte-distribuicao.md 3.1 e 6.1).
# Lê os nomes dos assets do rascunho na entrada padrão, um por linha. Reprova se:
#   - houver qualquer nome fora do conjunto esperado (quem tem só o token de publicação poderia
#     ter subido um arquivo a mais), ou nome repetido;
#   - faltar um arquivo obrigatório (Windows NSIS e MSI, Linux deb e AppImage).
# Opcionais: o Mac (dmg e app.tar.gz) e o pacote sem tela (arm64).
# Também são aceitos, porque a própria assinatura os gera: o .sig de cada arquivo de atualização,
# latest.json, latest.json.sig, downloads.json, SHA256SUMS, SHA256SUMS.sig e install.sh.
# Uso: conferir-conjunto.sh X.Y.Z < nomes.txt
set -euo pipefail
export LC_ALL=C

versao="${1:-}"
[[ "$versao" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "uso: conferir-conjunto.sh X.Y.Z < nomes" >&2; exit 2; }

p="tapybot-ponte_${versao}"
obrigatorios=(
  "${p}_windows_x64-setup.exe"
  "${p}_windows_x64.msi"
  "${p}_linux_x64.deb"
  "${p}_linux_x64.AppImage"
)
opcionais=(
  "${p}_macos_universal.dmg"
  "${p}_macos_universal.app.tar.gz"
  "${p}_linux_arm64_headless.tar.gz"
)
# Arquivos de atualização: cada um ganha um .sig (o dmg não).
assinados=(
  "${p}_windows_x64-setup.exe"
  "${p}_windows_x64.msi"
  "${p}_linux_x64.deb"
  "${p}_linux_x64.AppImage"
  "${p}_macos_universal.app.tar.gz"
  "${p}_linux_arm64_headless.tar.gz"
)
gerados=(latest.json latest.json.sig downloads.json SHA256SUMS SHA256SUMS.sig install.sh)

permitidos=("${obrigatorios[@]}" "${opcionais[@]}" "${gerados[@]}")
for a in "${assinados[@]}"; do permitidos+=("$a.sig"); done

presentes="$(cat)"
falha=0
vistos=""
while IFS= read -r nome; do
  [ -n "$nome" ] || continue
  if [[ $'\n'"$vistos"$'\n' == *$'\n'"$nome"$'\n'* ]]; then
    echo "NOME REPETIDO no rascunho: $nome"; falha=1
  fi
  vistos="$vistos"$'\n'"$nome"
  achou=0
  for ok in "${permitidos[@]}"; do
    if [ "$nome" = "$ok" ]; then achou=1; break; fi
  done
  if [ "$achou" -eq 0 ]; then
    echo "FORA DO CONJUNTO ESPERADO: $nome"; falha=1
  fi
done <<< "$presentes"

for obrig in "${obrigatorios[@]}"; do
  if [[ $'\n'"$presentes"$'\n' != *$'\n'"$obrig"$'\n'* ]]; then
    echo "FALTA arquivo obrigatório: $obrig"; falha=1
  fi
done

if [ "$falha" -ne 0 ]; then
  echo "o rascunho não bate com o conjunto esperado da 3.1: reprovado" >&2
  exit 1
fi
echo "conjunto de arquivos ok ($(printf '%s\n' "$presentes" | grep -c .) arquivos)"
