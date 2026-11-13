<!-- Copia de docs/repos/sojasa-zcc.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/repos/sojasa-zcc.md y vuelve a correr el script. -->

# sojasa-zcc (exports de Zoom Contact Center y agentes virtuales)

- **Ruta local:** `~/Developer/axtel/axte-v2/sojasa-zcc`
- **Remoto:** `github.com/Axtel-ISOL/sojasa-zcc`
- **Rama:** `main` (única)
- **No se despliega:** es el respaldo de lo que está en Zoom. Los cambios se aplican o importan a mano en la consola
  (ver `06-zoom-ai-studio.md`). Todo cambio en Zoom se replica aquí en el mismo turno.

## Estructura

```
sojasa-zcc/
├── readme.md          Qué son ZCC y ZVA, glosario (BH/NBH, Engagement), mapa flujo ↔ agente
├── flows/             39 exports de flujos ZCC (1 JSON por flujo) + info.md (inventario)
│   ├── .claude/settings.json   hook de Claude Code: al escribir un JSON desde flows/ actualiza flows/info.md
│   ├── voice/ (22)    IVR de entrada por sede, salientes, confirmación, pruebas
│   ├── whatsapp/ (13) CHAT-AGENT-WHATSAPP-* (bots) y WHATSAPP-RECP-* (recepciones)
│   ├── chat/ (3)      CHAT-BOT-LIVECHAT, CHAT-BOT-FB-ALL-FLOW, CHAT-BOT-IG-ALL-FLOW
│   └── video/ (1)     Video Consulta
└── zva/               8 agentes, 1 JSON por skill + info.md (índice)
    ├── chat/  agendamiento_primera vez_wspp/ · chat_agent/ · chat_agent_english/ · whatsapp_cliente existente/
    └── voz/   Cliente_Existente/ · Sojasa Outbound Campaigns 2.0/ · primera_vez_all_sites/ · primera_vez_all_sites_ENGLISH/
```

Cada carpeta de agente tiene `guidance.md` (copia del Agent Guidance), `info.md` (tabla de skills con activa/desactivada),
`skills_table.png` y un JSON por skill. Las rutas tienen espacios y paréntesis: **entrecomillar siempre**.

## Agentes virtuales

| Carpeta | Canal | Lo invocan (flujos) | Propósito | Agenda vigente (06/10/2026) |
|---|---|---|---|---|
| `chat/agendamiento_primera vez_wspp` | WhatsApp, primera vez | `CHAT-AGENT-WHATSAPP-{GDL,MIX,MTY,PUE,QRO,SAT}` ("Bot primera vez"), `-ALL` | Informes y agenda de pacientes nuevos; transfiere a recepción | `Agendar_cita_promociones_v5` |
| `chat/whatsapp_cliente existente` | WhatsApp, cliente existente | los mismos flujos ("Bot Clientes Exs") | Confirmar, cancelar, reagendar, cambiar modalidad o sucursal, agendar 2a vez | `Agendar_cita_whatsapp_v4` (tools `_wa4`) |
| `chat/chat_agent` | Chat web (es), **Facebook e Instagram** | `CHAT-BOT-LIVECHAT`, `CHAT-BOT-FB-ALL-FLOW`, `CHAT-BOT-IG-ALL-FLOW` | Agenda y trámites. El de más tráfico | `Agendar_cita_promociones_v5` |
| `chat/chat_agent_english` | Chat web (en) | `CHAT-BOT-LIVECHAT` ("Bot English") | Clon de chat_agent en inglés | `Agendar_cita_promociones_v5` |
| `voz/primera_vez_all_sites` | Voz entrante, primera vez | `Bot1eraVez-BH/NBH` en `VOICE-AGENT-LOGIC-*-FLOW` | Triaje, referidor, encuesta, agenda | `Agendar_cita_promociones_v3` |
| `voz/primera_vez_all_sites_ENGLISH` | Voz entrante, inglés | `*-INGLES-FLOW`, `MIXCOAC ENGLISH` | Igual, en inglés | `Agendar cita` |
| `voz/Cliente_Existente` ("Hector") | Voz entrante, cliente existente | `BotUserExist-*` en los `VOICE-AGENT-LOGIC-*` | Consultar, reagendar, cancelar, agendar 2a vez | `Agendar_cita_segunda_vez` |
| `voz/Sojasa Outbound Campaigns 2.0` ("Ricardo") | Voz saliente | `SOJASA OUTBOUND - MTY` | Llamar leads de HubSpot, agendar, actualizar HubSpot | cadena `agendar citas (formatted)_2.0` → `recoleccion` → `confirmar` |

