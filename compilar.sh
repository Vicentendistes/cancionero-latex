#!/usr/bin/env bash
# Script de compilación para macOS y Linux.
# Uso: ./compilar.sh            (compila main.tex)
#      ./compilar.sh setlist.tex (compila otro archivo .tex)

set -euo pipefail
cd "$(dirname "$0")"

ARCHIVO="${1:-main.tex}"

if ! command -v lualatex >/dev/null 2>&1; then
  echo "Error: no se encontró LuaLaTeX." >&2
  echo "En macOS instala MacTeX (brew install --cask mactex-no-gui), o usa Overleaf con LuaLaTeX." >&2
  exit 1
fi

lualatex -interaction=nonstopmode -halt-on-error -file-line-error "$ARCHIVO"
PDF="${ARCHIVO%.tex}.pdf"
echo "PDF listo: $PDF"
