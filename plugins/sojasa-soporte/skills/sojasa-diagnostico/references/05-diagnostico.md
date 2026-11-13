<!-- Copia de docs/05-diagnostico.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/05-diagnostico.md y vuelve a correr el script. -->

# Diagnóstico: cómo averiguar qué pasó

**Todo es de solo lectura.**
- No se crean citas de prueba en producción.
- No se usa "Depurar" en Zoom.
- No se disparan campañas.
- Si una consulta toca producción, se le dice a Martin qué se consultó.

Orden recomendado para un reporte:
1. Lo que mandó el cliente: ticket, `.eml` y capturas de SIHOWIN.
2. La conversación: transcript y tracing del engagement.
3. Lo que hizo la API: logs en Azure y endpoints de lectura.
4. Lo que hay hoy en la agenda: endpoints de lectura; la clínica pudo editar la cita después.
5. El código y la skill que corresponden, para explicar el **porqué**.

Horas:
- los logs y la API de Zoom están en **UTC**; CDMX = UTC−6;
- en los correos al cliente, siempre hora de México.

## 1. Archivos de Zoom que manda Martin

Vienen de `~/Downloads/`. Los descarga de Zoom, de la conversación del engagement.

| Archivo | Qué trae | Cómo leerlo |
|---|---|---|
| `zva_transcript_<ID>.json` | Diálogo de chat / WhatsApp / Messenger (mensajes del paciente y del bot con timestamp) | Reconstruir qué pidió el paciente y qué le prometió el bot (precio, "sin costo", fecha) |
| `zva_llm_transcript_<ID>.json` | Llamadas de voz: turnos del LLM | Igual, para voz |
| `zva_tracing_<ID>.json` | Skills elegidas, **herramientas llamadas con sus parámetros y respuestas** | Ver qué mandó el bot a la API (p. ej. si mandó `codigo_promocion`, `es_segunda_vez`, `engagement_id`, `site_id`) y qué le respondió (`success`, `costo_base`, `is_segunda_vez`, alternativas) |

Estructura:
- **`zva_tracing_<ID>.json`:** `[{engagementId, tracingEvents[]}]`.
  - Cada evento trae `eventType` (`userInput`, `llmExecute`, `apiCallTool`, `flowTriggered`, `buildInTool`, `kbTool`,
    `agentSessionEnded`), `startTimeUtc` y `data`.
- **`zva_transcript_<ID>.json` / `zva_llm_transcript_<ID>.json`:**
  `[{engagementId, startTime, endTime, conversation:[{from, timestamp, messageType, text}]}]`.
  - En el `llm_transcript` de voz, `startTime` viene en hora local y los mensajes en UTC.

Lectura rápida del tracing:

```python
import json
d = json.load(open('zva_tracing_<ID>.json'))[0]
for e in d['tracingEvents']:
    t, ts, da = e['eventType'], e.get('startTimeUtc', '')[11:19], e.get('data', {})
    if t == 'llmExecute' and da.get('llmExecution', {}).get('toolName'):
        print(ts, 'LLM->TOOL', da['llmExecution']['toolName'], da['llmExecution'].get('toolArgs'))
    elif t == 'apiCallTool':
        h = da.get('httpDetail', {})
        print(ts, 'API', da.get('toolName'), h['request'].get('method'), h['request'].get('url'),
              h['request'].get('body'), h['response'].get('statusCode'))
```

Qué buscar:
- la herramienta de agendado nunca se invocó (el bot confirmó sin agendar);
- `toolArgs` con valores inventados (p. ej. `site_id`);
- **HTTP 400 en 0 ms** sin petición: Zoom rechazó la llamada porque faltaba un parámetro obligatorio;
- banderas de la respuesta: `cita_ya_existente`, `requiere_confirmacion`, `promocion_aplicada`, `costo_base`,
  `is_segunda_vez`, `typification_context`;
- en chats, `global_system.Consumer.phoneNumber1 = "null"` (no hay teléfono);
- `endReasonCategory` al cerrar la sesión.

