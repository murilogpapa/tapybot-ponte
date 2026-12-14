#!/usr/bin/env bash
# Imprime a lista canônica de SHA-256 de uma pasta: "<sha256>  <nome>", um por linha, ordenada
# por nome em locale C. É o MESMO formato que o job `rascunho` do repositório privado grava no
# artefato `sha256-list` (arquivo sha256-list.txt) e que o SHA256SUMS usa.
# Uso: lista-sha256.sh PASTA
set -euo pipefail
export LC_ALL=C
pasta="${1:-}"
[ -d "$pasta" ] || { echo "uso: lista-sha256.sh PASTA" >&2; exit 2; }
cd "$pasta"
for arquivo in *; do
  [ -f "$arquivo" ] || continue
  sha256sum -- "$arquivo"
done
