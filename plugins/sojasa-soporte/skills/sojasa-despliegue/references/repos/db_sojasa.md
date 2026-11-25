<!-- Copia de docs/repos/db_sojasa.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/repos/db_sojasa.md y vuelve a correr el script. -->

# db_sojasa (API de citas: "API de Reservaciones Médicas")

- **Ruta local:** `~/Developer/axtel/axte-v2/db_sojasa`
- **Remoto:** `github.com/Axtel-ISOL/db_sojasa`
- **Rama de producción:** **`produccion-verdadera`**. `master` es la rama por defecto en GitHub pero no despliega;
  `cache` y `claude` son experimentales.
- **Rama del sandbox:** **`dev`** (hasta el 23/11/2026 se llamaba `prod`). Despliega a la Container App
  `app-zva-api-sojasa` (`rg-zva-api-sojasa`, host `app-zva-api-sojasa.victoriouscoast-8d300701.eastus.azurecontainerapps.io`,
  logs en el workspace `61d5c660-5091-459d-84bc-9b6bc7bb092b`).
  - **Su propio `deploy.yml`:** `.gitattributes` lo marca `merge=ours`. Correr una vez por clon
    `git config merge.ours.driver true`.
  - **Para igualarlo a producción:** merge de `produccion-verdadera` en `dev`.
  - **Login a Azure por OIDC, sin llave** (desde el 23/11/2026; antes usaba `AZURE_CREDENTIALS`, que venció el 19/11/2026):
    - identidad administrada `env-zva-app-sojasarg-zva-api-sojasaOidc`, compartida con el agendador web;
    - credencial federada `db-sojasa-dev` para `repo:Axtel-ISOL/db_sojasa:ref:refs/heads/dev`;
    - secretos `AZURE_CLIENT_ID_DEV`, `AZURE_TENANT_ID` y `AZURE_SUBSCRIPTION_ID`.
  - **Producción** sigue con `AZURE_CREDENTIALS_PROD` (cargada el 19/05/2026). Si es de un año, vence alrededor del 19/05/2027.
  - **Variables:** las mismas banderas que producción (`REINTENTO_CORREOS=0`, `PROMO_DEFAULT_PRIMERA_VEZ=true`,
    `WHATSAPP_CONFIRMACION_DIVIDIDA=true`, `ZOOM_FROM_NUMBER_<SEDE>`). Ojo: `REINTENTO_CORREOS` que falta = encendido.
  - **Nada de producción lo llama** (revisado el 23/11/2026): ni las apps ni las herramientas de Zoom.
  - **Aislado desde el 24/11/2026** (sandbox de voz del plan 60+):
    - SIHOWIN en las bases de pruebas (`pruebas`; Guadalajara `prueba`, Puebla `PRUEBA`);
    - formularios (`<sede>-formularios-db`) en esas mismas bases de pruebas. Las 11 tablas de formularios se crearon
      ahí con `sojasa-claude-skills/scripts/copiar_formularios_a_pruebas.py`: estructura completa, catálogos copiados
      de producción y `ENCUESTA`, `VIDEO_CONSULTA` y `whatsapp_confirmation_log` vacías. Para refrescar los catálogos,
      correrlo con `--recrear` (borra también lo que el sandbox haya escrito en esas tablas);
    - **Satélite**: la base de pruebas todavía no tiene las tablas, porque su túnel da "Protocol error in TDS stream";
      sus formularios fallan en el sandbox en lugar de escribir en producción. Al arreglar el túnel, correr el script
      con `satelite --aplicar`;
    - `whatsapp-enabled=false`;
    - correo apagado: `MAIL_SMTP_SERVER=127.0.0.1`, `MAIL_PORT=9` y sin `MAIL_PASSWORD` (para volver a probar correos,
      apuntar `MAIL_SMTP_SERVER` y `MAIL_PASSWORD` a sus secretos `mail-smtp-server` y `mail-password`);
    - `ADMIN_VIDEO_APPOINTMENT_EMAILS=sandbox@example.com`. Ojo: si esa variable falta, el código avisa a los correos
      reales de la clínica, y siempre agrega `sist.mex` y `cmanager`.
    - Siguen siendo las de producción las credenciales de Zoom, que solo se usan para mandar WhatsApp (apagado).