El `.eml` se lee con `email.message_from_file(f, policy=email.policy.default)`.

Preguntas típicas que responde el tracing:
- ¿El bot llamó a la herramienta correcta?
- ¿Mandó el parámetro que debía?
- ¿La API respondió algo distinto de lo que el bot le dijo al paciente?

Si la API devolvió $800 y el bot dijo $400, el error es de la skill (no verificó el costo confirmado).

## 2. API de Zoom (app Server-to-Server, solo lectura)

Las credenciales son las del dashboard: Container App `app-omnichannel-sojasa`, `rg-sojasa-prod`, variables de entorno
`ZOOM_CC_CLIENT_ID` y `ZOOM_CC_ACCOUNT_ID`, y secreto `zoom-cc-client-secret`.
**Se leen a variables sin imprimirlas:**

```bash
APP=app-omnichannel-sojasa; RG=rg-sojasa-prod
CID=$(az containerapp show -n $APP -g $RG --query "properties.template.containers[0].env[?name=='ZOOM_CC_CLIENT_ID'].value" -o tsv)
AID=$(az containerapp show -n $APP -g $RG --query "properties.template.containers[0].env[?name=='ZOOM_CC_ACCOUNT_ID'].value" -o tsv)
SEC=$(az containerapp secret show -n $APP -g $RG --secret-name zoom-cc-client-secret --query value -o tsv)
TOKEN=$(curl -s -X POST "https://zoom.us/oauth/token?grant_type=account_credentials&account_id=$AID" -u "$CID:$SEC" \
  | python3 -c 'import sys,json;print(json.load(sys.stdin)["access_token"])')
```

Si la variable de entorno es una referencia a un secreto (`secretRef`), leer el secreto con `az containerapp secret show`.
**Nunca hacer `echo` de las variables.**

| Endpoint | Para qué | Notas |
|---|---|---|
| `GET https://api.zoom.us/v2/virtual_agent/report/engagements?from=YYYY-MM-DD&to=YYYY-MM-DD&agent_types=ai_chat\|ai_voice&page_size=300` | Conversaciones del bot | **Solo trae chats cerrados.** Zoom cierra cada chat 24 h después de iniciado, así que un chat de hoy aparece mañana. `from`/`to` filtran por cierre. A veces no trae una conversación que sí existe |
| `GET /v2/virtual_agent/report/transcripts?from&to&agent_types=ai_chat` | Transcripción de chats | Los timestamps de los mensajes (`DD/MM/YYYY HH:MM:SS:mmm`, UTC) dicen cuándo estuvo activo el chat |
| `GET /v2/contact_center/engagements/{id}` | Detalle de un engagement (teléfono del consumidor en chats). Trae `flows`, `queues`, `transfer_count` y `events` (Start, Variable, Condition, Nlp Bot, Collect Input, Route To, Takeover…): **sirve para confirmar si el bot transfirió de verdad** (sin evento Route To y con "No Queue Used", la transferencia nunca ocurrió; 16/10/2026, `VyVCQlx7QYismCtN8ds-mw`) | Para conversaciones solo de bot a veces responde "Engagement does not exist". `/events` solo funciona en voz y video |
| `GET /v2/contact_center/recordings?from&to&page_size=300` | Llamadas grabadas (bot y personal) | `from`/`to` son días UTC; para un día de México, usar límites ISO exactos |
| `GET /v2/contact_center/recording/playback/{id}` | Audio | Responde 302 a una URL firmada de file.zoom.us |
| `GET https://zoom.us/v2/contact_center/recording/transcripts/download/{id}?type=voice` | Transcripción WebVTT de una llamada | — |

- **La app S2S no puede listar engagements en curso** (falta el scope `contact_center:read:list_engagements:admin`).
- **Si un ID no sale en la API**, buscarlo en la interfaz de Zoom: Análisis e informes → Agentes virtuales → Informes →
  Detalles de conversación (buscador por ID, teléfono o nombre). Si los informes salen en ceros, el navegador está en
  otra subcuenta: Martin cambia a SOJASA MEXICO SC.
