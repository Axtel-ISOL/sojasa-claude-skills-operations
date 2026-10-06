#!/usr/bin/env bash
# Instala las skills de Sojasa para Claude Code.
#
#   ./scripts/instalar.sh                    copia las skills a ~/.claude/skills (todas tus sesiones)
#   ./scripts/instalar.sh --link             igual, pero con enlaces simbólicos (se actualizan solas al editar este kit)
#   ./scripts/instalar.sh --proyecto RUTA    las instala solo en RUTA/.claude/skills (un repo)
#
# Alternativa como plugin (ver README.md):
#   claude plugin marketplace add /ruta/a/sojasa-claude-skills
#   claude plugin install sojasa-soporte@sojasa
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
ORIGEN="$RAIZ/plugins/sojasa-soporte/skills"
DESTINO="$HOME/.claude/skills"
MODO=copiar

while [ $# -gt 0 ]; do
  case "$1" in
    --link) MODO=enlazar ;;
    --proyecto) shift; DESTINO="$(cd "$1" && pwd)/.claude/skills" ;;
    -h|--help) sed -n '2,12p' "$0"; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; exit 1 ;;
  esac
  shift
done

"$RAIZ/scripts/sincronizar_referencias.sh" >/dev/null
mkdir -p "$DESTINO"
for dir in "$ORIGEN"/*/; do
  nombre="$(basename "$dir")"
  objetivo="$DESTINO/$nombre"
  if [ -e "$objetivo" ] || [ -L "$objetivo" ]; then
    if [ -L "$objetivo" ]; then rm "$objetivo"
    else mv "$objetivo" "$objetivo.respaldo-$(date +%Y%m%d%H%M%S)"; echo "  (respaldé la versión anterior de $nombre)"; fi
  fi
  if [ "$MODO" = enlazar ]; then ln -s "${dir%/}" "$objetivo"; else cp -R "${dir%/}" "$objetivo"; fi
  echo "✓ $nombre → $objetivo"
done
echo
echo "Listo. Abre una sesión nueva de Claude Code y escribe / para ver las skills sojasa-*."