- **Producción:** Container App **`app-zva-api-sojasa-production`**, resource group **`rg-sojasa-prod`**, entorno
  `env-sojasa-prod`. Host:
  `https://app-zva-api-sojasa-production.livelyglacier-e781e576.eastus.azurecontainerapps.io` (Swagger en `/docs`).
  - **Escalado** (`minReplicas` 0, máx. 5; reglas cron en America/Mexico_City): `horario-pico` 07:00–23:30 con 2
    réplicas, `horario-tarde-noche` 23:30–01:00 con 1, `horario-madrugada-temprana` 01:00–05:00 con 1 (agregada el
    25/11/2026, SD0005823362) y `horario-madrugada` 05:00–07:00 con 1, más `http-concurrency` (50). Antes del 25/11,
    de 01:00 a 05:00 la API se apagaba: el primer mensaje esperaba ~22 s el arranque en frío, el script del flujo de
    Zoom se vencía y el paciente se quedaba sin respuesta. **No usar `az containerapp update --scale-rule-*`** para
    agregar una regla (puede reemplazar las demás): leer la plantilla con `az rest` GET, agregar la regla y mandar la
    plantilla completa con PATCH.

## Qué es

Lee y escribe directo en la agenda SIHOWIN (`HPAGENDACITAS`) de las 6 clínicas con `OPERADOR='ALESTRA'`.
La usan:
- **las herramientas de los agentes virtuales de Zoom** (voz, chat, WhatsApp) — su consumidor principal;
- el portal de videoconsulta;
- el dashboard (modalidad, promociones, referidores, salud de sitios);
- las campañas (correo de confirmación, padrón de citas);
- el agendador web.

**Stack:** Python 3.11, FastAPI, Uvicorn (4 workers, puerto 8000), SQLAlchemy 2 + pyodbc + ODBC Driver 18
(SQL Server), Pydantic 2, cachetools, rapidfuzz, Jinja2 + SMTP, requests (Zoom OAuth y WhatsApp vía Zoom CC), pytz.
**Sin autenticación** (ingress externo).

**Contrato con Zoom (`main.py`):** si la petición trae el header `x-zm-aid`, todo error (422, 4xx, 5xx) se responde
**HTTP 200** con `{"success": false, "error": {code, field, field_label, message, http_status, retry_recommended}}`.
Por eso en los logs de acceso casi todo lo de Zoom sale 200: hay que leer el cuerpo y los logs de la app.
**Zoom manda en `null` los sí/no que el bot no llena** (desde el 13/11/2026; antes los omitía): un `bool` con default
sin `Optional` rechaza todo el agendado (`bool_type`). Ver fila 116 de `09-historial-y-pendientes.md`.

## Estructura

| Ruta | Qué es |
|---|---|
| `main.py` | App, CORS, manejadores de error para Zoom |
| `app/api/router.py` | 16 routers: system, clients, activities, appointments, doctors, video_consulta, referrers, call_classification, encuesta, precios, patients, promociones, referidores_admin, email_confirmation_admin, job_status, appointment_confirm |
| `app/api/routes/appointments.py` | smart-booking, horarios, reagendar, cancelar, confirmar, modalidad, cambio de sucursal, notificaciones, marcador `[ENG]` |
| `app/api/routes/clients.py` | `cross-site-lookup`, `pre-call-context`, `status`/`exists` |
| `app/api/routes/precios.py` · `patients.py` | precios (promos solo si se piden; 2a vez sin costo) · `pricing-eligibility` |
| `app/api/routes/video_consulta.py` | búsqueda por teléfono normalizado para el portal |
| `app/api/routes/job_status.py` · `appointment_confirm.py` · `email_confirmation_admin.py` | estado de los Jobs 4/5/6 · confirmar por `site_id+cve_cita` · correo del Job 6 |
| `app/services/alestra_service.py` (~7 mil líneas) | **toda la lógica de negocio** (agendado, médico, 1a/2a vez, promos, combinada, reagendar/cancelar/confirmar, referidor, TEL_FIJO) |
| `app/services/candado_agendado.py` | candado por teléfono (`sp_getapplock`) |
| `app/services/cambio_sucursal_service.py` · `video_consulta_service.py` · `encuesta_service.py` · `mailing_service.py` · `email_template_service.py` · `whatsapp_service.py` | cambio de sede · VIDEO_CONSULTA (sala virtual 1–4) · ENCUESTA (sin duplicar en 10 min) · SMTP y plantillas · templates de WhatsApp |
| `app/core/` | `config.py` (Settings), `db_config.py` (host/BD por sede), `multi_site_config.py` (`normalize_site_id`), `database.py` (conexiones por sede con reintento), `static_cache.py`, `utils.py` (hora CDMX, fechas habladas) |
| `app/utils/phone_utils.py` | `clean_phone_number` (10 dígitos) |
| `tests/` | pytest, ~33 archivos, ~426 casos; `tests/referrers/` |
| `scripts/validate_smart_booking.py` | ⚠️ crea citas reales de validación: **no correr** |
| `test_whatsapp.py`, `test_email_simple.py` | ⚠️ mandan mensajes reales: **no correr** |

