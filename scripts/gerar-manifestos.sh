#!/usr/bin/env bash
# Gera os manifestos de uma release da ponte a partir de uma pasta de arquivos
# (docs/api/ponte-distribuicao.md 6.1, 6.3 e 6.4). Só usa bash, jq e sha256sum (ou shasum),
# nada é instalado. É chamado pelo sign-release.yml e pode ser testado com arquivos falsos.
#
# Uso:
#   gerar-manifestos.sh sums      --dir DIR
#   gerar-manifestos.sh latest    --dir DIR --version 1.0.0 --tag v1.0.0 --repo dono/repo [--urgent true|false] [--notes TEXTO] [--pub-date ISO]
#   gerar-manifestos.sh downloads --dir DIR --version 1.0.0 --tag v1.0.0 --repo dono/repo [--pub-date ISO]
#
# sums       grava DIR/SHA256SUMS: "<sha256>  <nome>", ordenado por nome (locale C), com todos os
#            arquivos da release, incluindo o install.sh (se houver). Ficam de fora: os .sig, o
#            próprio SHA256SUMS, o latest.json e o downloads.json.
# latest     grava DIR/latest.json no formato da 6.3. Precisa dos .sig dos arquivos de atualização
#            já criados (o `signature` é o CONTEÚDO do .sig do PRÓPRIO arquivo). O plugin do Tauri
#            procura `{os}-{arch}-{pacote}` primeiro e a chave genérica depois, então cada pacote
#            ganha a sua chave: windows-x86_64-nsis (o -setup.exe), windows-x86_64-msi,
#            linux-x86_64-appimage e linux-x86_64-deb, mais as genéricas windows-x86_64 (aponta pro
#            NSIS) e linux-x86_64 (aponta pro AppImage). Obrigatórios, cada um com .sig: exe, msi,
#            AppImage e deb. OPCIONAIS: o Mac (darwin-aarch64 e darwin-x86_64) e o pacote sem tela
#            (linux-aarch64): arquivo ausente simplesmente não entra no manifesto, sem erro.
#            Arquivo presente sem .sig é erro.
# downloads  grava DIR/downloads.json no formato da 6.4 (ids fixos). Obrigatórios: windows (exe e
#            msi), linux deb e AppImage. OPCIONAIS: macos-universal (.dmg) e linux-arm64-headless.
set -euo pipefail
export LC_ALL=C

erro() { echo "gerar-manifestos: $*" >&2; exit 1; }

sha256_de() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -- "$1" | cut -d' ' -f1
  else
    shasum -a 256 -- "$1" | cut -d' ' -f1
  fi
}

tamanho_de() { wc -c < "$1" | tr -d ' '; }

comando="${1:-}"
[ -n "$comando" ] || erro "faltou o comando (sums, latest ou downloads)"
shift

dir="" versao="" tag="" repo="" urgente="false" notas="Nova versão da ponte do TapyBot." data=""
while [ "$#" -gt 0 ]; do
  case "$1" in
    --dir) dir="${2:-}"; shift 2 ;;
    --version) versao="${2:-}"; shift 2 ;;
    --tag) tag="${2:-}"; shift 2 ;;
    --repo) repo="${2:-}"; shift 2 ;;
    --urgent) urgente="${2:-}"; shift 2 ;;
    --notes) notas="${2:-}"; shift 2 ;;
    --pub-date) data="${2:-}"; shift 2 ;;
    *) erro "opção desconhecida: $1" ;;
  esac
done

[ -n "$dir" ] && [ -d "$dir" ] || erro "--dir precisa ser uma pasta que existe"

