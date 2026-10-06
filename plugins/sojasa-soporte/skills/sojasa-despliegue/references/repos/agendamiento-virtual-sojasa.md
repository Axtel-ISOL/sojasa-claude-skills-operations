<!-- Copia de docs/repos/agendamiento-virtual-sojasa.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/repos/agendamiento-virtual-sojasa.md y vuelve a correr el script. -->

# agendamiento-virtual-sojasa (agendador web de citas)

- **Ruta local:** `~/Developer/axtel/axte-v2/agendamiento-virtual-sojasa`
- **Remoto:** `github.com/Axtel-ISOL/agendamiento-virtual-sojasa`
- **Rama de producción:** `prod` (`master` está desfasada)
- **Producción:** Container App `app-zva-app-sojasa`, resource group `rg-zva-api-sojasa`

## Qué es

El agendador web público del Centro de la Columna Vertebral, embebido en su sitio (permite iframes).
El paciente:
1. elige clínica, consulta, fecha, médico y horario;
2. confirma sus datos.

También puede buscar su cita por teléfono para reagendarla o cancelarla.

**Stack:** Nuxt 4 (Vue 3 + Nitro), Nuxt UI 4 + Tailwind 4, Pinia, i18n (español; inglés en `/en`), nodemailer,
pnpm 10.18.3.

## Pantallas

Solo existe `app/pages/index.vue`: un asistente de 5 pasos más un modal.

| Paso | Componente | Qué hace |
|---|---|---|
| 1. Clínica | `ClinicaComponente.vue` | Elegir sede |
| 2. Consulta | `ConsultaComponente.vue` | Especialidad, modalidad, estudios y precio |
| 3. Fecha | `FechaComponente.vue` | Días con disponibilidad (sin domingos) |
| 4. Médico | `MedicoComponente.vue` | Médico y horario, con foto |
| 5. Confirmación | `ConfirmarCitaComponente.vue` | Datos del paciente; adjuntos de hasta 3 MB cada uno, 4 MB en total |
| Modal "Gestionar cita" | `GestionCitasComponente.vue` | Buscar por teléfono, reagendar o cancelar |

## Datos: consume la API `db_sojasa`

Todas las llamadas están en `app/services/apiService.ts`, con base
`https://app-zva-api-sojasa-production.livelyglacier-e781e576.eastus.azurecontainerapps.io`.

| Dato | Origen |
|---|---|
| Sucursales | Estáticas en `app/data/clinicas.ts` (6 sedes; el `slug` es el `site_id`) |
| Consultas | `GET /medical-services/?site_id=` (mock de respaldo `app/data/tiposConsulta.ts`) |
| Precios | `POST /precios/` y `GET /patients/{tel}/pricing-eligibility` |
| Médicos | `GET /doctors/?site_id=&modalidad=&specialty=` (mock de respaldo `app/data/medicos.ts`) |
| Horarios | `GET /doctors/{id}/slots?fecha=DD/MM/YYYY&duracion=&site_id=` |
| Gestión de citas | `GET`, `PUT` y `DELETE /appointments/phone/{tel}?site_id=` |
| Agendar | `POST /appointments/smart-booking?site_id=<slug>` con `referidor_hubspot:'Agenda Online'` y `aplicar_promo_default:true` |

Si el paciente adjunta estudios, se manda un correo con `POST /api/send-email`
(`server/api/send-email.post.ts`, nodemailer).

## Riesgos (06/10/2026)

- ⚠️ El destinatario del correo con estudios sigue **forzado en "MODO PRUEBA"** a un buzón personal
  (`ConfirmarCitaComponente.vue`), no al médico.
- ⚠️ **La contraseña SMTP está escrita en el código** y quedó en el historial de git. Hay que moverla a variables y
  rotarla. Las variables `EMAIL_*` existen en `.env.example` pero el código no las usa.

## Fotos de los médicos (ticket típico: "no aparece la foto del doctor")

- **Ruta:** `public/images/doctors/<sede>/<slug-del-nombre>.<ext>`.
  - `<sede>`: `guadalajara`, `mixcoac`, `monterrey`, `puebla`, `queretaro` o `satelite`.
- **Se asocian por NOMBRE, no por ID** (`app/composables/useDoctorImage.ts`):
  - se toma `HPMEDICO.DESC_MEDICO` tal como lo devuelve `/doctors/`;
  - se pasa a minúsculas, sin acentos (ñ→n), sin símbolos, y los espacios se vuelven `-`;
  - ejemplo: "LOPEZ SOLIS DIANA KAREN" → `puebla/lopez-solis-diana-karen.jpg`;
  - **el orden de las palabras y los prefijos ("DR.") cuentan.** Si el nombre cambia en SIHOWIN, la foto deja de asociarse.
- **Formato:**
  - prueba `.jpg`, `.jpeg`, `.png` y `.webp`, en ese orden; sin foto muestra las iniciales;
  - archivo en minúsculas (el contenedor distingue mayúsculas);
  - avatar de 48–64 px con recorte cuadrado: conviene un retrato centrado de unos 50 KB.
- **Alta de una foto:** agregar el archivo y hacer push a `prod`, que redespliega solo. Ejemplo: commit `8a23d9e`.

## Cuándo aparece un médico en el agendador

**Backend** (`db_sojasa/app/api/routes/doctors.py`):
1. `HPMEDICO.STATUS = 0` (activo).
2. `EMAIL_MEDICO` no vacío. Un médico sin correo no aparece ni recibe citas del bot.
3. `CVE_ESPEC` está en `CATALOGO_CITA.Especialidad_sihowin` (base `formularios` de la sede).
4. Tiene un tipo de consulta que coincide con la especialidad y la modalidad.

**Frontend:**
5. Tiene al menos un horario libre en la fecha elegida (si es hoy, solo horas futuras).

## Despliegue

- Push a `prod` → workflow `.github/workflows/app-zva-app-sojasa-AutoDeployTrigger-*.yml`:
  1. `az acr build` en `sojasaregistry` (`app-zva-app-sojasa:<sha>`);
  2. `az containerapp update` sobre `app-zva-app-sojasa`.
- Dockerfile: `node:20-alpine`, `pnpm@10.18.3`, `NITRO_PRESET=node-server`, puerto 3000.
- Quedan `vercel.json` y `.vercelignore` de una etapa anterior.

## Variables (solo nombres)

`NUXT_PUBLIC_API_BASE_URL`, `NUXT_PUBLIC_API_KEY` (pública, llega al navegador), `NUXT_PUBLIC_DEFAULT_SITE_ID`,
`BACKEND_API_URL` (proxy de desarrollo), `NITRO_PRESET`, `PORT`, `HOST`.

## Documentación del repo

El `README.md` es la plantilla de Nuxt. El manual funcional está en `MANUAL_DE_USUARIO.md`.