- **Rastreo (tracing) desde la interfaz nueva (12/11/2026):** abrir
  `https://alestra-mx.zoom.us/ai-studio/report#/analytics/reports/conversation-details?tab=overview&agentId=<agentId>&start=AAAA-MM-DD&end=AAAA-MM-DD&test=false`,
  buscar el ID en «Buscar por ID…» (Enter), menú «…» de la fila → «Ver rastreo de agentes» → «Exportar» → «Exportar eventos de
  rastreo de agentes»: baja `zva_tracing_<ID>.json` a `~/Downloads` (moverlo al scratchpad; trae datos del paciente).
  - Los filtros del panel derecho (periodo y agente) se quedan guardados y ganan a los de la URL: si no aparece el ID, «Restablecer»
    y revisar el periodo. No usar «Marcar para revisión» ni «Autorizar acceso a los datos».
  - En el rastreo, cada paso del LLM es texto (`outputText`) o una herramienta (`toolName`). Una transferencia real se ve como
    `toolName: Transferir_a_Humano` seguido de `flowTriggered` con «support.channel.contacted»; si el LLM solo escribe «te comunico
    con recepción» y después llega otro `userInput`, no transfirió.
  - Para medir transferencias en chats por rango de fechas (texto fijo de la habilidad vs anuncios libres, y si hubo cola), se usó un
    script de solo lectura con `/virtual_agent/report/transcripts` + `/contact_center/engagements/{id}` (12/11/2026).

## 3. Logs de la API en Azure (Log Analytics)

- **API db_sojasa y dashboard:** workspace `78593cd4-83d9-4872-afc9-7490b844b6df`, tabla `ContainerAppConsoleLogs_CL`,
  campo `Log_s`.
- **Retención:** unos 30 días. Suscripción `COLABORACION-DESARROLLOS-PROD-01-ALESTRA-AI`.
- **Servicio de campañas:** workspace `61d5c660-5091-459d-84bc-9b6bc7bb092b` (entorno `env-zva-api-sojasa`, app
  `sojasa-outbound-campaigns`).
- **Mapa de entornos y workspaces:**
  ```bash
  az containerapp env list --query "[].{name:name, rg:resourceGroup, ws:properties.appLogsConfiguration.logAnalyticsConfiguration.customerId}" -o table
  ```
- **Columnas útiles:** `TimeGenerated`, `ContainerAppName_s`, `RevisionName_s`, `ContainerGroupName_s`, `Log_s`.

```bash
az monitor log-analytics query -w 78593cd4-83d9-4872-afc9-7490b844b6df -o table --analytics-query "
ContainerAppConsoleLogs_CL
| where TimeGenerated between (datetime(2026-09-28 15:00) .. datetime(2026-09-28 17:00))
| where ContainerAppName_s == 'app-zva-api-sojasa-production'
| where Log_s has '5512345678'
| project TimeGenerated, Log_s | order by TimeGenerated asc"
```

Más queries que funcionaron:

```kql
// Retención y volumen por app
ContainerAppConsoleLogs_CL | summarize oldest=min(TimeGenerated)
ContainerAppConsoleLogs_CL | where TimeGenerated > ago(20d) | summarize n=count() by ContainerAppName_s

// INSERT original de la cita (datos con los que la creó el bot), en una ventana de segundos
ContainerAppConsoleLogs_CL
| where TimeGenerated between (datetime(2026-09-21T17:36:00Z) .. datetime(2026-09-21T17:36:30Z))
| where ContainerAppName_s == 'app-zva-api-sojasa-production'
| where Log_s has 'INSERT INTO' and Log_s has 'HPAGENDACITAS' | project TimeGenerated, Log_s

// Validar una revisión recién desplegada (filtrar por RevisionName_s, no solo por hora)
ContainerAppConsoleLogs_CL
| where TimeGenerated > datetime(2026-10-05T21:10:00Z)
| where RevisionName_s == 'app-zva-api-sojasa-production--0000087'
| summarize smart=countif(Log_s contains 'POST /appointments/smart-booking'),
            getapplock=countif(Log_s contains 'EXEC @r = sp_getapplock')

// Acciones de usuarios en el dashboard (p. ej. ejecuciones manuales de campañas)
ContainerAppConsoleLogs_CL
| where TimeGenerated > datetime(2026-09-21T00:00:00Z) | where ContainerAppName_s == 'app-omnichannel-sojasa'
| where Log_s contains 'campa' and (Log_s contains 'confirmacion' or Log_s contains 'Manual')
| project TimeGenerated, Log_s=substring(Log_s,0,330) | order by TimeGenerated asc
```