## Rutas

⚠️ = escribe en BD o manda WhatsApp/correo · ✅ = solo lectura (útiles para diagnosticar).

| | Ruta | Para qué | Quién la usa |
|---|---|---|---|
| ✅ | `GET /system/health`, `/system/sites`, `/system/sites/{site}/health`, `/system/health/all-sites` | salud | infra, dashboard |
| ✅ | `GET /system/fecha` | hoy/mañana/7 días con frase para voz; valida fecha (domingo, pasada) | ZVA `Validar_fecha` |
| ✅ | `GET /system/sites/{site}/bot-stats?desde&hasta` | totales de citas ALESTRA por mes/día y % primera vez | reportes |
| ✅ | `GET /clients/{tel}/status`, `/exists` | nuevo/existente (criterio laxo, ~36% falsos positivos para 2a vez) | flows de voz |
| ✅ | **`GET /clients/{id}/cross-site-lookup`** | historial en las 6 sedes (por teléfono, correo o folio; `detail=minimal`) | casi todas las skills |
| ✅ | `GET /clients/{ani}/pre-call-context` | contexto antes de contestar (intents, prefill, médico anterior, resumen sin montos) | flujos `VOICE-AGENT-LOGIC-*` |
| ✅ | `GET /medical-services/`, `/doctors/…`, `/doctors/{id}/slots` | catálogo, médicos (activos con correo), horarios | ZVA, agendador web |
| ✅ | **`GET /appointments/phone/{tel}?site_id=`** | citas ALESTRA de ese teléfono en una sede | ZVA, campañas, web |
| ✅ | **`GET /appointments/?site_id=&fecha_desde=DD/MM/YYYY&fecha_hasta=`** | listado paginado de citas ALESTRA (para ubicar un `CVE_CITA`) | diagnóstico |
| ✅ | `GET /appointments/available-slots`, `/availability-cross-site` | horarios por tipo de consulta / en 6 sedes | ZVA "Available_space" |
| ✅ | **`GET|POST /precios/`** | precios; promos solo si se mencionan; con `telefono` detecta 2a vez | ZVA, web |
| ✅ | **`GET /patients/{tel}/pricing-eligibility?especialidad=&site_id=`** | regla estricta de 2a vez sin costo (`is_segunda_vez`, `pricing_rule`) | ZVA (`Validar_2da_vez_wa4`, voz), web |
| ✅ | `GET /appointments/{tel}/job-status` | qué Job 4/5/6 se envió y la cita relevante | flujo `CHAT-AGENT-WHATSAPP-*` |
| ✅ | `GET /video-consulta/phone/{tel}/exists` | videoconsulta del paciente en 6 sedes (`puede_ingresar`) | portal de video |
| ✅ | `GET /referrers/search`, `POST /call-classification/clasificar` | referidor aproximado; tipificación (no escribe) | ZVA |
| ⚠️ | **`POST /appointments/smart-booking`** | agendado inteligente (detalle abajo) | todas las skills de agendar, web, campañas |
| ⚠️ | `PUT /appointments/phone/{tel}` | reagenda la última cita activa (cualquier operador) | ZVA `Modificar_cita_v2`/`reagendar`, web |
| ⚠️ | `PUT /appointments/phone/{tel}/cambiar-sucursal` | crea en destino y cancela la original | ZVA `Cambiar_sucursal` |
| ⚠️ | `DELETE /appointments/phone/{tel}` | `STATUS='C'` (+ VIDEO_CONSULTA `C`) | ZVA `Cancelar_cita_v3`/`cancelar`, web |
| ⚠️ | `POST /appointments/phone/{tel}/confirm` | `CONFIRMA_CITA=1` (busca en otras sedes si no está) | ZVA `Confirmar_cita`, IVR `CONFIRMACION_CITA` |
| ⚠️ | `PATCH /appointments/phone/{tel}/modalidad` | Presencial↔Online (crea/cancela VIDEO_CONSULTA) | ZVA, dashboard |
| ⚠️ | `POST /appointments/` (antiguo), `/send-confirmation`, `/send-confirmation-email`, `POST /appointments/{site}/{cve}/confirm` | alta antigua, WhatsApp, correo (Job 6), confirmar por clave | web, campañas |
| ⚠️ | `POST /encuesta`, `PUT /encuesta/telefono/{tel}` | ENCUESTA | flows de voz |
| ⚠️ | `/promociones` (POST/PATCH/DELETE), `/referidores-admin` (POST/PATCH/DELETE) | admin de promos y referidores (borrado físico) | dashboard |

