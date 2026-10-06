<!-- Copia de docs/06-zoom-ai-studio.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/06-zoom-ai-studio.md y vuelve a correr el script. -->

# Zoom AI Studio: agentes virtuales (ZVA) de Sojasa

## Dónde está

- **Consola:** `https://alestra-mx.zoom.us/ai-studio/virtual-agent/agents`, en la **subcuenta SOJASA MEXICO SC**.
  Si la consola o los informes salen vacíos o con otros agentes, la sesión está en otra subcuenta (p. ej.
  "Axtel / Alestra"). Martin cambia de cuenta; Claude no inicia sesión.
- **Editor de un agente:** `/ai-studio/virtual-agent/unified/<agentId>`.
- **Respaldo en git:** el repo `sojasa-zcc` (`zva/chat/<agente>/`, `zva/voz/<agente>/`) guarda el export JSON de
  cada skill, la orientación (`guidance.md`) y un `info.md` con las versiones activas. Ver `02-repos.md`.

## Conceptos

- **Agente:** un bot por canal: WhatsApp primera vez, WhatsApp cliente existente, Facebook/Instagram, chat web
  (español e inglés), voz primera vez y voz cliente existente.
- **Habilidad (skill):** instrucciones + herramientas + una descripción de cuándo usarla (`triggerDesc`).
  El LLM elige la skill por esa descripción. **Las skills no se invocan entre sí.**
- **Herramienta (tool):** llamada HTTP a la API `db_sojasa` (host de producción
  `app-zva-api-sojasa-production.livelyglacier-e781e576.eastus.azurecontainerapps.io`), con parámetros que el
  LLM llena o que se mapean a variables (p. ej. `global_system.Engagement.engagementId`, el teléfono del ANI,
  `global_custom.api.base_url_without_https`).
- **Orientación (guidance):** texto general del agente, aparte de las skills.
- **Borrador vs publicado:** todo cambio queda en borrador. El botón azul **"Publicar"** indica cambios pendientes;
  **"Publicado"** indica que no hay. El agente en vivo sigue con la versión anterior hasta publicar.
  **Publica Martin.** Una conversación que empezó antes de publicar sigue con la versión anterior.

## Reglas de Zoom que hay que respetar

1. **Una herramienta solo puede estar en una skill del agente.** Si dos skills la referencian, al guardar sale
   «El nombre "X" entra en conflicto con el nombre de la herramienta utilizada en la habilidad "Y"» y no guarda.
   Una skill vieja apagada pero aún **asignada** al agente sigue contando. Al crear una versión nueva, renombra
   sus herramientas con sufijo (`_v5`, `_wa4`…).
2. **Máximo 20 parámetros de entrada por herramienta.** Con 20 desaparece "Añadir parámetro". Para liberar uno:
   escribir el host directo en la URL y borrar el parámetro `url`.
3. **"Depurar" ejecuta la llamada real**: en herramientas de agendado crearía una cita. **No usarlo.**
4. **Prender/apagar skills y publicar lo hace Martin.** El clasificador de permisos de Claude bloquea el clic en el
   interruptor (lo trata como despliegue a producción). No buscar rodeos.
5. **Importar siempre crea una skill nueva** (pide Nombre; ignora el nombre interno del JSON). Patrón de reemplazo:
   1. importar con nombre nuevo (`…_v4`);
   2. verificar;
   3. Martin apaga la vieja y publica.
6. **Todo cambio hecho en Zoom se replica en el JSON de `sojasa-zcc` en el mismo turno** (y viceversa).
7. **Parámetros de herramientas:**
   - en **PATCH/PUT, Zoom descarta los parámetros en Query**: ponerlos en body (caso de `Change_Modality_7`, 23/09);
   - un parámetro **obligatorio** que el LLM no llena hace que Zoom responda **400 en 0 ms sin llamar a la API**;
   - si el LLM no tiene el dato, a veces lo **inventa** (p. ej. `site_id`).
   
   Los opcionales deben ser opcionales, y los datos que se conocen (teléfono, engagement), variables mapeadas.
8. **Al importar,** las referencias `#instructionId` (una skill que llama a otra) se rompen; las `#toolId` sobreviven.
9. **El `triggerDesc` de una skill de tipo flujo** (p. ej. Transferir a Humano) admite máximo 255 caracteres.