- **Quitar ruido de SQLAlchemy:**
  `| where Log_s !contains 'sqlalchemy' and Log_s !startswith 'FROM' and Log_s !startswith 'WHERE'`.
- **Cadenas útiles del dashboard:** `Manual campaña run triggered`, `whatsapp bulk send executed`, `ZVA recording ready`.

Recetas:
- **Ubicar el agendado:** buscar por los 10 dígitos del teléfono, por el `CVE_CITA` o por el engagement.
- **Ver los datos originales:** el `INSERT INTO [HPAGENDACITAS]` trae los datos **con los que el bot creó la cita**
  (teléfono, correo, observaciones). La clínica suele editar la cita después, así que SIHOWIN hoy puede no coincidir.
- **Encontrar el `CVE_CITA`** si no se tiene:
  `GET /appointments/?site_id=<sede>&fecha_desde=DD/MM/YYYY&fecha_hasta=DD/MM/YYYY` (citas ALESTRA de la sede).
- **Seguir el agendado:** buscar las frases de `repos/db_sojasa.md` → "Logs para rastrear un agendado":
  `smart-booking`, `Discrepancia 1ra/2da vez`, `Using promo sihowin override`, `Successfully created ALESTRA
  appointment`, `engagement … guardado en observaciones`, `Guard anti doble-agenda`, `Candado smart-booking`.
- **Horas:** el prefijo del log está en UTC, pero los `datetime(...)` de los parámetros SQL están en hora CDMX.
- **KQL:** algunas palabras son reservadas (p. ej. `first` como nombre de columna da error). Renombrar
  (`primero = min(TimeGenerated)`).

### Comandos `az` y `gh` (sin mostrar secretos)

```bash
# revisiones activas con imagen, tráfico y salud
az containerapp revision list -n app-zva-api-sojasa-production -g rg-sojasa-prod \
  --query "[?properties.active].{rev:name,img:properties.template.containers[0].image,traffic:properties.trafficWeight,h:properties.healthState}" -o table
# solo NOMBRES de variables (y si son secretRef)
az containerapp show -n app-omnichannel-sojasa -g rg-sojasa-prod --query "properties.template.containers[0].env[].{name:name,secretRef:secretRef}" -o tsv
# flags AUTO_* de las campañas (valores no secretos)
az containerapp show -n sojasa-outbound-campaigns -g rg-zva-api-sojasa --query "properties.template.containers[0].env[?contains(name,'AUTO_')].{n:name,v:value}" -o tsv
# logs en vivo y réplicas
az containerapp logs show --name sojasa-outbound-campaigns --resource-group rg-zva-api-sojasa --tail 300
az containerapp replica list -n app-zva-api-sojasa-production -g rg-sojasa-prod --query "[].{replica:name,estado:properties.runningState}" -o table
# GitHub Actions (siempre con --repo)
gh run list --repo Axtel-ISOL/db_sojasa --workflow deploy.yml -L 5 --json databaseId,status,conclusion,headSha,createdAt
gh run view <id> --repo Axtel-ISOL/db_sojasa --log-failed
curl -s https://www.githubstatus.com/api/v2/incidents/unresolved.json   # ¿hay incidente en GitHub?
```

## 4. Endpoints de solo lectura de db_sojasa

Host: `https://app-zva-api-sojasa-production.livelyglacier-e781e576.eastus.azurecontainerapps.io`

