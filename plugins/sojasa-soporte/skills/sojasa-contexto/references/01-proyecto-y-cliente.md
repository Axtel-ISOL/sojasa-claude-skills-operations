<!-- Copia de docs/01-proyecto-y-cliente.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/01-proyecto-y-cliente.md y vuelve a correr el script. -->

# Proyecto y cliente

## Quiénes

- **Cliente:** SOJASA MEXICO SC, que opera el **Centro de la Columna Vertebral** (clínicas de columna y rodilla).
  - Cuenta cliente **014537945**, Llave de Servicio **1-2RJXWO3**.
- **Proveedor:** Axtel / Alestra. El soporte lo da **Martin De La Torre Vázquez**, de Servicios de colaboración.
  - Los tickets llegan por el Service Manager ("PM", mesa de servicio TI) y por correo.
- **Operador del bot en la agenda:** las citas que crea el asistente virtual quedan en SIHOWIN con `OPERADOR='ALESTRA'`.

## Sucursales

| `site_id` | Clínica | Abrev. |
|---|---|---|
| `mixcoac` | Mixcoac (CDMX) | MIX |
| `satelite` | Satélite (Edo. Méx.) | SAT |
| `guadalajara` | Guadalajara | GDL |
| `monterrey` | Monterrey | MTY |
| `puebla` | Puebla | PUE |
| `queretaro` | Querétaro | QRO |

### Números de teléfono por sucursal (tabla definitiva, Martin, 25/11/2026)

| Localidad | Público | PSTN a Zoom Phone | PSTN a Zoom CC | Método de migración |
|---|---|---|---|---|
| Satélite | 55 5344 1000 | 55 5344 4404 | 55 9158 4803 | Agnity cambio de prefijo + AC manipulación |
| Mixcoac | 55 5339 6430 | 442 478 0998 | 55 9158 4809 | Agnity cambio de prefijo + AC manipulación |
| Querétaro | 442 478 0999 | 442 478 0991 | 55 9158 4806 | Agnity cambio de prefijo + AC manipulación |
| Puebla | 222 644 3030 | 222 644 3001 | 55 9158 4807 | Agnity cambio de prefijo + AC manipulación |
| Monterrey | 81 8850 3673 | 81 8647 2624 | 55 9158 4805 | Agnity cambio de prefijo + AC manipulación |
| Guadalajara | 33 3616 4329 | 33 4737 5490 | 55 9158 4808 | Agnity cambio de prefijo + AC manipulación |

- **Público** es el que conoce el paciente (el mismo que da `GET /sucursales`).
- **PSTN a Zoom CC** es el punto de entrada del flujo `VOICE-AGENT-LOGIC-<SEDE>-FLOW` de cada sede (revisado por API el
  25/11/2026: los seis coinciden).
- La captura original tenía una séptima fila cortada, que no se alcanzaba a leer.
- **Otros números de Zoom CC (bloque 55 9158 48xx), según los puntos de entrada de los flujos al 25/11/2026:**
  - 4800 `CONFIRMACION_CITA`;
  - 4801 `SOJASA-ALL-FLOW-SIMPLE` (también +52 81 1934 9891);
  - 4802 `MIXCOAC ENGLISH`;
  - 4810 `SOJASA-ALL-FLOW-SIMPLE-INGLES`;
  - 4811–4816 los flujos en inglés de GDL, MIX, MTY, PUE, QRO y SAT (4811 GDL, 4812 MIX, 4813 MTY, 4814 PUE, 4815 QRO,
    4816 SAT);
  - **4804, sandbox de voz (`SBX-VOICE-AGENT-LOGIC-FLOW`).** No es de ninguna sucursal: antes estaba en `BALANCEO_TEST`.

Cada sucursal tiene su propio SQL Server con dos bases:
- **SIHOWIN**: la agenda y el expediente; es el sistema de la clínica.
- **formularios**: catálogo de citas, promociones, videoconsultas, encuestas, referidores.

## Contactos del cliente (quién reporta)

| Nombre | Buzón | Notas |
|---|---|---|
| Eduardo Santoyo (Nuñez) | cmanager@centrodelacolumnavertebral.com.mx | El que más reporta. Saludo: "Buen día Eduardo," |
| Carlos Eduardo Hernández Nava | sist2.mex@centrodelacolumnavertebral.com.mx | Sistemas. Saludo: "Buen día Carlos Eduardo," o "Buen día Carlos," |
| Héctor García (Héctor Iván García Martínez) | callcenter@centrodelacolumnavertebral.com.mx | Call center |
| Alejandro Nieto ("Alex") | sist.mex@centrodelacolumnavertebral.com.mx | Sistemas; destinatario "Para" de la plantilla de correo |
| — | marketing@centrodelacolumnavertebral.com.mx | Va en copia |

