#!/usr/bin/env bash
# Baixa os arquivos de um RASCUNHO de release do repositório público
# (docs/api/ponte-distribuicao.md 6.1). Drafts não aparecem pela busca de tag, então acha pelo
# id. Precisa do `gh` e de GH_TOKEN no ambiente (o GITHUB_TOKEN do próprio repositório).
#
# Uso: baixar-rascunho.sh dono/repo vX.Y.Z PASTA_DESTINO
#
# ANTES de baixar qualquer coisa, confere o conjunto de assets (conferir-conjunto.sh): qualquer
# arquivo fora do esperado ou obrigatório faltando reprova.
# Só baixa os arquivos que o BUILD cria. Os que o passo de assinatura gera (.sig, latest.json,
# downloads.json, SHA256SUMS, install.sh) ficam de fora, pra a conferência valer também numa
# segunda rodada do sign-release (o upload usa --clobber).
set -euo pipefail

aqui="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
repo="${1:-}"; tag="${2:-}"; destino="${3:-}"
[ -n "$repo" ] && [ -n "$tag" ] && [ -n "$destino" ] || { echo "uso: baixar-rascunho.sh dono/repo vX.Y.Z PASTA" >&2; exit 2; }
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "tag fora do padrão vX.Y.Z: $tag" >&2; exit 2; }
versao="${tag#v}"

ids="$(gh api --paginate "repos/$repo/releases" | jq -r --arg t "$tag" '.[] | select(.draft == true and .tag_name == $t) | .id')"
quantos="$(printf '%s\n' "$ids" | grep -c . || true)"
if [ "$quantos" -ne 1 ]; then
  echo "esperava exatamente um rascunho com a tag $tag em $repo e achei $quantos." >&2
  echo "Se o rascunho existe, o GITHUB_TOKEN deste job talvez não enxergue rascunhos (precisa de contents: write)." >&2
  exit 1
fi

assets="$(gh api "repos/$repo/releases/$ids" --jq '.assets[] | [.id, .name] | @tsv')"

# Nome só com caracteres seguros: quem escreve no rascunho não escolhe caminho nenhum.
while IFS=$'\t' read -r _ nome; do
  [ -n "$nome" ] || continue
  if ! [[ "$nome" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
    echo "nome de arquivo suspeito no rascunho: $nome" >&2; exit 1
  fi
done <<< "$assets"

printf '%s\n' "$assets" | cut -f2 | bash "$aqui/conferir-conjunto.sh" "$versao"

mkdir -p "$destino"
while IFS=$'\t' read -r id nome; do
  [ -n "$nome" ] || continue
  case "$nome" in
    latest.json | downloads.json | SHA256SUMS | install.sh | *.sig) continue ;;
  esac
  echo "baixando $nome"
  gh api -H "Accept: application/octet-stream" "repos/$repo/releases/assets/$id" > "$destino/$nome"
done <<< "$assets"
[ -n "$(ls -A "$destino")" ] || { echo "o rascunho não tem arquivo nenhum" >&2; exit 1; }