### smart-booking paso a paso (`create_smart_appointment_endpoint` → `alestra_service.create_smart_appointment`)

1. **`site_id` obligatorio** (body o query). Sin sede devuelve 400 `MISSING_SITE_ID`.
2. **Candado por teléfono** (`candado_agendado.tomar`).
3. **Anti doble agenda (ventana de 120 s)**, salvo que llegue `confirmar_nueva_cita=true`:
   - si cambia fecha, hora o médico → reagenda la cita reciente;
   - si pide promo → la aplica a esa cita;
   - si esperó el candado → devuelve la existente;
   - si no → `cita_ya_existente=true` y `requiere_confirmacion=true`.
4. Busca la edad si no viene (en la sede y en las otras 5). Si no la encuentra: 400 `MISSING_AGE`.
5. Rechaza menores de 13 y normaliza la consulta ("Columna" + rodilla mencionada → "Columna y Rodilla").
6. Determina 1a/2a vez y aplica los bloqueos que mandan a un humano (ver reglas).
7. Elige médico (`find_best_available_doctor`) y arma las OBSERVACIONES, la promo, el `ID_CITA` y el referidor.
8. Hace el **INSERT** o reagenda una cita futura sin atender de la misma especialidad.
9. Pone el `[ENG: id]`.
10. Si es online, crea la VIDEO_CONSULTA.
11. En segundo plano: correo al admin, ENCUESTA, correo al paciente y WhatsApp (template de primera vez, segunda vez
    u online).
12. Sin disponibilidad responde 200 con `success=false` y `alternatives` (horarios del mismo día y fechas alternativas).

**Campos que recibe:**
`telefono`, `whatsapp_telefono`, `confirmar_nueva_cita`, `nombre`, apellidos, `edad`, `localidad`, `email`, `fecha`,
`consulta_nombre`, `tiene_estudios`, `tipo_estudio`, `hora_preferida`, `observaciones`, **`es_segunda_vez`**,
`ingreso_a_tratamiento`, `modalidad`, `referidor`, `referidor_hubspot` (acepta `HEREDAR`), **`engagement_id`**,
`medico_preferido_id`, **`codigo_promocion`**, `mensaje_cliente`, `aplicar_promo_default`, `site_id`.

**Respuesta:**
`success`, `cita_ya_existente`, `requiere_confirmacion`, `cve_cita`, fecha y hora reales, `medico_*`, `tipo_consulta`,
`duracion_minutos`, `costo_base`, `is_segunda_vez`, `promocion_aplicada`, `cita_combinada`, `used_preferred_doctor`,
`fallback_reason`, `alternatives`, `video_consulta`, `email_confirmation`, `whatsapp_confirmation`.

## Sucursales y bases de datos

| `site_id` | Clínica | `CLINICA` (VIDEO_CONSULTA/ENCUESTA) | Abrev. en flujos |
|---|---|---|---|
| `mixcoac` | Mixcoac | 2 | MIX |
| `satelite` | Satélite | 6 | SAT |
| `guadalajara` | Guadalajara | 1 | GDL |
| `monterrey` | Monterrey | 3 | MTY |
| `puebla` | Puebla | 4 | PUE |
| `queretaro` | Querétaro | 5 | QRO |

- **Normalización:** `normalize_site_id` quita acentos, espacios y mayúsculas.
- **Sede por defecto:** casi todas las rutas usan `satelite` si no reciben sede. **smart-booking no tiene sede por
  defecto.**
- **Dos bases por sede** (mismo SQL Server):
  - **SIHOWIN** (`<SITE>_SIHOWIN_DB`, por defecto llamada `pruebas`… **pero es la agenda real**);
  - **formularios** (`<SITE>_FORMULARIOS_DB`).
