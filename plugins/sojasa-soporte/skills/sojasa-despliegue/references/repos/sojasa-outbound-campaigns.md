<!-- Copia de docs/repos/sojasa-outbound-campaigns.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/repos/sojasa-outbound-campaigns.md y vuelve a correr el script. -->

# sojasa-outbound-campaigns (servicio de campañas)

- **Ruta local:** `~/Developer/axtel/axte-v2/sojasa-outbound-campaigns-nuevo` (¡con `-nuevo`!)
- **Remoto:** `github.com/Axtel-ISOL/sojasa-outbound-campaigns`
- **Rama de producción:** `prod`. `main` está muy atrás (último commit 23/07/2026).
- **Producción:** Container App `sojasa-outbound-campaigns`, resource group `rg-zva-api-sojasa`,
  `https://sojasa-outbound-campaigns.victoriouscoast-8d300701.eastus.azurecontainerapps.io`

> ⚠️ **Clon viejo:** `~/Developer/axtel/axte-v2/sojasa-outbound-campaigns` (sin `-nuevo`) apunta al mismo remoto,
> rama `prod`, último commit `92e64a3` (25/08/2026). **No usarlo** ni hacer commit desde ahí.

> ⛔ **Nunca ejecutar jobs ni endpoints que disparen campañas** (ver `08-reglas.md`). Llaman o escriben a pacientes reales.

## Qué es

Backend de las campañas salientes. Lo usan:
- el dashboard (`sojasa-omnichannel-platform`, sección Campañas 1–7);
- algunas skills del ZVA (`skills-zoom/*.json`: estado del contacto, colgar la llamada, etc.).

**Stack:** Python 3.11, FastAPI + Uvicorn (puerto 8000), APScheduler, SQLAlchemy + pyodbc (ODBC Driver 18) contra el
SQL Server de las 6 sedes, `requests`.

⚠️ **Sin autenticación:** ningún endpoint pide credenciales y CORS acepta cualquier origen. El dashboard manda un
Bearer `OUTBOUND_CAMPAIGNS_API_KEY`, pero el backend no lo valida.

## Estructura

| Ruta | Contenido |
|---|---|
| `main.py` (~4,700 líneas) | Endpoints, scheduler, Campaña 2 (`ejecutar_job_monterrey`), Campaña 7 (`ejecutar_job_reconciliacion`), webhooks, reproductor de grabaciones |
| `jobs/` | `job_1_reminder_calls.py`, `job_2_hubspot_outbound.py` (legacy), `job_3_whatsapp_outbound.py` (CLI), `job_4_whatsapp_confirmation.py`, `job_5_whatsapp_reminder.py`, `job_6_email_confirmation.py`, `diag_db_check.py` (solo lectura); `config.py` y `README.md` desactualizados |
| `shared/` | `zoom_api/contact_center_client.py`, `hubspot_api/hubspot_client.py`, `database/` (`db_config`, `connection_manager`, `hpagendacitas.append_observacion`, `whatsapp_log`), `whatsapp_client.py`, `whatsapp_bulk_send.py`, `db_sojasa_client.py`, `citas_api_client.py`, `clinic_data.py`, `clinic_lists.py`, `lead_stage_map.py`, `parallel_sites.py`, `job_history.py` |
| Scripts manuales (**no correr**) | `generate_zoom_token.py`, `manage_contact_list.py` ⚠️ (borra/agrega contactos en Zoom), `setup_address_book.py`, `scripts/update_status_*.py` (HubSpot); `scripts/consultar_*.py` son de lectura |
| Otros | `docs/*.md` (viejos), `tests/test_whatsapp_log_upsert.py`, `skills-zoom/` |

## Campañas