if [ "$comando" = "sums" ]; then
  : > "$dir/SHA256SUMS"
  # O glob já vem em ordem de locale C.
  for caminho in "$dir"/*; do
    [ -f "$caminho" ] || continue
    nome="$(basename "$caminho")"
    case "$nome" in
      SHA256SUMS | latest.json | downloads.json | *.sig) continue ;;
    esac
    printf '%s  %s\n' "$(sha256_de "$caminho")" "$nome" >> "$dir/SHA256SUMS"
  done
  [ -s "$dir/SHA256SUMS" ] || erro "nenhum arquivo pra listar em $dir"
  exit 0
fi

[ "$comando" = "latest" ] || [ "$comando" = "downloads" ] || erro "comando desconhecido: $comando"

[[ "$versao" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || erro "--version tem que ser X.Y.Z, sem o v (veio '$versao')"
[ "$tag" = "v$versao" ] || erro "--tag tem que ser v$versao (veio '$tag')"
[[ "$repo" =~ ^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$ ]] || erro "--repo tem que ser dono/repositório (veio '$repo')"
[ "$urgente" = "true" ] || [ "$urgente" = "false" ] || erro "--urgent tem que ser true ou false"
[ -n "$data" ] || data="$(date -u +%Y-%m-%dT%H:%M:%SZ)"

base="https://github.com/$repo/releases/download/$tag"
nome_windows="tapybot-ponte_${versao}_windows_x64-setup.exe"
nome_msi="tapybot-ponte_${versao}_windows_x64.msi"
nome_mac_dmg="tapybot-ponte_${versao}_macos_universal.dmg"
nome_mac_tar="tapybot-ponte_${versao}_macos_universal.app.tar.gz"
nome_deb="tapybot-ponte_${versao}_linux_x64.deb"
nome_appimage="tapybot-ponte_${versao}_linux_x64.AppImage"
nome_headless="tapybot-ponte_${versao}_linux_arm64_headless.tar.gz"

exigir() { [ -f "$dir/$1" ] || erro "falta $1 em $dir"; }

if [ "$comando" = "latest" ]; then
  plataformas='{}'
  adicionar() {
    local chave="$1" arquivo="$2"
    exigir "$arquivo"
    [ -f "$dir/$arquivo.sig" ] || erro "falta $arquivo.sig (assine antes de gerar o latest.json)"
    plataformas="$(jq -c --arg k "$chave" --arg u "$base/$arquivo" --arg s "$(cat "$dir/$arquivo.sig")" \
      '. + {($k): {url: $u, signature: $s}}' <<< "$plataformas")"
  }
  adicionar windows-x86_64 "$nome_windows"
  adicionar windows-x86_64-nsis "$nome_windows"
  adicionar windows-x86_64-msi "$nome_msi"
  # O Mac é opcional (desligado até existirem os secrets APPLE_*).
  if [ -f "$dir/$nome_mac_tar" ]; then
    adicionar darwin-aarch64 "$nome_mac_tar"
    adicionar darwin-x86_64 "$nome_mac_tar"
  fi
  adicionar linux-x86_64 "$nome_appimage"
  adicionar linux-x86_64-appimage "$nome_appimage"
  adicionar linux-x86_64-deb "$nome_deb"
  if [ -f "$dir/$nome_headless" ]; then
    adicionar linux-aarch64 "$nome_headless"
  fi
  jq -n --arg version "$versao" --arg notes "$notas" --arg pub_date "$data" \
    --argjson platforms "$plataformas" --argjson urgent "$urgente" \
    '{version: $version, notes: $notes, pub_date: $pub_date, platforms: $platforms, tapybot: {urgent: $urgent}}' \
    > "$dir/latest.json"
  exit 0
fi

# downloads
arquivos='[]'
item() {
  local id="$1" so="$2" arq="$3" tipo="$4" nome="$5" obrigatorio="$6"
  if [ ! -f "$dir/$nome" ]; then
    [ "$obrigatorio" = "sim" ] && erro "falta $nome em $dir"
    return 0
  fi
  arquivos="$(jq -c --arg id "$id" --arg os "$so" --arg arch "$arq" --arg kind "$tipo" \
    --arg name "$nome" --arg url "$base/$nome" --arg sha "$(sha256_de "$dir/$nome")" \
    --argjson size "$(tamanho_de "$dir/$nome")" \
    '. + [{id: $id, os: $os, arch: $arch, kind: $kind, name: $name, url: $url, sha256: $sha, size: $size}]' <<< "$arquivos")"
}
item windows-x64 windows x64 installer "$nome_windows" sim
item windows-msi windows x64 installer "$nome_msi" sim
item macos-universal macos universal installer "$nome_mac_dmg" nao
item linux-deb linux x64 installer "$nome_deb" sim
item linux-appimage linux x64 installer "$nome_appimage" sim
item linux-arm64-headless linux arm64 headless "$nome_headless" nao

if [ -f "$dir/install.sh" ]; then
  jq -n --arg version "$versao" --arg pub_date "$data" --argjson files "$arquivos" \
    --arg url "$base/install.sh" --arg sha "$(sha256_de "$dir/install.sh")" \
    '{version: $version, pub_date: $pub_date, channel: "stable", files: $files, install_script: {url: $url, sha256: $sha}}' \
    > "$dir/downloads.json"
else
  # Sem install.sh (o do Raspberry ainda não existe): a chave install_script fica ausente.
  jq -n --arg version "$versao" --arg pub_date "$data" --argjson files "$arquivos" \
    '{version: $version, pub_date: $pub_date, channel: "stable", files: $files}' \
    > "$dir/downloads.json"
fi
