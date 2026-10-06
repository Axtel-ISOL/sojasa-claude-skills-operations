<!-- Copia de docs/repos/sojasa-omnichannel-platform.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/repos/sojasa-omnichannel-platform.md y vuelve a correr el script. -->

# sojasa-omnichannel-platform (dashboard "SOJASA ADMIN")

- **Ruta local:** `~/Developer/axtel/axte-v2/sojasa-omnichannel-platform`
- **Remoto:** `github.com/Axtel-ISOL/sojasa-omnichannel-platform`
- **Rama de producción:** `prod`. Se hace commit directo a `prod`; `main` está atrasada y `staging` no existe.
- **Producción:** Container App `app-omnichannel-sojasa`, resource group **`rg-sojasa-prod`** (el mismo entorno con VNet
  que db_sojasa, con IP NAT autorizada en los firewalls SQL), ACR `sojasaregistry`.
  - ⚠️ Existe otra `app-omnichannel-sojasa` vieja en `rg-zva-api-sojasa` (imagen del 24/07): no es la de producción.
- **Credenciales de Zoom de la app S2S:** viven en este Container App y se usan también para diagnosticar (ver
  `05-diagnostico.md`). El `.env` local tiene credenciales vencidas (`invalid_client`).

## Qué es

Panel interno de Sojasa para las 6 sucursales:
- citas de SIHOWIN;
- conversaciones del bot (ZVA);
- campañas (voz, WhatsApp, correo, HubSpot);
- grabaciones, videoconsultas y consumos.

**Principio: es una interfaz, no un almacén.** Lee SQL Server solo con SELECT y escribe únicamente a través de las APIs
(db_sojasa, outbound-campaigns). No guarda datos de negocio. Solo persiste dos JSON en `/app/.data` (volumen Azure
Files): roles de usuario y matriz de permisos.

**Stack:** Nuxt 4 (SSR) + Nitro (BFF en `server/`), Vue 3.5, TypeScript strict, Nuxt UI 4 + Tailwind 4, zod, jose (JWT),
mssql, nunjucks, xlsx, pnpm 10.29.3, Node ≥ 22, Vitest 2.

## Estructura (lo importante)

| Ruta | Contenido |
|---|---|
| `app/pages/` | rutas (tabla abajo) |
| `app/components/` (sin prefijo de ruta) | `admin/`, `campanas/` (`CampanaPageLayout`, pestañas Ejecutar/Status/Registro), `common/` (`ClientProfileDrawer`, `ErrorMessage`…), `dashboard/` (`AppointmentDetailDrawer` con Datos/Timeline, `ZvaEngagementModal`), `grabaciones/RecordingModal`, `layout/AppHeader` (menú) y `SiteStatusBar` |
| `app/composables/` | un `use<Recurso>` por endpoint: `useApiClient`, `useAuth`, `usePermissions`, `useSwrResource`, `useGrabaciones`… |
| `app/types/` | `domain.ts` (SITES, USER_ROLES, DTOs), `grabaciones.ts`, … |
| `app/utils/` | `api-error.ts` (`mensajeDeError`), `dates.ts` (hora MX), `csv-export.ts`, … |
| `server/api/` | `auth/`, `admin/`, `kpi/`, `campanas/`, `whatsapp/`, `zva/`, `grabaciones/`, `appointments/modalidad.patch.ts`, `sites/health`, `permissions/matrix` |
| `server/utils/` | `session.ts` (`requirePermission`), `role-permissions.ts` (catálogo y matriz), `backend-client.ts`, `db-client.ts` (SQL read-only), `zoom-cc.ts` (S2S), `zcc-recordings*.ts`, `webvtt.ts`, `zva-*.ts` (llamadas, ligar chats a citas, bolsa), `whatsapp-destinos.ts` (número → bot/recepción), `logger.ts` |
| `tests/unit/server/zcc-recordings.test.ts` | el único test |
| `.claude/CLAUDE.md` | "Project Brain" con 11 principios (parcialmente desactualizado) |

