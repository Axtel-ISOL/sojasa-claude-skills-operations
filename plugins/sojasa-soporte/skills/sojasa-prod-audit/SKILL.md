---
name: sojasa-prod-audit
description: Playbook para auditar producción de SOJASA (bot de voz/WhatsApp + API de citas). Cubre cómo consultar la DB de PROD (SIHOWINXE/SIHOWIN/SIHOWINQ con alestraproductivo), cómo leer los logs de la API por Azure Log Analytics, cómo trazar un engagement de voz de Zoom, y la metodología de cruzar transcript ↔ logs ↔ DB para detectar citas fantasma / sitio equivocado / médico equivocado. Use when: "por qué se agendó mal esta cita", "esta cita existe en prod?", "qué hizo la API en esta llamada", "rastrea este engagement", "audita esta llamada del bot", "consulta la base de producción", "lee los logs de la API".
---

# SOJASA — Auditoría de Producción (playbook)

Para no empezar de cero: cómo investigar por qué una llamada del bot SOJASA falló (cita fantasma, sitio equivocado, médico equivocado, no-saludo, etc.), cruzando **transcript ↔ logs de la API ↔ base de datos ↔ flujo de Zoom**.

> Complementa la skill **`zoom-transcript-search`** (esa baja audios/transcripts; ésta cruza con DB+logs).

## ⚠️ Mapa de ambientes (lo más confuso)
- **DEV/ISOL** = la base `pruebas` (usuario `alestra`), que es a la que apunta la config de la app (`app/core/db_config.py`, túneles `127.0.0.1`). **NO tiene los datos de PROD.** Si consultas vía `get_site_db` y sale vacío, es porque estás en DEV.
- **PROD** = bases `SIHOWINXE` (sat/mix/mty), `SIHOWIN` (gdl/pue), `SIHOWINQ` (qro), usuario `alestraproductivo`. Aquí viven las citas reales.
- **Dos apps de API en PROD** (mismo código, distinto deploy):
  - `app-zva-api-sojasa-production` / RG `rg-sojasa-prod` — **sirve el tráfico de voz** (rama `produccion-verdadera`). Workspace logs: `78593cd4-83d9-4872-afc9-7490b844b6df`.
  - `app-zva-api-sojasa` / RG `rg-zva-api-sojasa` (eastus) — **es el sandbox**, rama `dev` (antes `prod`). Workspace: `61d5c660-5091-459d-84bc-9b6bc7bb092b`.
  - Al 23/11/2026 ninguna herramienta de Zoom ni app de producción llama al sandbox. Antes, algunos `/clients/status` iban a la app eastus: para casos viejos, si un log no aparece en `-production`, búscalo ahí.

## 1) Consultar la DB de PROD
**Antes:** el túnel debe estar arriba (`ssh -fN sql-tunnel`; escucha en 127.0.0.1:1433–1438, Satélite incluido).
Contraseña: `export SOJASA_PROD_DB_PASSWORD='...'` (usuario `alestraproductivo`; es el `DB_PASSWORD` del `.env` del
dashboard). ⚠️ Pendiente de aplicar el parche de scripts del 08/10/2026: con él la toma sola del `.env`, Satélite va por el
túnel y el helper rechaza todo lo que no sea SELECT. SIHOWIN no se modifica por SQL en ningún caso.
Las rutas son relativas a esta skill (ver "Base directory" al cargarla):
```bash
python3 scripts/prod_db.py --site satelite --phone 5553396430
python3 scripts/prod_db.py --all-sites --phone 8343570798
python3 scripts/prod_db.py --site mixcoac --formularios \
  --sql "SELECT TOP 5 id,telefono,categoria_id,clinica_id,agendado,fec_registro FROM ENCUESTA ORDER BY fec_registro DESC"
```
Notas: Satélite va por el túnel (1433) y, si el túnel no está, cae a la IP directa 200.188.55.138, que es intermitente. `clinica_id`: 1=gdl,2=mix,3=mty,4=pue,5=qro,6=sat. Citas del bot llevan `OPERADOR='ALESTRA'`.

## 2) Leer los logs de la API (Azure Log Analytics)
```bash
az account set --subscription "2b0be4b6-87a3-4d40-b94d-db8820cfb318"   # COLABORACION-DESARROLLOS-PROD-01
az monitor log-analytics query \
  --subscription "2b0be4b6-87a3-4d40-b94d-db8820cfb318" \
  --workspace "78593cd4-83d9-4872-afc9-7490b844b6df" \
  --analytics-query "ContainerAppConsoleLogs_CL | where ContainerAppName_s == 'app-zva-api-sojasa-production' | where TimeGenerated between (datetime(2026-06-25T21:10:00Z) .. datetime(2026-06-25T21:25:00Z)) | where Log_s contains '/clients/' or Log_s contains 'smart-booking' or Log_s contains '<telefono>' | project TimeGenerated, Log_s | order by TimeGenerated asc | take 60" \
  --timespan 2026-06-25T21:00:00Z/2026-06-25T22:00:00Z -o tsv
```
- Tabla `ContainerAppConsoleLogs_CL`, mensaje en `Log_s`, app en `ContainerAppName_s`. Retención ~30 días.
- **El `--timespan` debe envolver el `between(...)` o la CLI devuelve vacío.**
- Para la app eastus usa workspace `61d5c660-...` y `ContainerAppName_s == 'app-zva-api-sojasa'`.
- **Conversión de hora:** Zoom/logs en UTC; México = UTC−6. `HPAGENDACITAS.FEC_REG` está en hora México.
- Líneas útiles: `smart-booking site_id resolution: body=..., effective=...`, `Successfully created ... cve_cita: N`, `Scheduling WhatsApp to <tel>`, `Attempting/Preferred doctor`, `Encuesta creada ... clasificada=Si/No`.