## Estructura del JSON de una skill (export)

Claves de primer nivel:
`aiAgent`, `aiAgentVersionSkills`, `aiAgentVersionSkillRefs`, `aiAgentVersionSkillFewShots`,
`aiAgentVersionSkillFlowWidgets`, `toolId2Map`, `variableId2Map`, `externalVariableId2Map`, `flowId2ResourceMap`,
`assetId2Map`, `defaultLanguage`.

- `aiAgentVersionSkills[i]`:
  - `name`, `triggerDesc`, `enable`;
  - `instructions`: un **string JSON** con una **lista** de un objeto `{richText, rawText}`.
    - `rawText`: texto plano.
    - `richText`: otro string JSON con formato Quill (`{"ops":[…]}`).
- Las herramientas aparecen dentro de `richText.ops` como chips:
  ```json
  {"insert":{"slot-tool":{"name":"Client_History_wa4","id":"9d38a8f9-…","editable":true,"hasError":false,"placeholder":false,"needSetup":false}}}
  ```
- `toolId2Map[id].basicInfo`: `name`, `description`, `type: "EXTERNAL_HTTP_CALL"`, etc. Ahí están URL, método y parámetros.

**Al editar un JSON:** modifica `rawText` y SOLO el op de texto que contiene el ancla dentro de `richText`.
Nunca reescribas el richText entero: se pierden los chips que ligan las herramientas a la skill.
Verifica que el número de chips no cambie (`scripts/huella_skill.py` de la skill `sojasa-zoom-ai-studio`).

## Técnicas en el navegador (probadas)

Los helpers están en `plugins/sojasa-soporte/skills/sojasa-zoom-ai-studio/scripts/zoom_helpers.js`.

### Exportar

Menú "…" de la skill → Exportar. Para leer el JSON sin descargar archivos, instalar antes
`__instalarCapturaExport()`: intercepta `URL.createObjectURL` y `<a download>.click()` y deja el texto en
`window.__cap`. Comparar con el repo usando `__huellas(texto)` (página) y `huella_skill.py` (local).

### Editar instrucciones

1. Abrir "Editar habilidad".
2. `__tomarEditor()` toma el `.ql-editor` más grande; `__buscarLinea('texto')` ubica dónde insertar.
3. `__insertarDespues('prefijo de la línea', ['párrafo 1', 'párrafo 2'])` escribe con
   `execCommand('insertParagraph'|'insertText')`, que Quill registra.
4. `await __guardar()` hace clic por JS en **Guardar**: por coordenadas a veces no responde. Debe salir
   "Actualización correcta".
5. Recargar, reabrir y confirmar que el texto y el número de chips quedaron.
6. Replicar el cambio en el JSON del repo.

- El editor de una herramienta se abre con un **clic real** sobre su chip (`[data-tag="tool-blot-edit-button"]`);
  `element.click()` no lo abre.
- **Variable mapeada:** "Fuente de valor" = Configurar manualmente → "Establecer valor" = Variable mapeada →
  buscar en "Variable". Si el buscador acumula texto, borrar con Backspace.

### Importar sin el selector de archivos de macOS

1. "Crear habilidad" → enlace "importar la habilidad". El enlace solo responde a clic real; el importador NO está
   en el menú "…" ni en "Añadir de la biblioteca".
2. Cargar el JSON en la página:
   - pequeño: `window.__importText = '…'`;
   - grande (~50 KB): gzip+base64 + `__cargarJsonGzipB64(b64, sha256)`, que verifica el sha256.
3. `await __soltarArchivo('Nombre.json')` dispara `dragenter`/`dragover`/`drop` en la zona punteada
   (`prism-FileUploader-dragContainer`, texto "suéltelo aquí").
4. Escribir el Nombre con clic real (triple_click + type) → "Añadir".
5. Verificar exportando y comparando huellas.
6. Avisar a Martin que apague la versión vieja y publique.

## Informes y API de Zoom (solo lectura)

Ver `05-diagnostico.md`. Puntos clave:
- `/virtual_agent/report/*` solo trae chats cerrados, unas 24 h después de iniciados.
- Si un ID no aparece en la API, buscarlo en la interfaz: Análisis e informes → Agentes virtuales → Informes →
  Detalles de conversación.