Skills comunes en los de chat/WhatsApp:
`Informacion_general` (preguntas frecuentes, incluye la respuesta de aseguradoras), `Consultar_precios_promociones`,
`Modificar_cita_v2`, `Cancelar_cita_v3`, `Cambiar_modalidad`, `Historial_paciente`, `Transferir a Humano`
(skill de flujo, tipo 2).

### Discrepancias conocidas (06/10/2026)

- **`whatsapp_cliente existente`:** `Agendar_cita_whatsapp_v3.json` aún dice `enable:true`. Martin debe apagar la v3 en
  Zoom y publicar; al exportar de nuevo, actualizar el JSON.
- **`agendamiento_primera vez_wspp`:** `info.md` marca la v3 como activa, pero el JSON dice `enable:false` y el commit
  `d841921` dice que se eliminó. Corregir `info.md`.
- **Filas faltantes en `info.md`:** `Cambiar_sucursal`, las v4 de respaldo y `Consultar_precios_promociones_v2`.
- **`Cliente_Existente`:** el guidance pide la skill "Finalizar llamada", que no existe.
- **`primera_vez_all_sites`:**
  - `Encuesta_v2` trae `site_id=mixcoac` fijo en la URL (el body sí manda la sede real);
  - la skill "Transferir a live agent" muestra el texto de prueba "FALLOOOO" si falla la transferencia.
- **`Cliente_Existente` / `reagendar_cita`:** declara 6 parámetros `path` que no aparecen en la URL.
- **`finalizar_llamada` (voz):** `recording_url` está mapeado a `global_system.Engagement.recordingConsent`. Probable
  error: el flujo usa `RecordingUrl`.
- **`guidance.md` de `whatsapp_cliente existente`:** tiene dos bloques del 01/09 que no están en Zoom (pendiente de decisión).

## Flujos importantes

- **`voice/VOICE-AGENT-LOGIC-{MIX,MTY,GDL,PUE,QRO,SAT}-FLOW`:** IVR por sede.
  1. `DefineSiCteExiste` (`GET /clients/{ani}/pre-call-context`) → bot de primera vez o de cliente existente según
     horario (BH/NBH).
  2. Si no lo resuelve el bot: colas `Q_CC_*`, `Q_RX_*`, `CB_*`.
- **`voice/CONFIRMACION_CITA`:** IVR de la Campaña 1. Confirma con `POST /appointments/phone/{tel}/confirm?site_id=`.
- **`whatsapp/CHAT-AGENT-WHATSAPP-{sede}`:**
  1. recordatorio y confirmación;
  2. bot de primera vez o de cliente existente (`cross-site-lookup`);
  3. handoff a la cola `RECEPCION_{sede}`.
- **`whatsapp/WHATSAPP-RECP-{PUE,GDL,QRO,MIX,SAT,MTY}`:** 2 widgets, `Start` → `Route_to` (EnQueue) **directo a la
  cola de recepción**, sin bot. El número de recepción de cada sucursal llega directo a un humano (relevante para el
  reporte SD0005715495; `flows/info.md` dice otra cosa y está mal).
- **`whatsapp/CHAT-AGENT-WHATSAPP-ALL`:** números generales (+52 1 33 4737 5488/5489), sin sede. Desde la v24 (15/10/2026),
  cuando el bot transfiere pregunta la sucursal (1–6) y enruta a `QUEUE_MSG_RECP_<SEDE>`; si no contesta o no se
  entiende, a `QUEUE_GENERAL`.
- **`video/Video Consulta`:** valida el teléfono con `GET /video-consulta/phone/{tel}/exists` y encola en video.
- **`studioType`:** 0 voz, 1 chat web, 4 video, 12 Facebook, 13 WhatsApp, 14 Instagram.

### Números de WhatsApp por sede

| Sede | Bot | Recepción |
|---|---|---|
| Mixcoac | +52 1 55 5344 3904 | +52 1 55 5025 2721 |
| Satélite | +52 1 55 5025 2740 | +52 1 55 5025 2720 |
| Puebla | +52 1 222 644 3024 | +52 1 222 644 3003 |
| Querétaro | +52 1 442 478 0985 | +52 1 442 478 0973 |
| Monterrey | +52 1 81 8647 2631 | +52 1 81 3040 9357 |
| Guadalajara | +52 1 33 4737 5498 | +52 1 33 4737 5486 |

## Formato de un JSON de skill

