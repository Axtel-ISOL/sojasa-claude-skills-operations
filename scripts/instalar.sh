#!/usr/bin/env bash
# Instala las skills del kit para Claude Code.
#
#   ./scripts/instalar.sh                    copia las skills de todos los plugins a ~/.claude/skills
#   ./scripts/instalar.sh --plugin NOMBRE    solo las de un plugin (p. ej. axtel-service-manager, para otros proyectos)
#   ./scripts/instalar.sh --link             igual, pero con enlaces simbólicos (se actualizan solas al editar este kit)
#   ./scripts/instalar.sh --proyecto RUTA    las instala solo en RUTA/.claude/skills (un repo)
#
# Plugins: sojasa-soporte (proyecto Sojasa) y axtel-service-manager (Service Manager, cualquier proyecto).
# Alternativa como plugin (ver README.md):
#   claude plugin marketplace add /ruta/a/sojasa-claude-skills
#   claude plugin install axtel-service-manager@sojasa      (y/o sojasa-soporte@sojasa)
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
DESTINO="$HOME/.claude/skills"
MODO=copiar
PLUGIN="*"

while [ $# -gt 0 ]; do
  case "$1" in
    --link) MODO=enlazar ;;
    --plugin) shift; PLUGIN="$1"; [ -d "$RAIZ/plugins/$PLUGIN/skills" ] || { echo "No existe el plugin $PLUGIN" >&2; exit 1; } ;;
    --proyecto) shift; DESTINO="$(cd "$1" && pwd)/.claude/skills" ;;
    -h|--help) sed -n '2,13p' "$0"; exit 0 ;;
    *) echo "Opción desconocida: $1" >&2; exit 1 ;;
  esac
  shift
done

"$RAIZ/scripts/sincronizar_referencias.sh" >/dev/null
mkdir -p "$DESTINO"
for dir in "$RAIZ"/plugins/$PLUGIN/skills/*/; do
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
echo "Listo. Abre una sesión nueva de Claude Code y escribe / para ver las skills."
if [ "$PLUGIN" = "*" ] || [ "$PLUGIN" = axtel-service-manager ]; then
  [ -f "$HOME/.config/documentar-sm/usuario.env" ] || echo "Para documentar-tickets-sm: crea ~/.config/documentar-sm/usuario.env a partir de perfiles/usuario.ejemplo.env (o pídeselo a Claude)."
fi
