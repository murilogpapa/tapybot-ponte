#!/usr/bin/env bash
# Compara, arquivo por arquivo, a lista de SHA-256 calculada do rascunho com a lista `sha256-list`
# do run do repositório privado (docs/api/ponte-distribuicao.md 6.1). Reprova se faltar, sobrar ou
# diferir qualquer arquivo.
#
# Uso: comparar-lista-privada.sh vX.Y.Z LISTA_CALCULADA MODO_MINIMO(true|false)
# Ambiente: GH_TOKEN = PONTE_BUILD_READ_TOKEN (só "Actions: Read-only" do repositório privado),
#           BUILD_REPO = variable PONTE_BUILD_REPO (dono/repo do privado).
#
# Formato do artefato `sha256-list` do job `rascunho` do bridge-release.yml: um arquivo
# `sha256-list.txt` com "<sha256>  <nome>" por linha, ordenado por nome (locale C), com os nomes
# finais da tabela 3.1. O run é o do bridge-release.yml com branch = `ponte-<tag>` (ex.:
# ponte-v1.0.0), evento push e status success.
#
# Sem o token (ou sem a variable): REPROVA, a não ser que MODO_MINIMO seja true. No modo mínimo só
# avisa e deixa o hash da lista inteira pra o Murilo comparar à mão com o do resumo do job
# `rascunho` do privado. Escreve modo=completo|minimo em $GITHUB_OUTPUT (se existir).
set -euo pipefail

tag="${1:-}"; lista="${2:-}"; minimo="${3:-false}"
[[ "$tag" =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "tag fora do padrão vX.Y.Z: $tag" >&2; exit 2; }
[ -f "$lista" ] || { echo "lista calculada não existe: $lista" >&2; exit 2; }
[ "$minimo" = "true" ] || [ "$minimo" = "false" ] || { echo "MODO_MINIMO tem que ser true ou false" >&2; exit 2; }

saida() { if [ -n "${GITHUB_OUTPUT:-}" ]; then echo "modo=$1" >> "$GITHUB_OUTPUT"; fi; }

if [ -z "${GH_TOKEN:-}" ] || [ -z "${BUILD_REPO:-}" ]; then
  if [ "$minimo" = "true" ]; then
    echo "::warning::PONTE_BUILD_READ_TOKEN ou PONTE_BUILD_REPO ausente e modo_minimo ligado: só o hash da lista inteira vai ser conferido, e À MÃO. Compare $(sha256sum "$lista" | cut -d' ' -f1) com o do resumo do job rascunho do repositório privado."
    saida minimo
    exit 0
  fi
  echo "PONTE_BUILD_READ_TOKEN (secret do repositório) ou PONTE_BUILD_REPO (variable) ausente: não dá pra conferir arquivo por arquivo." >&2
  echo "Crie os dois (9.3, passo 5b) ou dispare de novo com a entrada modo_minimo marcada, sabendo que aí a comparação é só à mão." >&2
  exit 1
fi

run_id="$(gh api "repos/$BUILD_REPO/actions/workflows/bridge-release.yml/runs?event=push&branch=ponte-$tag&status=success&per_page=1" --jq '.workflow_runs[0].id // empty')"
if [ -z "$run_id" ]; then
  echo "não achei run verde do bridge-release.yml pra ponte-$tag em $BUILD_REPO" >&2; exit 1
fi
destino="$(mktemp -d)"
gh run download "$run_id" --repo "$BUILD_REPO" --name sha256-list --dir "$destino"
[ -f "$destino/sha256-list.txt" ] || { echo "o artefato sha256-list não tem sha256-list.txt" >&2; exit 1; }
echo "lista do build privado (run $run_id):"
cat "$destino/sha256-list.txt"

# Reprova se faltar, sobrar ou diferir qualquer arquivo.
awk '
  NR == FNR { priv[$2] = $1; next }
  { calc[$2] = $1 }
  END {
    falha = 0
    for (n in priv) {
      if (!(n in calc)) { print "FALTA no rascunho: " n; falha = 1 }
      else if (priv[n] != calc[n]) { print "DIFERE: " n; falha = 1 }
    }
    for (n in calc) if (!(n in priv)) { print "SOBRA no rascunho: " n; falha = 1 }
    exit falha
  }' "$destino/sha256-list.txt" "$lista"
echo "Conferência automática ok: o rascunho tem exatamente os arquivos do build privado (run $run_id)."
saida completo