- Claves de primer nivel: `aiAgent`, `aiAgentVersionSkills`, `aiAgentVersionSkillRefs`, `aiAgentVersionSkillFewShots`,
  `aiAgentVersionSkillFlowWidgets`, `toolId2Map`, `variableId2Map`, `externalVariableId2Map`, `flowId2ResourceMap`,
  `assetId2Map`, `defaultLanguage`.
- **`aiAgentVersionSkills[0]`:**
  - `name`, `triggerDesc` (cuándo la usa el LLM), `enable`;
  - `type`: 1 = instrucciones, 2 = flujo (p. ej. Transferir a Humano, sin instrucciones);
  - `instructions`, en **tres capas**:
    1. el campo es un string JSON con un array de 1 objeto `{richText, rawText}`;
    2. `richText` es otro string JSON con un Delta de Quill (`{"ops":[…]}`);
    3. `rawText` es el texto plano con marcadores.
- **Chips en `richText` y su marcador en `rawText`:**
  - `slot-tool` ↔ `#toolId{…}` (refType 1);
  - `slot-tag` ↔ `#varId{…}` (refType 2, variables);
  - `slot-instruction` ↔ `#instructionId{…}` (refType 6, otra skill).
  
  Cada chip debe tener su entrada en `aiAgentVersionSkillRefs`.
- **`toolId2Map[id]`:**
  - `basicInfo.type`: `EXTERNAL_HTTP_CALL`, `END_CALL` o `TRANSFER_TO_LIVE_AGENT`;
  - `httpConfig.basicInfo`: `url` (`https://{url}/<path>`), `method`, `requestTimeOut`;
  - `requestParameterList[]`: `location` (path/query/body/header) y `valueSource`, que puede ser:
    - `collected via llm`;
    - `set manually` + valor fijo;
    - `set manually` + `mapped variable`.
- **Variables mapeadas frecuentes:**
  - `global_custom.api.base_url_without_https` (host de la API de producción);
  - `global_system.Engagement.ANI` (teléfono);
  - `global_system.Engagement.engagementId`;
  - `global_custom.SOJASA-GRPVAR.SITE` (`site_id` en voz);
  - `global_custom.api.tipo_chat` (`referidor_hubspot`).
- **Formato de archivo:** una sola línea compacta UTF-8, sin `\u`, sin salto final. Cada diff muestra el archivo
  entero. Al editar, conservar ese formato (`json.dumps(obj, ensure_ascii=False, separators=(',', ':'))`).

## Endpoints que llaman las herramientas (resumen)

Todos van contra `app-zva-api-sojasa-production…azurecontainerapps.io` (la API `db_sojasa`), salvo los del agente de
salida, que usan `sojasa-outbound-campaigns…`.

| Agente | Endpoints |
|---|---|
| WhatsApp primera vez | `GET /appointments/available-slots`, `POST /appointments/smart-booking`, `GET /precios/`, `GET /clients/{tel}/cross-site-lookup`, `PUT/DELETE /appointments/phone/{tel}`, `PATCH …/modalidad` |
| WhatsApp cliente existente | lo anterior + `GET /patients/{tel}/pricing-eligibility` (Validar_2da_vez_wa4), `POST /appointments/phone/{tel}/confirm`, `PUT /appointments/phone/{tel}/cambiar-sucursal`, `POST /call-classification/clasificar` |
| chat_agent / english | lo de primera vez + `GET /medical-services/`, `GET /system/fecha` |
| Voz Cliente_Existente | `GET /clients/{tel}/pre-call-context`, `cross-site-lookup`, `GET/PUT/DELETE /appointments/phone/{tel}`, `available-slots`, `smart-booking`, `pricing-eligibility`, `/precios/`, `/system/fecha` |
| Voz primera vez | `available-slots`, `GET /appointments/availability-cross-site`, `smart-booking`, `/precios/`, `GET /referrers/search`, `POST /encuesta`, `/system/fecha` |
| Outbound 2.0 | campañas: `POST /contact/{tel}/call\|status\|info\|clinica\|merge-with-new/`, `POST /call/hangup`; API: `available-slots`, `smart-booking`, `/precios/`, `/medical-services/` |

## Commits

- Mensaje en español con prefijo `fix:`, `feat:` o `backup:`: qué cambió, en qué skill y en qué agente.
- Termina con el ID del reporte entre paréntesis (engagement de 22 caracteres o SD).
- Sin `Co-Authored-By`.
- Ejemplo:
  `fix: whatsapp_cliente existente valida 1a/2a vez antes de prometer consulta sin costo y manda es_segunda_vez al agendar (iGh9j8U6S9aigNMUjQp7pg)`
