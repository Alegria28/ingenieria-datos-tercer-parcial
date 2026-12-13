#!/usr/bin/env bash
# Genera reporte/reporte.pdf a partir de reporte/reporte.md.
# Requiere pandoc y weasyprint; si no están instalados usa nix-shell.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPORTE_DIR="$ROOT_DIR/reporte"
MD="$REPORTE_DIR/reporte.md"
HTML="$REPORTE_DIR/reporte.html"
PDF="$REPORTE_DIR/reporte.pdf"
CSS="$REPORTE_DIR/estilo.css"

[[ -f "$MD" ]] || { echo "No existe $MD"; exit 1; }
[[ -f "$CSS" ]] || { echo "No existe $CSS"; exit 1; }

COMOGEN="pandoc reporte.md -f markdown+pipe_tables+raw_html-implicit_figures -t html5 --standalone --css estilo.css --metadata pagetitle='Tercer examen parcial - Ingenieria de Datos I' -o reporte.html && weasyprint reporte.html reporte.pdf"

if command -v pandoc >/dev/null 2>&1 && command -v weasyprint >/dev/null 2>&1; then
  bash -c "cd '$REPORTE_DIR' && $COMOGEN"
elif command -v nix-shell >/dev/null 2>&1; then
  nix-shell -p pandoc python3Packages.weasyprint --run "cd '$REPORTE_DIR' && $COMOGEN"
else
  echo "ERROR: no se encontro pandoc/weasyprint ni nix-shell."
  echo "Instala pandoc y weasyprint, o ejecuta este script en un sistema con nix-shell."
  exit 1
fi

[[ -f "$PDF" ]] || { echo "ERROR: no se genero $PDF"; exit 1; }
echo "PDF generado: $PDF"
