---
name: sojasa-diagnostico
description: Técnicas de solo lectura para averiguar qué hizo el bot o el sistema en un caso de Sojasa — leer zva_transcript/zva_tracing, consultar la API de Zoom (S2S), buscar en los logs de Azure Log Analytics (KQL) y usar los endpoints de lectura de la API de citas db_sojasa. Úsala para reconstruir un agendado, una cotización, una videoconsulta o una conversación, aun sin ID de engagement.
---

# Diagnóstico (solo lectura)

Detalle y comandos en `references/05-diagnostico.md`. La lógica de la API y los textos de log están en
`references/repos/db_sojasa.md`; las skills y flujos de Zoom, en `references/repos/sojasa-zcc.md`.

## Reglas

- **Solo lectura.** Nada de smart-booking, cancelar o confirmar de prueba, ni "Depurar" en Zoom, ni
  `validate_smart_booking.py`, ni tests `live`. Avisar a Martin cuando se consulta producción.
- **Secretos:** se leen a variables (`az containerapp secret show …`) y **nunca se imprimen**.
- **Horas:** los logs y la API de Zoom están en UTC; México = UTC−6.

## Receta general

1. **Conversación:**
   - del transcript, qué pidió el paciente y qué le prometió el bot;
   - del tracing, qué herramientas llamó, con qué parámetros (`site_id`, `codigo_promocion`, `es_segunda_vez`,
     `engagement_id`, `telefono`) y qué respondió la API.
2. **API:** en Log Analytics (workspace `78593cd4-83d9-4872-afc9-7490b844b6df`, `ContainerAppConsoleLogs_CL`,
   `Log_s`, app `app-zva-api-sojasa-production`), buscar por los 10 dígitos del teléfono, el `CVE_CITA` o el engagement.
   - El `INSERT INTO [HPAGENDACITAS]` trae los datos originales.
   - Las frases clave están en `references/repos/db_sojasa.md`.
3. **Estado actual** con endpoints de lectura:
   - `GET /clients/{tel}/cross-site-lookup`;
   - `GET /patients/{tel}/pricing-eligibility?especialidad=&site_id=`;
   - `GET /appointments/phone/{tel}?site_id=`;
   - `GET /appointments/?site_id=&fecha_desde=&fecha_hasta=`;
   - `GET /precios/?…`;
   - `GET /video-consulta/phone/{tel}/exists`.

   La clínica pudo editar la cita después.
4. **Zoom** (token S2S con las credenciales del Container App `app-omnichannel-sojasa`):
   - `/virtual_agent/report/engagements` y `/transcripts`: **solo chats cerrados, ~24 h después**;
   - `/contact_center/engagements/{id}`;
   - `/contact_center/recordings`.

   Si un ID no aparece, buscarlo en la interfaz (Análisis e informes → Agentes virtuales → Detalles de conversación).
5. **Causa:** comparar contra la skill activa (`sojasa-zcc/zva/<canal>/<agente>/`, versión según `info.md`) y contra la
   regla del código. Distinguir:
   - error del bot (instrucciones);
   - regla del sistema (diseño);
   - dato de la clínica (asistencia sin marcar, otro teléfono);
   - del paciente (otro número).

## Sin ID de engagement

1. Buscar en los logs por el nombre o el teléfono del paciente y la fecha.
2. Con el `CVE_CITA` (de `GET /appointments/?…` o de la captura de SIHOWIN), buscar el INSERT y de ahí el teléfono.
3. Con el teléfono, buscar el lookup, `/precios` y smart-booking.
4. Con la hora, buscar la conversación en Zoom (reportes o grabaciones del día).

Si no hay ningún dato, pedir al cliente el ID de conversación o el nombre y teléfono del paciente.