| Pregunta | Endpoint |
|---|---|
| ¿Qué historial tiene este teléfono en las 6 sedes? | `GET /clients/{tel}/cross-site-lookup` |
| ¿Le toca 2a vez sin costo? | `GET /patients/{tel}/pricing-eligibility?especialidad=Columna&site_id=queretaro` |
| ¿Qué precio y promos le saldrían? | `GET /precios/?site_id=…&consulta_nombre=…&modalidad=…&telefono=…&mensaje_cliente=…` |
| ¿Qué citas ALESTRA tiene ese teléfono en una sede? | `GET /appointments/phone/{tel}?site_id=…` |
| ¿Qué citas creó el bot en un rango? | `GET /appointments/?site_id=…&fecha_desde=DD/MM/YYYY&fecha_hasta=…` |
| ¿Qué horarios había? | `GET /appointments/available-slots?site_id=…&consulta_nombre=…&fecha=…` |
| ¿El portal de video lo encuentra? | `GET /video-consulta/phone/{tel}/exists` |
| ¿Qué jobs de WhatsApp/correo se le enviaron? | `GET /appointments/{tel}/job-status` |
| ¿Qué médicos aparecen? | `GET /doctors/?site_id=…` y `GET /medical-services/?site_id=…` |
| ¿Está viva cada sede? | `GET /system/health/all-sites` |

Otros útiles:
- `GET /clients/{tel}/cross-site-lookup?detail=full&include_cancelled=true`, o `&identifier_type=email|folio`;
- `GET /clients/search?nombre=&apellido_paterno=&site_id=`;
- `GET /promociones/?site_id=`, `GET /promociones/catalogo?site_id=`;
- `GET /system/fecha?fecha=`, `GET /system/sites/{site}/bot-stats`, `GET /openapi.json`;
- campañas (solo lectura): `/health`, `/status?job=confirmacion`.

Las peticiones de Zoom traen el header `x-zm-aid`; sin él, la API responde con status HTTP normal.

⚠️ **Nunca "probar" con endpoints que escriben.** El 07/09 un `POST /confirm` de prueba confirmó una cita real.
Si hace falta ver una validación, usar valores inválidos que corten antes de escribir (p. ej.
`PATCH /appointments/phone/{tel}/modalidad?new_modalidad=sonda_invalida`), y solo con el OK de Martin.

## 5. Revisar la skill que actuó

1. Con el tracing se sabe qué skill y qué herramientas se usaron.
2. Abrir el JSON en `sojasa-zcc/zva/<chat|voz>/<agente>/` (la versión activa según `info.md`) y leer `rawText`.
3. Encontrar la instrucción que llevó al comportamiento, o la que falta.
4. Si hay duda de que el repo esté al día, exportar la skill de Zoom y comparar (`06-zoom-ai-studio.md`).

## 6. Trampas conocidas

| Trampa | Qué pasa |
|---|---|
| Chats del día | Aparecen en la API ~24 h después; para ligar un chat a una cita, usar los timestamps del transcript, no la ventana de 24 h |
| Conversación iniciada antes de publicar | Sigue con la versión vieja de la skill (p. ej. cita sin `[ENG:]`) |
| SIHOWIN editado por la clínica | Teléfono o datos distintos a los que vio el bot; mirar el INSERT original en los logs |
| Paciente con dos números | El bot ve el historial del número desde el que escribe; el otro número "no existe" para esa conversación |
| Asistencia sin marcar | `ACUDIO_PAC=0` hace que una 2a vez se registre como 1a |
| Respuestas de la API a Zoom | Siempre 200 (con `success:false` en el cuerpo); no fiarse del status del access log |
| Subcuenta equivocada en el navegador | Zoom muestra otra cuenta ("Axtel / Alestra") o informes en ceros; Martin cambia de cuenta |
| `gh` sin `--repo` | Puede mostrar runs de otro remoto |
| Retención de logs | ~30 días; casos más viejos solo con lo que haya en SIHOWIN, Zoom y los adjuntos |