| # | Dashboard | Backend | Código | Canal |
|---|---|---|---|---|
| 1 | `campanas/confirmacion` | `POST /run-job?job=confirmacion` | `ReminderCallsJob` (`jobs/job_1_reminder_calls.py`) | Llamada Zoom agentless |
| 2 | `campanas/hubspot` | `POST /run-job?job=hubspot` (con filtros) | `main.ejecutar_job_monterrey` | Llamada Zoom (listas por clínica) |
| 3 | `campanas/whatsapp-bulk` (CSV) | `POST /whatsapp-outbound/send` | `shared/whatsapp_bulk_send.py` | WhatsApp |
| 4 | `campanas/whatsapp-confirmation` | `job=job4` | `job_4_whatsapp_confirmation.py` | WhatsApp |
| 5 | `campanas/whatsapp-reminder` | `job=job5` | `job_5_whatsapp_reminder.py` | WhatsApp |
| 6 | `campanas/confirmacion-correo` | `job=job6` | `job_6_email_confirmation.py` | Correo (lo manda db_sojasa) |
| 7 | `campanas/reconciliacion` | `POST /hubspot/reconciliacion-run` | `main.ejecutar_job_reconciliacion` | Solo HubSpot |

### Campaña 1: llamadas de confirmación

1. Toma un candado para que no corran dos a la vez.
2. `purge_old_campaigns()` borra las campañas `CONF_I1_VOZ_<SITIO>_CAM_<YYYYMMDD>` de más de 14 días, porque la
   cuenta tiene un tope de unas 57 campañas.
3. Se salta las sedes cuya base no responde (`get_healthy_sites("sihowin")`).
4. Consulta `HPAGENDACITAS` en cada sede con estos filtros: `STATUS='A'`, `FEC_INI` = mañana, `CONFIRMA_CITA=0`,
   `RECORDATORIO=0`, teléfono de al menos 10 dígitos y `DESC_PAC` distinto de `'BLOQUEO'`. Deja un contacto por teléfono.
   Si existe `CAMPAIGN_TEST_PHONE`, **todos** los contactos usan ese número.
5. Crea la contact list `CONF_I1_VOZ_<SITIO>_CL_<YYYYMMDD>` (`contact_account_number` = `CVE_CITA`).
6. Crea la campaña `CONF_I1_VOZ_<SITIO>_CAM_<YYYYMMDD>`:
   - agentless, con `ZOOM_PHONE_ID_<SITIO>` y `ZOOM_FLOW_ID_CONFIRMACION`;
   - 5 llamadas simultáneas y 3 intentos;
   - ventana de 09:00 a 17:00.
   
   **Nace activa y marca sola.** Solo se pausa desde la consola de Zoom.
7. No marca `CONFIRMA_CITA`/`RECORDATORIO`. El resultado queda en `/status?job=confirmacion`.
   - Si se corre dos veces el mismo día, crea otra campaña: riesgo de llamar dos veces.
   - `CUSTOM_CALLER_ID` y `CALLER_ID_NAME` se leen pero no se mandan a Zoom.

**Hoy no es automática:** se ejecuta a mano cada día desde el dashboard: Campañas → Campaña 1 → Ejecutar Campaña
(roles `operacion` y `ti`). La programación automática depende de `AUTO_JOB1_ENABLED`, que quedó como pendiente.

### Campaña 2 (HubSpot → llamadas)

1. Exige `ZOOM_CONTACT_LIST_MTY`.
2. Busca leads en HubSpot:
   - **con filtros del dashboard:** etapa, estado, `clinicas`, propietario, fecha, veces contactado y un máximo de contactos;
   - **sin filtros (legacy):** los estados "… - voice bot" de los últimos 30 días.
3. Agrupa por `clinicas` y busca **por nombre** las listas `SOJASA_OUTBOUND_HUBSPOT_{SAT|GDL|MTY|PUE|MIXC|QRO}`.
4. Vacía esas listas.
5. Registra el intento en HubSpot.
6. Sube los contactos: las campañas de Zoom que ya existen sobre esas listas empiezan a marcar.