## Secciones

Menú: Dashboard · Encuesta de entrada · Campañas · Marketing ▾ · Videoconsultas · Grabaciones · Consumos.
Administración está en el menú del usuario. Arriba hay una barra de "Estado de los 6 sitios".

| Ruta | Permiso | Para qué |
|---|---|---|
| `/` | `view:dashboard` | Citas de SIHOWIN en vivo: Calendario / Lista del día / Buscar cliente; filtros (origen bot/humano/web, status, doctor, modalidad, tipo); CSV; deep link `?site=&date=&cita=` |
| `/encuestas` | `view:encuestas` | `formularios.ENCUESTA`: KPIs, filtros, CSV; drawer con la conversación ZVA que originó la encuesta |
| `/campanas/confirmacion` … `/campanas/reconciliacion` | `view:channels` (3: `send:whatsapp_1on1`) | Campañas 1–7 (ver `sojasa-outbound-campaigns.md`). Pestañas **Ejecutar Campaña** y **Ver Status** (+ Registro en 4/5/6) |
| `/consultas-virtuales` | `view:videoconsultas` | `VIDEO_CONSULTA` + SIHOWIN: plan de las 6 licencias de video compartidas, concurrencia y colisiones |
| `/grabaciones` | `view:recordings` | Todas las llamadas grabadas en Zoom (bot y personal): rango ≤ 31 días, filtros sucursal/atendió/dirección/teléfono, modal con audio y transcripción (agregada el 06/10/2026) |
| `/consumption/zva` (+`/actividad`) | `view:consumption` | Bolsa ZVA del ciclo (minutos voz, interacciones chat, agentless), plantillas WhatsApp, actividad de llamadas y chats cruzada contra citas; CSV con precios solo con `view:consumption_prices` |
| `/admin/promociones`, `/admin/referidores` | `manage:marketing` | ABC por sucursal vía db_sojasa (opción de replicar a las 6) |
| `/admin/users`, `/admin/permisos` | `manage:users`, `manage:permissions` | Rol por usuario; matriz rol × permiso editable en vivo |
| `/admin/reconcile` | `view:reconcile` | Citas orphan O2/O3/O4 |

**Detalle de la cita** (`AppointmentDetailDrawer`, datos de `/api/kpi/appointment-context`):
- **Datos:** paciente, cita, confirmación, comunicaciones enviadas, modalidad (botón Presencial↔Online con
  `manage:appointments`), doctor, referidor, observaciones.
- **Timeline:** cita, conversaciones ZVA de voz y chat y envíos de WhatsApp/correo. Cada conversación lleva un badge que
  dice cómo se ligó a la cita:
  - **"Agendó esta cita":** el `[ENG: id]` aparece en OBSERVACIONES;
  - **"Mismo teléfono"**;
  - **"Probable":** un chat con herramienta `Agendar_*`/`Schedule_*` que estaba activo cuando se registró la cita.
- **Historial:** `ClientProfileDrawer` muestra citas, encuestas y llamadas de ese teléfono en las 6 sedes.

**Campaña 3 (WhatsApp masivo):**
- el selector "Número de envío" agrupa los números en **Bots** (responde el asistente) / **Recepciones** (responde la
  recepción, sin bot) / Sin clasificar (`server/utils/whatsapp-destinos.ts`);
- por defecto elige un bot; con una recepción pide confirmación;
- solo envía si `ENABLE_WHATSAPP_SEND=true`.

## Permisos

- **Roles:** `ti` (superadmin), `admin_sist` (Admin Sistemas), `operacion`, `consumos_zva`, `agentes`.
  - Catálogo y matriz por defecto: `server/utils/role-permissions.ts`.
  - Cambios hechos desde la UI: `.data/role-permissions.json`.
  - Rol de cada usuario: `.data/user-roles.json`.
