---
name: sojasa-zoom-ai-studio
description: Edita, exporta e importa skills, herramientas y orientaciones de los agentes virtuales de Zoom AI Studio de Sojasa (Centro de la Columna Vertebral) y mantiene sincronizado el repo sojasa-zcc. Úsala cuando un ticket se corrija cambiando instrucciones o herramientas de un agente de WhatsApp, chat, Facebook/Instagram o voz.
---

# Cambios en los agentes virtuales de Zoom (ZVA)

Lee `references/06-zoom-ai-studio.md` para el detalle: conceptos, estructura del JSON y técnicas.
Los helpers de navegador están en `scripts/zoom_helpers.js` y las huellas locales en `scripts/huella_skill.py`.

## Antes de tocar nada

1. **Ubica el agente y la skill activa.**
   - Repo: `~/Developer/axtel/axte-v2/sojasa-zcc/zva/<chat|voz>/<agente>/info.md` dice qué versión está activa.
   - Consola: `https://alestra-mx.zoom.us/ai-studio/virtual-agent/agents`, subcuenta **SOJASA MEXICO SC**.
     Si sale otra cuenta, pide a Martin que cambie; tú no inicias sesión.
2. **Confirma que el repo y Zoom coinciden**: exporta la skill (captura del blob) y compara huellas.
   Si difieren, avisa antes de editar. Puede haber cambios hechos solo en Zoom o solo en el repo.
3. **Propón el cambio a Martin** (qué texto y en qué skill/agente) y espera su "sí".

## Hacer el cambio

- **Ajuste de texto en instrucciones:** edita en Zoom con `__tomarEditor` → `__insertarDespues` → `__guardar`.
  Recarga y verifica. Luego replica el MISMO cambio en el JSON del repo con un script que modifique `rawText`
  y solo el op de texto de `richText`. Comprueba con `huella_skill.py` que el número de chips no cambió.
- **Cambio grande o herramientas nuevas:**
  1. Arma un JSON nuevo en el repo (copia de la versión actual con sufijo `_vN`; las herramientas también con
     sufijo, p. ej. `_wa4`, porque una herramienta no puede estar en dos skills).
  2. Impórtalo con `__cargarJsonGzipB64` + `__soltarArchivo` y verifica con huellas.
  3. Martin apaga la vieja.
- **Herramientas:**
  - máximo 20 parámetros;
  - host de producción `app-zva-api-sojasa-production.livelyglacier-e781e576.eastus.azurecontainerapps.io`;
  - variables mapeadas (`global_system.Engagement.engagementId`, teléfono del ANI).
  - **Nunca "Depurar"** (ejecuta la llamada real).
- Si el cambio necesita un parámetro nuevo en la API, **la API se despliega primero** (ver `sojasa-despliegue`).

## Al terminar

1. Actualiza `info.md` (tabla de versiones: nueva activa, vieja "desactivada") y `guidance.md` si aplica.
2. Dale a Martin, separado por destino:
   - **Skills — publicar en Zoom:** agente por agente, qué skill quedó nueva/editada y cuál debe apagar.
   - **Repo sojasa-zcc (rama `main`):** los comandos de `git add`/`commit`/`push`, mensaje en español estilo
     `fix: <qué cambia> (<ID de engagement>)`, sin Co-Authored-By.
3. Cuando Martin diga "ya lo publiqué", revisa que el agente diga **"Publicado"** y no "Publicar".
   Revisa también que la versión vieja esté apagada.

## Prohibido

- Prender/apagar skills o publicar (lo hace Martin; el clasificador lo bloquea; no buscar rodeos).
- "Depurar" en herramientas de agendado.
- Dejar Zoom y el repo desfasados.
- Reescribir `richText` completo.