⚠️ **Corre una vez en cada arranque o redeploy** si `AUTO_HUBSPOT_ENABLED=true`.

### Campañas 3 a 7

- **3:** manda una plantilla por fila del CSV vía Zoom CC (`/v2/contact_center/messages`). `dry_run=true` solo valida.
- **4 (WhatsApp de confirmación, 9–21 h):**
  - Filtro: citas de las 6 sedes creadas en las últimas 24 h, con fecha futura, `OPERADOR<>'ALESTRA'`,
    `CONFIRMA_CITA=0`, `ENVIADA=0` y médico activo con correo.
  - Solo consultas (catálogo `CATALOGO_CITA` + `PROMOCION_CONSULTAS` de `formularios`).
  - Plantillas `confirmacion_primera_vez` / `confirmacion_segunda_vez` / `confirmacion_cita_virtual`, enviadas
    desde `ZOOM_FROM_NUMBER_<SEDE>`.
  - Al enviar: registra en `formularios.dbo.whatsapp_confirmation_log`, agrega una nota en `OBSERVACIONES` y marca `ENVIADA=1`.
- **5 (WhatsApp de recordatorio):** citas de las próximas 24 h, plantilla `recordatorio` con fecha y hora; una por teléfono.
- **6 (correo de confirmación):** mismo filtro que la 4 pero con `MAIL_PAC` real. Llama a
  `POST {DB_SOJASA_API_URL}/appointments/send-confirmation-email`.
- **7 (reconciliación HubSpot):**
  1. Cruza por teléfono los leads con el padrón de citas de db_sojasa (`GET /appointments/`).
  2. A los que ya tienen cita les pone `hs_lead_status=Agendo` y `lifecyclestage=customer`, con nota de auditoría.

### Programación automática (APScheduler, zona `America/Mexico_City`)

| Job | Horario | Flag |
|---|---|---|
| 1 | diario 8:00 | `AUTO_JOB1_ENABLED` |
| 4 | cada hora, 9–20 h | `AUTO_JOB4_ENABLED` |
| 5 | diario 9:00 | `AUTO_JOB5_ENABLED` |
| 6 | cada hora, 9–20 h | `AUTO_JOB6_ENABLED` |
| 2 | al arrancar (¡cada redeploy!) | `AUTO_HUBSPOT_ENABLED` |

Si un flag no existe, hereda `AUTO_CAMPAIGNS_ENABLED`, que por defecto es `false`. Los valores reales están en el
Container App, no en el repo.

## Endpoints

Leyenda: ⚠️ contacta pacientes / sube a Zoom / borra · ✏️ escribe en HubSpot, Zoom o BD sin contactar · ✅ lectura.

| Endpoint | Nota |
|---|---|
| ⚠️ `POST /run-job?job=confirmacion\|hubspot\|job4\|job5\|job6` | **Sin `?job` corre `hubspot` (Campaña 2)** |
| ⚠️ `POST /whatsapp-outbound/send` | Con `dry_run:true` solo valida |
| ⚠️ `POST /contact-list/clear?confirm=true` | Sin `confirm` es dry-run, pero igual **no usar** |
| ⚠️ `POST /call/hangup` | Cuelga la llamada (skill "Finalizar llamada") |
| ✏️ `POST /hubspot/reconciliacion-run` | Cambia leads en masa |
| ✏️ `POST /contact/{phone}/status`, `/call`, `/info`, `/merge-with-new` | Los usan las skills del ZVA; `merge-with-new` fusiona contactos sin vuelta atrás |
| ✏️ `POST /zoom/webhook/dialer-status` | Webhook de Zoom |
| ✏️ `GET /grabacion/{engagement_id}` | Puede **crear** una actividad en HubSpot |
| ✅ `GET /health`, `/`, `/status?job=…`, `/reintentos/status` | Estado |
| ✅ `GET /token/status` | Devuelve el inicio del token de Zoom: **no compartir la salida** |
| ✅ `GET /appointments/pending-whatsapp-confirmation`, `/pending-whatsapp-reminder`, `/pending-email-confirmation` | Vistas previas de los jobs 4, 5 y 6 |
| ✅ `POST /hubspot/campaign-preview`, `/hubspot/reconciliacion-preview`, `GET /hubspot/campaign-filters`, `/hubspot/lead-statuses`, `/contact/{phone}` | Consultas a HubSpot (confirmar antes de usar) |
| ✅ `/recording/play/{id}`, `/recording/stream/{id}`, `/auth/authentik/callback` | Reproductor de grabaciones (link firmado o SSO Authentik) |

