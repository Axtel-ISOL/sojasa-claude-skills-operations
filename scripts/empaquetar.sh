#!/usr/bin/env bash
# Genera zips en dist/ para llevar las skills a otra cuenta o computadora:
#   dist/sojasa-soporte-plugin.zip   el plugin completo (Claude Code / Claude.ai con plugins)
#   dist/skills/<skill>.zip          cada skill suelta (para subirlas una por una a Claude.ai)
#   dist/sojasa-claude-skills.zip    el kit completo (docs + plugin + scripts)
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
"$RAIZ/scripts/sincronizar_referencias.sh" >/dev/null
rm -rf "$RAIZ/dist"; mkdir -p "$RAIZ/dist/skills"
cd "$RAIZ/plugins"
zip -qr "$RAIZ/dist/sojasa-soporte-plugin.zip" sojasa-soporte -x '*.DS_Store' '*__pycache__*'
cd "$RAIZ/plugins/sojasa-soporte/skills"
for dir in */; do
  zip -qr "$RAIZ/dist/skills/${dir%/}.zip" "${dir%/}" -x '*.DS_Store' '*__pycache__*'
done
cd "$RAIZ/.."
zip -qr "$RAIZ/dist/sojasa-claude-skills.zip" "$(basename "$RAIZ")" -x '*/dist/*' '*.DS_Store' '*__pycache__*'
ls -lh "$RAIZ/dist" "$RAIZ/dist/skills"
