#!/usr/bin/env bash
# Genera zips en dist/ para llevar las skills a otra cuenta o computadora:
#   dist/<plugin>-plugin.zip         cada plugin completo (Claude Code / Claude.ai con plugins):
#                                    sojasa-soporte y axtel-service-manager
#   dist/skills/<skill>.zip          cada skill suelta (para subirlas una por una a Claude.ai)
#   dist/sojasa-claude-skills.zip    el kit completo (docs + plugins + scripts)
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
"$RAIZ/scripts/sincronizar_referencias.sh" >/dev/null
rm -rf "$RAIZ/dist"; mkdir -p "$RAIZ/dist/skills"
for plugin in "$RAIZ"/plugins/*/; do
  nombre="$(basename "$plugin")"
  (cd "$RAIZ/plugins" && zip -qr "$RAIZ/dist/$nombre-plugin.zip" "$nombre" -x '*.DS_Store' '*__pycache__*')
  (cd "$plugin/skills" && for dir in */; do
    zip -qr "$RAIZ/dist/skills/${dir%/}.zip" "${dir%/}" -x '*.DS_Store' '*__pycache__*'
  done)
done
cd "$RAIZ/.."
zip -qr "$RAIZ/dist/sojasa-claude-skills.zip" "$(basename "$RAIZ")" -x '*/dist/*' '*.DS_Store' '*__pycache__*'
ls -lh "$RAIZ/dist" "$RAIZ/dist/skills"