- **Tablas SIHOWIN:**
  - **`HPAGENDACITAS`:**
    - claves y referencias: `CVE_CITA` (epoch en segundos), `CVE_MEDICO`, `FEC_INI`/`FEC_FIN`;
    - paciente: `TEL_PAC` (= WhatsApp), `MAIL_PAC`, `EDAD`;
    - tipo y estado: `ID_CITA` (tipo; **2 = CONSULTA 2DA VEZ**), `ESTUDIO_PAC`, `CVE_MKT` (referidor),
      `CONFIRMA_CITA`, `ACUDIO_PAC`, `STATUS` (A/C/P), `FEC_REG`, `FOLIO_PAC`;
    - `OBSERVACIONES` (NVARCHAR 250 con marcadores);
    - `OPERADOR` (`ALESTRA` = el bot).
  - **`HPMEDICO`:** `status=0` es activo; `cve_espec` 78 Columna, 79 Rodilla, 40 Ortopedia, 33 Nutrición, 48 Psicología;
    `email_medico`.
  - **Otras:** `HPHORMEDICOS` (horarios), `HPBLOQUEO_CITAS`, `HPCATMARKETING` (referidores SIHOWIN), `HPREG05` (padrón),
    `HPTIPO_CITA`, `HPMOTIVOS_NOTRATAMIENTO`.
- **Tablas formularios:**
  - **`CATALOGO_CITA`:** `Tipo_consulta_sihowin` = `ID_CITA`, `Modalidad`, `Estudios`, `Duracion`, `Costo_base`,
    `Consulta_nombre`, `Especialidad_sihowin`.
  - **`PROMOCIONES`:** `codigo_promocion`, `aliases`, `precio_promocional`, `consulta_gratis`, `activa`, vigencia,
    `descripcion_bot`; incluye el interruptor `COMBINADA_DINAMICA`.
  - **`PROMOCION_CONSULTAS`:** `tipo_consulta_sihowin_promo` = `ID_CITA` con promo.
  - **Otras:** `VIDEO_CONSULTA` (`CVE_CITA`, `TEL_PAC`, `STATUS`, `CLINICA_VIRTUAL` 1–4), `REFERIDORES`, `ENCUESTA`,
    `CATEGORIAS_LLAMADAS`, `CLINICAS`, `whatsapp_confirmation_log` (la escriben las campañas).

## Reglas de negocio (dónde viven)

### Primera vs segunda vez (`check_patient_specialty_history`)

**Es segunda vez si** existe una cita del mismo teléfono que cumple las tres:
- con **`acudio_pac=1`** (asistió; agendar no basta);
- de la **misma especialidad**;
- dentro de **`SEGUIMIENTO_VIGENCIA_DIAS` = 90 días**.

Matices:
- **Combinada:** exige historial en 78 y 79. Ortopedia cuenta como 79.
- **Por sede:** el historial se revisa solo en la sede de la cita, salvo en el cambio de sucursal, que revisa todas.
- **`es_segunda_vez` del agente manda.** Si difiere del expediente, se loguea
  `Discrepancia 1ra/2da vez para <tel> en <site>: …`.
  - Historial ilegible: se usa la del agente.
  - Ilegible y sin determinación del agente: no se aplican promos.
- **Efecto de la 2a vez:**
  - `ID_CITA=2`, costo 0, **sin promos**;
  - se fuerza `tiene_estudios=False` (**40 min**), `ESTUDIO_PAC=0`;
  - hereda el referidor;
  - WhatsApp `confirmacion_segunda_vez`.
- `cross-site-lookup.typification_context` **no** aplica la ventana de 90 días. Puede decir "existente" cuando
  smart-booking registrará primera vez. Para decidir costo usar `pricing-eligibility`.
- **Pasa a humano** (`ConflictError` "Transferir con un humano"):
  - si ya tiene 2+ citas atendidas en la ventana (sería la 3a visita);
  - si pide **ingreso a tratamiento** (terapias, infiltraciones, "tratamiento") y ya tiene historial.

### Médico

- **Continuidad:** se prefiere el médico de la última cita atendida, mientras esté activo, tenga correo y sea de la
  especialidad. Sin hueco, se devuelven alternativas de ese mismo médico.
- **Cuándo se cambia:** solo si es inactivo, no elegible o sin hueco en 30 días.
- **Hora preferida:** se acepta el horario exacto o ±20 min.
- **Médicos sin correo no son elegibles** (`medico_tiene_email`; SIHOWIN guarda `''` o espacios) en smart-booking,
  `available-slots` (incluido Rodilla, que suma médicos de Columna, y la combinada), `/medical-services` y el médico
  preferido.

### Promociones (solo primera vez)