## Integraciones

- **Zoom Contact Center** (OAuth S2S; token renovado cada 50 min):
  - campañas, contact lists, address book, grabaciones y WhatsApp (`/contact_center/messages`);
  - webhooks `outbound_campaign_dialer_status` y `recording_completed`.
- **HubSpot** (`HUBSPOT_API_TOKEN`).
- **SIHOWIN directo por sede:**
  - `<SEDE>_SIHOWIN_DB`: lee `HPAGENDACITAS`, `HPMEDICO`, `HPTIPO_CITA`; escribe `OBSERVACIONES` (`append_observacion`
    hace RTRIM antes de concatenar, por el `CHAR(250)`) y `ENVIADA`.
  - `<SEDE>_FORMULARIOS_DB`: catálogo y log de envíos.
  - ⚠️ Si no se define `*_SIHOWIN_DB`, el valor por defecto es la base `pruebas`.
- **db_sojasa:** correo de la Campaña 6 (`DB_SOJASA_API_URL`) y padrón de citas de la 7 (`CITAS_API_BASE_URL`).

## Variables de entorno (solo nombres)

- **Base de datos:** `DB_USER`, `DB_PASSWORD`; por sede `{SATELITE|MIXCOAC|GUADALAJARA|MONTERREY|PUEBLA|QUERETARO}_DB_HOST`,
  `_DB_PORT`, `_SIHOWIN_DB`, `_FORMULARIOS_DB`.
- **Zoom:** `ZOOM_ACCOUNT_ID`, `ZOOM_CLIENT_ID`, `ZOOM_CLIENT_SECRET`, `ZOOM_PHONE_ID_<SEDE>`, `ZOOM_FROM_NUMBER[_<SEDE>]`,
  `ZOOM_FLOW_ID_CONFIRMACION`, `ZOOM_CONTACT_LIST_MTY`, `ZOOM_ADDRESS_BOOK_ID`, `ZOOM_WEBHOOK_SECRET_TOKEN`,
  `ZOOM_SUBACCOUNT_ID`, `ZOOM_CC_BASE_URL`.
- **Flags `AUTO_*`:** ver la tabla de programación.
- **Otras:** `CAMPAIGN_TEST_PHONE`, `CITAS_API_BASE_URL`, `DB_SOJASA_API_URL`, `HUBSPOT_API_TOKEN`; grabaciones y SSO:
  `RECORDING_*`, `AUTHENTIK_*`.

## Despliegue

- Push a `prod` → workflow `.github/workflows/sojasa-outbound-campaigns-AutoDeployTrigger-*.yml`
  (`azure/container-apps-deploy-action@v2`, Dockerfile del repo).
- Imagen `caab2450bac5acr.azurecr.io/sojasa-outbound-campaigns:<sha>`.
- Dockerfile: `python:3.11-slim-bookworm` con `msodbcsql18`; arranca `uvicorn main:app --port 8000`.
- Recordar que un redeploy puede disparar la Campaña 2 si `AUTO_HUBSPOT_ENABLED=true`.

## Commits

Sin convención única. Martin usa `fix:`/`feat:` en español; otro colaborador usa prefijo `Campaña 1: …`.
No hay README ni CLAUDE.md en la raíz; `jobs/README.md` y `docs/architecture.md` describen un esquema viejo.