- **Claves:**

  | Clave | Roles por defecto |
  |---|---|
  | `view:dashboard` | ti, admin_sist, operacion, agentes |
  | `view:channels` | ti, admin_sist, operacion |
  | `view:consumption` | + consumos_zva |
  | `view:consumption_prices` | solo ti |
  | `view:encuestas`, `view:videoconsultas`, `view:recordings`, `run:campana_confirmacion`, `send:whatsapp_1on1`, `manage:marketing` | ti, admin_sist, operacion |
  | `manage:appointments` | + agentes |
  | `view:audit`, `view:reconcile`, `view:integrations`, `manage:users` | ti, admin_sist |
  | `manage:permissions` | solo ti, bloqueado |

- **Servidor:** `await requirePermission(event, 'view:recordings')` (401 sin sesión, 403 sin permiso), `requireAnyPermission`,
  `requireSession`. La matriz se lee en vivo: un cambio en `/admin/permisos` aplica sin desplegar.
- **Cliente:** `definePageMeta({ middleware: ['role'], permission: '…' })` y `usePermissions().canDo('…')` para menú y botones.
- **El rol viaja en el JWT** (cookie `sojasa_session`, 8 h): un cambio de rol aplica al volver a iniciar sesión.
- **Login:**
  - Zoom OAuth valida que la cuenta sea la de Sojasa (`SOJASA_ZOOM_ACCOUNT_ID`);
  - Authentik es el segundo método;
  - "Entrar como Dev" solo existe en `nuxt dev`.
- **Agregar una sección nueva:**
  1. añadir la clave a `PERMISSION_CATALOG`/`DEFAULT_MATRIX`;
  2. añadir el ítem en `AppHeader` con `canDo`;
  3. si debe poder ser página de inicio, añadirla a `LANDING_CANDIDATES`.

## Integraciones

- **db_sojasa:** `DB_SOJASA_BASE_URL` + Bearer `DB_SOJASA_API_KEY`, timeout de 10 s, reintento solo en 5xx. Lo usan
  modalidad, promociones, referidores y la salud de los sitios.
- **sojasa-outbound-campaigns:** `OUTBOUND_CAMPAIGNS_BASE_URL` + `OUTBOUND_CAMPAIGNS_API_KEY`.
  - `POST /run-job?job=` sin reintentos y con 120 s de timeout;
  - previews de las campañas 4/5/6 y HubSpot.
  - Mapeo de campaña a `job`: `confirmacion`, `hubspot`, `job3`…`job7`.
- **SQL Server directo** (`db-client.ts`): solo `SELECT`/`WITH` parametrizados. `queryAllSites` consulta las 6 sedes en
  paralelo con resultado parcial si una falla. Esquemas `sihowin` y `formularios`.
- **Zoom Contact Center** (app S2S "Sistema ALESTRA", la misma que usa db_sojasa; `zoom-cc.ts`):
  - credenciales: `ZOOM_CC_CLIENT_ID`, `ZOOM_CC_CLIENT_SECRET`, `ZOOM_CC_ACCOUNT_ID`.
  - Endpoints:
    - `/contact_center/recordings`: mes a mes, 300 por página;
    - `/contact_center/recording/playback/{id}`: 302 a una URL firmada;
    - `https://zoom.us/v2/contact_center/recording/transcripts/download/{id}?type=voice`;
    - `/virtual_agent/report/engagements` y `/transcripts`;
    - `/contact_center/engagements/{id}`.
- **Meta Graph v21** (solo lectura): números, plantillas aprobadas, analytics.
  - variables `META_GRAPH_ACCESS_TOKEN`, `META_WABA_ID`, `ENABLE_META_GRAPH`;
  - el WhatsApp nunca se envía directo a Meta: va por Zoom CC.
- **HubSpot:** sin acceso directo; todo pasa por outbound-campaigns.

## Variables de entorno (solo nombres)