## 3) Trazar un engagement de voz de Zoom (qué nodos corrió)
Con credenciales S2S de Zoom (en `~/Developer/axtel/axte-v2/sojasa-omnichannel-platform/.env`: `ZOOM_CC_CLIENT_ID/SECRET/ACCOUNT_ID`, grant `account_credentials`):
- Detalle + traza de nodos: `GET /v2/contact_center/engagements/{id}` y `/{id}/events` (da `event_name` por nodo: Start, Collect Input, Script, Condition, Route To, Send Media, Handled by Bot...). **No** trae el contenido de los Script ni los logs internos del flujo (eso pide scopes `contact_center:read:flow:admin` que el app S2S no tiene → 401).
- **Definición del flujo** (qué hace cada Script/Condition): los exports están en `~/Developer/axtel/axte-v2/sojasa-zcc/flows/voice/VOICE-AGENT-LOGIC-*-FLOW.json`. Parsear `widgetsJson.state` (lista de nodos con `properties.script`, `transitions[].event/next`, `conditionList`).

## 4) Metodología: cruzar para detectar fallas
Por cada llamada: **(dicho)** transcript del bot ↔ **(recibido)** logs de la API ↔ **(creado)** DB.
- **Cita fantasma:** el bot dice "su cita quedó agendada" pero NO hay `Successfully created cve_cita` en logs NI cita en DB. (Variante peor: el bot ni llamó a smart-booking.)
- **Sitio equivocado:** `available-slots` consultó site X pero `smart-booking site_id resolution: body=None → effective=satelite` (default) → cita en satélite, no en X. (Fix A endurece esto.)
- **Médico equivocado / pseudo-médico:** cita con `CVE_MEDICO` cuya especialidad ∉ {78,79,33,48,40} o `EMAIL_MEDICO` NULL (ej. "Terapia Física" esp7). `cve_medico` es **por-sitio** → un id resuelto en otro sitio cae en un médico distinto.
- **No-saludo / nombre vacío:** el lookup `/clients/{ANI}/status` puede traer el nombre bien, pero el FLUJO de Zoom no lo consume (Condition mal cableada, nodo `SendMedia` huérfano, o `enableBotVariablesMapping=false` en el VoiceBot).

## 5) Gotchas / patrones conocidos (de auditorías previas)
- **caller ID ≠ teléfono del paciente:** el bot identifica por ANI, que a veces pertenece a OTRA persona en la DB (o el paciente dicta otro número). No asumas identidad por caller ID.
- **`global_system.Engagement.ANI` sin resolver:** algunos nodos mandan el placeholder LITERAL al lookup → no encuentra a nadie.
- **El bot confirma sin `cve_cita` real** → fantasmas. Regla de oro de fix: confirmar solo si smart-booking devolvió `success:true` + `cve_cita`.
- **`/clients/status` shape:** `{ "data": { is_first_time, client_name, ... }, "success": true }` (data plano, success arriba). El ClientScript de Zoom lo lee estilo axios (`apiResponse.data` = body).
- Ver memorias: [[project_deployment_topology]], [[project_cross_site_cve_medico_collision]], [[feedback_db_modification_scope]] (SIHOWIN es read-only por SQL directo; corregir SOLO por la API).

## Flujo típico de una auditoría
1. `zoom-transcript-search` → audio + transcript (o los `zva_transcript`/`zva_tracing` que baje Martin de Zoom, ver `sojasa-diagnostico`) (qué dijo el bot, qué pidió el paciente, teléfono dictado).
2. `prod_db.py` por ese teléfono en el sitio (y `--all-sites` por mis-routing) → ¿existe la cita? ¿médico/sitio/estudios correctos?
3. Log Analytics en la ventana de la llamada (UTC) → ¿qué endpoints llamó, qué site_id, qué devolvió, errores?
4. Si el problema es de identificación/saludo/ruteo → traza del engagement + export del flujo.
5. Reportar: dicho vs recibido vs creado, con la causa raíz y el fix (backend vs flujo de Zoom).

## Reglas de este proyecto que mandan sobre este playbook
- Solo lectura en BD y en la API (`08-reglas.md` de `sojasa-contexto`): nada de smart-booking, cancelar o confirmar "para probar".
- Hora de México = UTC−6. Al cliente solo el folio SD.
- Los logs de Azure de la app `-production` son los que importan para voz y chat; la app eastus es legado.

## Aprendido el 08/10/2026 en la Mac de Martin
- El pyodbc de Anaconda no ve el registro ODBC de Homebrew: usar `DRIVER={/opt/homebrew/lib/libmsodbcsql.18.dylib}` o `ODBCSYSINI=/opt/homebrew/etc`.
- **Satélite no responde desde la Mac** (túnel: "Protocol error in TDS stream" con drivers 17 y 18; IP directa: timeout). Usar la API o Azure.
- `LIKE '[ENG:%'` no funciona en T-SQL (el corchete abre una clase): usar `LIKE '%[[]ENG:%'`. `TEL_PAC` trae relleno: `RTRIM` antes de comparar.
- Mismo teléfono y día con dos citas activas del bot casi siempre es una combinada legítima (Columna + Rodilla, `ID_CITA` 1 + 37/39/40).