1. **Orden de búsqueda:**
   1. `codigo_promocion`;
   2. alias en `mensaje_cliente`;
   3. monto igual al `precio_promocional`;
   4. palabra genérica ("promo", "gratis", "sin costo"), que aplica la promo default de la fila;
   5. `aplicar_promo_default`.
2. **Respaldo:** promo mencionada en `observaciones` (ignorando negaciones como "sin promoción").
3. La promo pone el `ID_CITA` de `PROMOCION_CONSULTAS`.
4. **Promo pedida después de agendar** (≤ 120 s): se aplica a la misma cita en lugar de descartarla.
5. Al reagendar se corrige el `ID_CITA` para que coincida con el precio confirmado.
6. `/precios/` solo expone promos si el paciente las mencionó (o `incluir_promociones=true`).

### Duplicados y reintentos

1. **Candado** `sp_getapplock` por recurso `smart-booking:<últimos 10 dígitos>`, Exclusive, 25 s, en una conexión
   propia de la sede.
   - Si esperó: devuelve la cita creada por la otra petición.
   - Si no lo obtiene: agenda sin candado y lo loguea.
2. **Ventana de 120 s** (`RECENT_BOOKING_GUARD_SECONDS`) por `TEL_PAC` o `[TEL_FIJO]`.
3. **Mismo nombre en menos de 90 s:** hereda los datos faltantes y **borra físicamente** la anterior tras crear la nueva.
4. Si hay una cita futura sin atender de la misma especialidad, se reagenda esa.
5. Si `CVE_CITA` choca, se reintenta con +1 (hasta 5 veces).

### OBSERVACIONES

- **Orden de marcadores:** `[ENG: <id>]` · `[TEL_FIJO: x]` · `[ESTUDIO: …]` · `[ORTOPEDIA]` · `[COMBINADA]…` ·
  `[PRIMERA|SEGUNDA VEZ]` · texto del agente. Al reagendar se agrega `| [REAGENDA dd/mm/yyyy HH:MM] motivo`.
  - **El `[ENG:]` lo manda la skill** en `engagement_id` (regex `^[A-Za-z0-9_-]{16,40}$`). Si llega vacío o inválido,
    se ignora sin dejar registro. Al guardarlo se loguea `CVE_CITA=<cve>: engagement <id> guardado en observaciones`.
- **Teléfonos:** `TEL_PAC` = WhatsApp y el fijo va en `[TEL_FIJO: x]`; `phone_match_filter` encuentra por cualquiera.

### Otras reglas

- **Cambio de sucursal** (`cambio_sucursal_service`):
  1. localiza la cita activa;
  2. es 2a vez si la original era `ID_CITA=2` o hay seguimiento en **cualquier** sede;
  3. conserva promo, referidor, estudio y modalidad;
  4. agrega a observaciones `[CAMBIO DE SUCURSAL desde <Sede>, cita <cve>]`;
  5. crea la cita en el destino;
  6. **solo si quedó creada**, cancela la original ("Cambio de sucursal a <Destino>").
- **Videoconsulta:**
  - compara los **últimos 10 dígitos** del teléfono quitando espacio, `-`, `(`, `)`, `.`, `+`, tab y espacio duro;
  - respaldo: busca por la cita de SIHOWIN (de hoy en adelante), por si recepción corrigió el teléfono solo ahí;
  - `puede_ingresar` = mismo día CDMX y VIDEO_CONSULTA y cita con `STATUS='A'`;
  - ignora registros cancelados;
  - las nuevas guardan `TEL_PAC` limpio.
- **Citas para hoy o mañana** nacen confirmadas. No se agenda en domingo. Edad mínima 13.
- **Cita combinada:** en primera vez son dos registros seguidos con el mismo médico (Columna 40 min + Rodilla 20 min).
  Se cancelan, confirman y reagendan juntos.
- **Referidor (`CVE_MKT`), en orden:**
  1. herencia (2a vez);
  2. `HEREDAR`;
  3. `referidor_hubspot` (exacto, alias o fuzzy ≥ 85);
  4. numérico;
  5. de un duplicado;
  6. 'OTRO BOT ALESTRA';
  7. 'Agenda Online'.
- **Notas de los Jobs 4/5/6:** `append_observacion` **no está aquí**, vive en el repo de campañas. Este repo solo lee
  el formato `- <mensaje> dd/mm/yyyy h:mm(am|pm) (Job N)`.

## Variables de entorno (solo nombres)