| Grupo | Variables |
|---|---|
| Sesión | `SESSION_SECRET` |
| Login | `ZOOM_OAUTH_CLIENT_ID`, `ZOOM_OAUTH_CLIENT_SECRET`, `ZOOM_OAUTH_REDIRECT_URI`, `SOJASA_ZOOM_ACCOUNT_ID`, `AUTHENTIK_*` |
| Roles | `BOOTSTRAP_ADMIN_EMAILS`, `BOOTSTRAP_FIRST_USER`, `USER_ROLES_FILE`, `ROLE_PERMISSIONS_FILE` |
| Desarrollo local | `DEV_AUTH_BYPASS*` |
| Zoom CC | `ZOOM_CC_*` |
| Backends | `DB_SOJASA_*`, `OUTBOUND_CAMPAIGNS_*` |
| WhatsApp y Meta | `META_*`, `ENABLE_WHATSAPP_SEND` |
| SQL Server | `DB_USER`, `DB_PASSWORD`, `<SITIO>_DB_HOST/_PORT/_SIHOWIN_DB/_FORMULARIOS_DB` |
| Bolsa ZVA | `ZVA_BILLING_ANCHOR_DAY`, `ZVA_BOLSA_*`, `ZVA_AGENTLESS_FLOW_PATTERN` |
| Citas | `WEB_REFERIDOR_PATTERN` |

El servidor lee `process.env` directo.

## Despliegue

1. Push a `prod` dispara el workflow `.github/workflows/deploy.yml`:
   1. `az acr login --name sojasaregistry`;
   2. build y push de `sojasaregistry.azurecr.io/app-omnichannel-sojasa:<sha>`;
   3. `az containerapp update --name app-omnichannel-sojasa --resource-group rg-sojasa-prod --image …`;
   4. smoke test `curl -f https://<fqdn>/api/health`.
2. **El deploy no corre lint, typecheck ni tests.** `ci.yml` solo corre con `main`/`staging`, así que hay que correrlos a
   mano antes de subir.
3. Verificar la revisión nueva:
   ```bash
   az containerapp revision list -n app-omnichannel-sojasa -g rg-sojasa-prod -o table
   ```
   El 06/10/2026 quedó la revisión `--0000062` con el commit `ad2c441`.

## Local y tests

```bash
pnpm install --frozen-lockfile     # si falla "Cannot find package nunjucks", es porque faltaba instalar
pnpm dev                           # :3000 (si está ocupado: PORT=3005 pnpm dev)
pnpm lint && pnpm typecheck && pnpm test
pnpm vitest run tests/unit/server/zcc-recordings.test.ts
```

- **Mínimo para que levante:** `SESSION_SECRET` de al menos 32 caracteres; para entrar sin Zoom, `DEV_AUTH_BYPASS=true`.
- **Datos reales:**
  - las credenciales Zoom CC de prod se pueden exportar desde el Container App sin imprimirlas;
  - los SQL Server filtran por IP.
- **Tests:** no hay `vitest.config`; solo se prueban módulos puros (por eso la lógica se extrae a funciones puras,
  como en `zcc-recordings.ts`).

## Convenciones

- **HTTP en el cliente:** siempre con `useApiClient()`.
- **Errores visibles:** `mensajeDeError(err, fallback)`; nunca `err.message`.
- **Componentes sin prefijo:** `<ErrorMessage>`. Los nombres deben ser únicos en todo el proyecto.
- **Composables:** `useState` con clave namespaced, `readonly()` + `refresh()`, y un contador de secuencia contra
  respuestas viejas.
- **Endpoints:** `server/api/<área>/<nombre>.<método>.ts`. Cada uno:
  1. primera línea `requirePermission`;
  2. validación con zod;
  3. errores con `createError` y mensaje en español;
  4. caché `useStorage('cache')` con TTL;
  5. `logger.*` en JSON.
- **Hora de México siempre** (UTC−6): `formatMxDateTime`, `todayMx()`.
- **Nunca mostrar dinero en la UI**, salvo el CSV protegido.
- **Commits:** convencionales en español, una línea, que describen lo que ve el usuario y citan quién reportó o el ID.
  Ejemplo:
  `feat: sección Grabaciones con todas las llamadas grabadas en Zoom (bot y personal), con reproductor y transcripción (reporte de grabaciones, Carlos Hernández)`