La plantilla de Outlook "Plantilla SOJASA" ya trae a todos los destinatarios (Para: sist.mex@ y 7 en CC).

## Cómo funciona la solución

```
Paciente ──► Zoom Contact Center (flujos por canal y sede)
              │
              ├─ Voz: VOICE-AGENT-LOGIC-<SEDE>-FLOW ─► agente "primera_vez_all_sites" o "Cliente_Existente"
              ├─ WhatsApp bot: CHAT-AGENT-WHATSAPP-<SEDE> ─► "agendamiento_primera vez_wspp" o "whatsapp_cliente existente"
              ├─ WhatsApp recepción: WHATSAPP-RECP-<SEDE> ─► directo a la cola de recepción (sin bot)
              ├─ Chat web / Facebook / Instagram ─► "chat_agent" (y "chat_agent_english")
              └─ Video Consulta ─► valida teléfono y encola en video
                     │
                     ▼  herramientas HTTP de los agentes (ZVA)
              API de citas db_sojasa (Azure Container Apps) ──► SIHOWIN + formularios de cada sede
                     ▲
              Dashboard "SOJASA ADMIN" (sojasa-omnichannel-platform) ── lee SQL (solo SELECT) y Zoom; escribe vía APIs
              Servicio de campañas (sojasa-outbound-campaigns) ── llamadas de confirmación, WhatsApp, correo, HubSpot
              Agendador web (agendamiento-virtual-sojasa) ── página pública de citas (consume db_sojasa)
```

**Qué hace cada agente virtual:**
- **Primera vez** (voz y WhatsApp): da informes, cotiza (con promociones si el paciente las menciona) y agenda la
  valoración. Transfiere a recepción cuando el paciente ya es de tratamiento o lo pide.
- **Cliente existente** (voz y WhatsApp): consulta, confirma, reagenda, cancela, cambia de modalidad o de sucursal, y
  agenda la consulta de segunda vez (seguimiento sin costo si califica).
- **chat_agent:** chat web, Facebook e Instagram. Agenda y trámites.

## Reglas de negocio que más salen en tickets

- **Primera vs. segunda vez:**
  - la consulta de **seguimiento (2a vez)** es **sin costo**, dura 40 min y no aplica promociones;
  - califica si el paciente **asistió** (`ACUDIO_PAC=1`) a una consulta de la **misma especialidad** en los **últimos
    90 días** (por sede);
  - agendar sin asistir no cuenta;
  - si la clínica no marca la asistencia, el sistema lo trata como primera vez. Es causa frecuente de tickets: se le
    pide al cliente marcar la asistencia.
- **El paciente se identifica por el teléfono desde el que se comunica.** Si escribe desde otro número, el sistema no
  ve su historial (es el diseño). Se recomienda unificar el número en SIHOWIN.
- **Promociones:**
  - solo se aplican si el paciente las menciona (palabra, alias o monto);
  - el bot debe mandar el código al agendar;
  - si se mencionan justo después de agendar, se aplican a la misma cita.
- **Médicos sin correo** en SIHOWIN no aparecen ni reciben citas del bot ni del agendador web.
- **Ingreso a tratamiento** (terapias, sesiones, infiltraciones): el bot no agenda; transfiere a recepción.
- **Tercera visita o más** en la ventana: se transfiere a un humano.
- **Cambio de sucursal:**
  - se crea la cita en la sede nueva y solo después se cancela la original;
  - el historial de otra sede sí cuenta para 2a vez (decisión de Martin, 04/10/2026).
- **Videoconsultas:** el paciente entra con su teléfono el mismo día de la cita. Las clínicas comparten 6 licencias de
  video.

## Glosario

| Término | Significado |
|---|---|
| ZCC | Zoom Contact Center (flujos, colas, campañas) |
| ZVA | Zoom Virtual Agent (los bots; se editan en Zoom AI Studio) |
| Engagement | Una conversación o llamada en Zoom. Su ID (22 caracteres, p. ej. `jwRqkjR8SBetzxAircRbVw`) es el "ID" de los tickets |
| BH / NBH | Business hours / non business hours (horario de atención) en los flujos de voz |
| Skill / habilidad | Instrucciones + herramientas de un agente para una tarea (p. ej. `Agendar_cita_whatsapp_v4`) |
| Orientación (guidance) | Instrucciones generales del agente |
| SIHOWIN | Sistema de la clínica (agenda, expediente) |
| PM / Service Manager | Sistema de tickets de Axtel; folios SD (cliente), RF/IM (internos) |
| `[ENG: id]` | Marcador al inicio de las observaciones de la cita con el engagement que la agendó |
| Campaña 1 | Llamadas de confirmación de citas del día siguiente (hoy se ejecuta a mano desde el dashboard) |