| Grupo | Variables |
|---|---|
| Base de datos | `DB_USER`, `DB_PASSWORD`, `<SITE>_DB_HOST/_DB_PORT/_SIHOWIN_DB/_FORMULARIOS_DB`, `DEFAULT_SITE_ID` (satelite), `DATABASE_URL` (legado, no conecta en prod) |
| Logs | `DB_ECHO` (True por defecto: loguea SQL con parámetros) |
| Negocio | `SEGUIMIENTO_VIGENCIA_DIAS` |
| Correo | `MAIL_SMTP_SERVER`, `MAIL_PORT`, `MAIL_SENDER`, `MAIL_PASSWORD`, `ADMIN_VIDEO_APPOINTMENT_EMAILS` |
| WhatsApp | `WHATSAPP_ENABLED`, `ZOOM_CLIENT_ID/SECRET/ACCOUNT_ID`, `ZOOM_FROM_NUMBER[_<SITE>]` |
| Otras | `CORS_*` |

En producción viven en el Container App; el workflow no las toca.

## Despliegue

1. **Push a `produccion-verdadera`** dispara `.github/workflows/deploy.yml`:
   1. buildx → `ghcr.io/axtel-isol/db_sojasa:<sha>`;
   2. `az containerapp update` en `app-zva-api-sojasa-production` (`rg-sojasa-prod`).
2. **No corre tests.** Hay que correrlos antes, en local.
3. `.gitattributes` define `deploy.yml merge=ours` (cada rama conserva su workflow). Requiere una vez:
   ```bash
   git config merge.ours.driver true
   ```
4. **Monitorear:**
   ```bash
   gh run list --repo Axtel-ISOL/db_sojasa --limit 5
   gh run watch <id> --repo Axtel-ISOL/db_sojasa --exit-status
   ```
   Sin `--repo`, `gh` puede mostrar runs viejos de otro remoto.
5. **Verificar la revisión:**
   ```bash
   az containerapp revision list -n app-zva-api-sojasa-production -g rg-sojasa-prod -o table
   ```
   El 06/10/2026 quedó la `--0000088` con el commit `b60c9f0`.

## Tests y local

```bash
cd ~/Developer/axtel/axte-v2/db_sojasa
python3.11 -m venv venv && source venv/bin/activate
pip install -r requirements.txt pytest
python -m pytest                      # ~400 pasan
```

- **Python:** usar 3.11 (como el Dockerfile).
  - Con el Python global (Anaconda 3.13) fallan 5 tests de
    `tests/referrers/test_medio_fallback_ranking.py` por `No module named 'rapidfuzz'`: es falla conocida, no
    regresión.
  - Con el venv pasan.
- **Para importar la app** basta `DB_PASSWORD` con cualquier valor y `pyodbc` importable.
- **Marcadores:**
  - `live`: pega a la API real; **no correr**;
  - `real_db`: se salta salvo `REAL_DB_TESTS=1`.
- **Convención de tests:**
  - un archivo `tests/test_<regla_o_bug>.py` con docstring del caso real (sede, fecha, engagement/ticket);
  - nombres en español;
  - BD simulada con MagicMock/monkeypatch.
- ⚠️ **Con un `.env` real, la API local escribe en las agendas SIHOWIN reales.**

## Logs para rastrear un agendado (Azure Log Analytics)

- **Workspace:** `78593cd4-83d9-4872-afc9-7490b844b6df`, tabla `ContainerAppConsoleLogs_CL`, campo `Log_s`.
- **Retención:** unos 30 días.
- **Horas:** el prefijo es UTC, pero los `datetime(...)` dentro del SQL están en hora CDMX.

```kql
ContainerAppConsoleLogs_CL
| where ContainerAppName_s == 'app-zva-api-sojasa-production'
| where Log_s has "<tel10>" or Log_s has "<CVE_CITA>" or Log_s has "<engagementId>"
| project TimeGenerated, Log_s | order by TimeGenerated asc
```

Textos clave, en el orden en que aparecen:

