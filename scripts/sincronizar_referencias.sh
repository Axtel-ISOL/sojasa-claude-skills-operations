#!/usr/bin/env bash
# Copia los documentos de docs/ a la carpeta references/ de cada skill, para que cada
# skill funcione sola (p. ej. subida suelta a Claude.ai). La fuente de verdad es docs/:
# edita ahí y vuelve a correr este script.
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"

# plugin/skill: documentos o carpetas (terminan en /) de docs/ que necesita
MAPA="
sojasa-soporte/sojasa-contexto: 01-proyecto-y-cliente.md 02-repos.md repos/ 08-reglas.md
sojasa-soporte/sojasa-resolver-ticket: 03-forma-de-trabajo.md 08-reglas.md 09-historial-y-pendientes.md
sojasa-soporte/sojasa-diagnostico: 05-diagnostico.md 02-repos.md repos/
sojasa-soporte/sojasa-zoom-ai-studio: 06-zoom-ai-studio.md
sojasa-soporte/sojasa-despliegue: 07-despliegue.md 02-repos.md repos/
sojasa-soporte/sojasa-entregables: 04-entregables.md
axtel-service-manager/documentar-tickets-sm: 10-service-manager.md
"

copiar_md() {  # copiar_md <origen relativo a docs> <destino>
  { echo "<!-- Copia de docs/$1 generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/$1 y vuelve a correr el script. -->"
    echo
    cat "$RAIZ/docs/$1"; } > "$2"
}

echo "$MAPA" | while IFS=: read -r ruta docs; do
  [ -z "$ruta" ] && continue
  plugin="${ruta%%/*}"; skill="${ruta#*/}"
  destino="$RAIZ/plugins/$plugin/skills/$skill/references"
  [ -d "$RAIZ/plugins/$plugin/skills/$skill" ] || { echo "✗ no existe plugins/$plugin/skills/$skill" >&2; exit 1; }
  rm -rf "$destino"; mkdir -p "$destino"
  for doc in $docs; do
    if [ -d "$RAIZ/docs/$doc" ]; then
      mkdir -p "$destino/$doc"
      for f in "$RAIZ/docs/$doc"*.md; do copiar_md "$doc$(basename "$f")" "$destino/$doc$(basename "$f")"; done
    else
      copiar_md "$doc" "$destino/$doc"
    fi
  done
  echo "✓ $ruta ← $docs"
done
