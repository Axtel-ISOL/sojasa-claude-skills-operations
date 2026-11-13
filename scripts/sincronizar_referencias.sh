#!/usr/bin/env bash
# Copia los documentos de docs/ a la carpeta references/ de cada skill, para que cada
# skill funcione sola (p. ej. subida suelta a Claude.ai). La fuente de verdad es docs/:
# edita ahí y vuelve a correr este script.
set -euo pipefail
RAIZ="$(cd "$(dirname "$0")/.." && pwd)"
SKILLS="$RAIZ/plugins/sojasa-soporte/skills"

# skill: documentos o carpetas (terminan en /) de docs/ que necesita
MAPA="
sojasa-contexto: 01-proyecto-y-cliente.md 02-repos.md repos/ 08-reglas.md
sojasa-resolver-ticket: 03-forma-de-trabajo.md 08-reglas.md 09-historial-y-pendientes.md
sojasa-diagnostico: 05-diagnostico.md 02-repos.md repos/
sojasa-zoom-ai-studio: 06-zoom-ai-studio.md
sojasa-despliegue: 07-despliegue.md 02-repos.md repos/
sojasa-entregables: 04-entregables.md
sojasa-documentar-tickets: 10-service-manager.md 08-reglas.md
"

copiar_md() {  # copiar_md <origen relativo a docs> <destino>
  { echo "<!-- Copia de docs/$1 generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/$1 y vuelve a correr el script. -->"
    echo
    cat "$RAIZ/docs/$1"; } > "$2"
}

echo "$MAPA" | while IFS=: read -r skill docs; do
  [ -z "$skill" ] && continue
  destino="$SKILLS/$skill/references"
  rm -rf "$destino"; mkdir -p "$destino"
  for doc in $docs; do
    if [ -d "$RAIZ/docs/$doc" ]; then
      mkdir -p "$destino/$doc"
      for f in "$RAIZ/docs/$doc"*.md; do copiar_md "$doc$(basename "$f")" "$destino/$doc$(basename "$f")"; done
    else
      copiar_md "$doc" "$destino/$doc"
    fi
  done
  echo "✓ $skill ← $docs"
done