| Fase | Texto |
|---|---|
| Entrada | `smart-booking site_id resolution: body=…, query=…, effective=…` |
| Candado | `Candado smart-booking:<tel10>: otra solicitud del mismo teléfono estaba agendando; se esperó…` · `No se pudo tomar el candado…; se agenda sin candado` |
| Doble agenda | `Guard anti doble-agenda [<site>]: tel=[…] ya tiene CVE_CITA=<cve> (FEC_REG=…, < 120s)…` · `Promo '<cod>' aplicada a la cita reciente CVE_CITA=<cve>…` |
| 1a/2a vez | `Patient <tel> has ATTENDED appointments with especialidad_id=<e> → 2da vez` / `… NO attended … → 1ra vez` · `Discrepancia 1ra/2da vez para <tel> en <site>: …` · `Historial ilegible para <tel>…` |
| A humano | `Paciente <tel> ya tiene <n> citas atendidas… requiere agente humano` · `Paciente <tel> solicita INGRESO A TRATAMIENTO…` |
| Médico | `Auto-detected preferred doctor for patient <tel>: cve_medico=<m>…` · `2da vez detectada para <tel>: se ignora tiene_estudios=True…` |
| Promos | `Promo '<c>' detectada por keyword en mensaje_cliente` · `… por monto mencionado…` · `… aplicada por señal genérica…` · `Promoción '<c>' aplicada: sihowin override <a> → <b>` · `Promoción '<c>' no aplica a CATALOGO_CITA.ID=<id>, se agenda normal` · `Sin codigo_promocion ni mensaje_cliente; se evalúa la promo mencionada en observaciones…` |
| ID_CITA | `Returning patient with same specialty history… Using ID_CITA=2 (CONSULTA 2DA VEZ)` · `Using promo sihowin override: ID_CITA=<n>…` · `New patient or first time in specialty <e>. Using ID_CITA=<n> from CATALOGO_CITA` |
| Alta | `INSERT INTO [HPAGENDACITAS] …` (con DB_ECHO: trae los datos originales con los que el bot creó la cita) · **`Successfully created ALESTRA appointment with cve_cita: <cve>`** · `Cita combinada creada: Columna CVE=<a>, Rodilla CVE=<b>` |
| Reagenda | `Cita futura sin atender encontrada… se reagendará` · `UPDATE [HPAGENDACITAS] SET …` · **`Successfully updated ALESTRA appointment <cve>`** · `Reagenda CVE_CITA=<cve>: ID_CITA <a> → <b>…` |
| Engagement | **`CVE_CITA=<cve>: engagement <id> guardado en observaciones`** |
| Video | `Created VIDEO_CONSULTA record with ID: <id> for appointment: <cve>` |
| Notificaciones | `WhatsApp block: override=…` · `Zoom WhatsApp API response status: <code>` · `Appointment confirmation email sent successfully…` |
| Fin | `No availability in smart booking: <msg>` · `Error creating smart appointment: …` |
| Rechazo de validación | `Validación rechazada POST /appointments/smart-booking (zva=True): <campo>=<tipo>` (desde 14/11/2026, `53af12f`; sin el valor recibido). Antes no quedaba nada: un `POST /appointments/smart-booking … 200 OK` **sin** `site_id resolution` antes era un rechazo de validación |
| Otras | `[CAMBIO SUCURSAL] tel=<t> <origen>→<destino> cita=<cve>…` · `confirm_appointment: cita NO estaba en '<a>' sino en '<b>'…` · `VIDEO_CONSULTA en <site> localizada por el teléfono de la cita en SIHOWIN…` |

## Commits

- Formato: `<tipo>: <efecto en español> (<referencia>)`, una línea; `tipo` ∈ fix, feat, diag, chore.
- La referencia es el engagement (22 caracteres), el SD o el caso.
- Ejemplo:
  `fix: el portal de videoconsulta encuentra al paciente aunque el teléfono tenga espacios, guiones o lada, y también por el teléfono corregido en SIHOWIN (jwRqkjR8SBetzxAircRbVw)`

## Hallazgos abiertos (06/10/2026, no corregidos)

1. **Credenciales en logs:** `app/core/database.py` imprime el inicio de la URL de formularios, que incluye usuario y
   contraseña.
2. **Grabaciones en el repo y en la imagen:** `grabaciones/` (~81 MB, con datos personales) está versionada. Como no
   hay `.dockerignore`, entra a la imagen de producción (y en builds locales también el `.env`).
3. **`DB_ECHO=True`** loguea SQL con datos de pacientes.
4. **API sin autenticación**, con ingress externo.
5. **`POST /appointments/` (antiguo):** con `site_id` solo en el body responde 500 aunque la cita sí se guardó.
6. **Precio del correo:** se toma de la BD formularios de `DEFAULT_SITE_ID`, no de la sede de la cita, cuando no llega
   `costo_base`.
7. **Borrados físicos:** el duplicado por nombre, promociones y referidores se borran físicamente.
8. **Datos sensibles en código:** datos bancarios por sede (`whatsapp_service.PAYMENT_DATA_BY_SITE`) y correos fijos.
