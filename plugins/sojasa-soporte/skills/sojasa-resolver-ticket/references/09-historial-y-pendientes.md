<!-- Copia de docs/09-historial-y-pendientes.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/09-historial-y-pendientes.md y vuelve a correr el script. -->

# Historial de tickets y pendientes

Reconstruido de las sesiones del 05/08 al 06/10/2026 y del `git log` de los repos.

- **Fechas:** hora de México. "A → B" = atención → cierre.
- **IDs:** **SD** = folio del cliente; RF/IM = interno (**no se le menciona al cliente**). Los commits son hash corto
  (repo indicado); "zcc" = `sojasa-zcc`.
- **Antes de investigar un ticket nuevo, buscar aquí** por SD, engagement o tema: muchos reportes se repiten.

## Tickets

| # | Fecha | SD | RF/IM | Engagement · canal/agente | Título | Causa raíz | Corrección | Estado |
|---|---|---|---|---|---|---|---|---|
| 0 | 21/08 | — | — | eqlOUo_UQ8WfRSgftTjvEQ | Error en dashboard y el bot no transfirió | El bot anunció la transferencia sin ejecutar la tool; correo con `read timeout` (SMTP sin timeout) | Refuerzo de instrucciones de transferencia | Resuelto (deuda SMTP abierta) |
| 1 | 22/08 | — | IM0005423053 | JSgDi1OVSCS6ovILbeCAFQ · `chat_agent` (FB) | Paciente de seguimiento cotizada a $800 | `/precios/` no aplicaba la regla de 2a vez que sí usaba smart-booking | db_sojasa `94da855` (`telefono` → `es_segunda_vez`); zcc `40f7e24` | Resuelto |
| 2 | 23/08 | — | IM0005423096 | M21-zhGmQfi2bVrWj4W_vw · WA cliente existente | El bot negó la promo de $400 | `/precios/` no reconocía el monto mencionado; el bot no recotizó | db_sojasa `183d6e4`; regla de recotizar en 7 skills (zcc `ca1df4c`/`20c438a`) | Resuelto |
| 3 | 23/08 | — | IM0005423096 | — | Campañas 4 y 5 "no entregan" | No se encontró falla (`success` = 2xx de Zoom; no hay acuse de entrega) | Se pidió un caso concreto | Esperando cliente |
| 4 | 24/08 | — | IM0005423140 | sin ID | "No tiene citas" con cita vigente | Se cerró como alucinación (la causa real salió en el #6) | Refuerzo | Cerrado |
| 5 | 24/08 | SD0005679855 | IM0005423946 | w69dePkxQ3OopA8NnkKp5Q · WA cliente existente | No genera cita de entrega de estudios | 3 parámetros obligatorios en la tool → Zoom responde 400 en 0 ms sin llamar | `Agendar_cita_whatsapp_v3` con parámetros opcionales | Resuelto |
| 6 | 24/08 | — | — | o5KYy966T7G-z8oAUYy-Pg · WA cliente existente | "No tiene citas" con consulta pendiente | `Confirm_Appointment` con `site_id` inventado, sin consultar historial | `Confirmar_cita_v2`; luego db_sojasa `89c61ed` | Resuelto |
| 7 | 24/08 | — | — | — (Campaña 3) | WhatsApp por CSV: 36/36 fallidos | Exigía parámetros a una plantilla sin variables; CSV de Excel mal decodificado | campañas `f739e8d`; dashboard `c04094f` | Resuelto |
| 8 | 25/08 | SD0005681678 | — | — | "Sin recordatorio" aunque sí se envió | Los badges leían flags de SIHOWIN, no el registro de envíos | dashboard `414403f` | Resuelto |
| 9 | 28/08 | — | — | — (GDL) | Correo de una cita que "no está" en SIHOWIN | smart-booking respondía lo solicitado, no lo guardado tras una reagenda | db_sojasa `4ea0016` | Resuelto |
| 10 | 28/08 | SD0005687892 | — | zyNx0CfbQjWFyPZFefF7VA · voz saliente | Pide "cobija" para la promo y cotiza $800 | Ejemplo fijo en `Consultar_precios_promociones`; no ofrecía la promo en salientes | `Consultar_precios_promociones_v2`; zcc `da57ce4` | Resuelto (el cliente debe depurar 25 promos activas en Puebla) |
| 11 | 28/08 → 01/09 | SD0005686341 | — | LlYAxgcTTeezJUASnp_ORQ · WA cliente existente | El bot "no ve" la cita | El saludo afirmó la cita sin consultar | `Historial_paciente_v2` en 3 agentes; db_sojasa `b4481eb`; zcc `da57ce4` | Resuelto (2 bloques de guidance sin pegar en Zoom) |
| 12 | 31/08 | SD0005686655 | — | E2GE-dCWSQGfeAQDXdky4Q (MTY) | Dice Rodilla y es Columna | La API devolvía Rodilla (misma causa que el #20) | Corregido el 07/09 | Cerrado |
| 13 | 01/09 → 04/09 | SD0005686649 | — | — | El dashboard no muestra evidencia del envío | 403 para el rol Call Center en templates y email-preview | dashboard `3054f72` | Resuelto |
| 14 | 03/09 | — | — | Q_oEfIQ2Tu-wevk3Hlu-HQ | Cita de 1a vez a paciente existente | Probable: otro número | Acuse | Pendiente (sin trazas) |
| 15 | 03/09 → 04/09 | — | — | ppV6hgcuSvqLbSjT-C0CRA · voz Cliente_Existente | Tratamiento agendado como 2a vez sin costo | El historial no tenía vigencia (contaba una consulta de 158 días) | db_sojasa `28bdbb2` (`SEGUIMIENTO_VIGENCIA_DIAS=90`) | Resuelto (timeouts de MTY sin cierre) |
| 16 | 04/09 | SD0005693303 | — | S-jIHptTQNyPWZiRTqo09w | Reagenda forzada al médico anterior | El médico preferido no filtraba `acudio_pac=1` | db_sojasa `39bfaa6` | Resuelto |
| 17 | 04/09 → 09/09 | — | — | 6wmHFUUVTD6dXP9p9c_3sA | 1RA VEZ con observación "[SEGUNDA VEZ]" | El agente decidía la vez sin transmitirla | db_sojasa `97820fc` (manda el `es_segunda_vez` del agente) | API resuelta; las skills no lo mandaban hasta el #51 |
| 18 | 04/09 → 10/09 | — | RF0001605062 | EBCtUZ28T5qfq6ipj2jtgQ · voz | Tratamiento agendado como 1a vez de $800 | La consulta previa no estaba ligada al teléfono | db_sojasa `78f917e` (`ingreso_a_tratamiento` → transferir) | Resuelto |
| 19 | 07/09 | — | — | ovxSpIO5TIa15QA7U-B6Fg · chat | "No tengo cita" al confirmar | `site_id` inventado; `/confirm` buscaba en una sede | db_sojasa `89c61ed` + `1bc2956` | Resuelto |
| 20 | 07/09 | — | — | Tcal3SZZTGiSNOLluZMqIg · chat (MIX) | Dice Rodilla y es Columna | El tipo salía de la especialidad del médico; `id_cita` de promo sin mapear | db_sojasa `be04cc6` | Resuelto |
| 21 | 10/09 | — | — | AmDxhjajQiGFTz-xn7OW9A (real: b2SA6x-jQD-pKpQLlgV8Xw) · voz | 2a vez agendada como 1a | Número sin historial (diseño) | — | Esperando cliente |
| 22 | 11/09 → 22/09 | — | — | LYULu6SfQryw922r0PeVEg · `chat_agent` (Messenger) | Confirmó una cita que no creó | El cierre podía redactarse sin ejecutar la tool | `Agendar_cita_promociones_v5`: sin `cve_cita` no se confirma; zcc `f51d50e` | Resuelto |
| 23 | 14/09 → 15/09 | — | — | (reunión) | Paciente existente entra al flujo de 1a vez | Identificación por número | Regla "ya fue atendido → transferir" en 5 agentes; zcc `d841921` | Resuelto (WA completo en el #40) |
| 24 | 17/09 | — | — | — | Quitar destinatarios externos de notificaciones | — | db_sojasa `08b43f6`; agendador `c92cfc4`/`9232aef` | Resuelto |
| 25 | 22/09 | — | — | s5YJaGhmT8SdTyl94NN_Hw | ~15 correos de confirmación a un paciente | El log de envíos solo insertaba; un `failed` previo impedía registrar el éxito y reenviaba cada hora | campañas `2d73dbf` (upsert) + `d027ad5` | Resuelto |
| 26 | 22/09 → 23/09 | — | — | 4kiUBxBcTbGKI1EGc3eNsQ · FB | Dijo que agendó y no hay registro | Igual que el #22 | Igual | Resuelto |
| 27 | 23/09 | — | — | fpONJhTBRfa7HWOiBjdzAw · WA cliente existente | No cambió de presencial a online | PATCH con parámetros en Query: Zoom los descarta | Parámetros a body; db_sojasa `d3e5ee5` | Resuelto |
| 28 | 23/09 | — | — | — | Sin promociones con el ortopedista | `COMBINADA_DINAMICA` activa en las 6 sedes | `PATCH /promociones/{id}` `activa=false` (autorizado) | Resuelto |
| 29 | 23/09 → 06/10 | SD0005715495 | IM0005453280 | jUV9oTr3TJ2OQJZFgCwQlw · WA recepción GDL | Paciente nuevo cae directo a recepción | Escribió al número de recepción: `WHATSAPP-RECP-*` encola directo, sin bot (las 6 sedes) | Se ofrecieron 3 opciones (recomendada la 2: el bot atiende solo a los de primera vez) | **Esperando decisión del cliente** |
| 30 | 23/09 | — | — | 3g2bVVJjQmeF7BOdrhqEOg · `chat_agent` | Seguimiento "no candidata" | Su única cita no tenía `acudio_pac` | — (diseño) | Cerrado |
| 31 | 23/09 → 06/10 | SD0005721615 | IM0005458484 | sin ID · WA | 1a vez que era 2a + folios duplicados | Número sin historial: la cita nació sin folio y el alta generó otro | Recomendación: unificar teléfono | Cerrado (diseño) |
| 32 | 23/09 → 04/10 | SD0005721688 | RF0001612019 | sin ID (Messenger) | $800 registrada y $400 confirmada | La reagenda no actualizaba `ID_CITA` | db_sojasa `116cb9e` (+ `f2da3e4`) | Resuelto |
| 33 | 23/09 | — | — | — | Videoconsultas canceladas siguen activas en el dashboard | El dashboard leía `VIDEO_CONSULTA.STATUS`; SIHOWIN solo cambia la cita | dashboard `df74afe` | Resuelto |
| 34 | 23/09 → 05/10 | SD0005720827 | RF0001611800 | (solicitud) | Engagement de las citas de chat en el dashboard | Ninguna tool mandaba `engagement_id`; el reporte de Zoom no trae teléfono en chats; sesiones de 24 h | db_sojasa `ac2e328` (`[ENG: id]`); dashboard `f1be7a2` + `f2fb79c`; zcc `df97592` | Resuelto |
| 35 | 23/09 → 06/10 | SD0005721558 | IM0005458448 | tMXjUIMkQimysWwx0UoV7Q, yYaKr6MySD6Oxijh39hEKg | Videoconsulta MTY duplicada, la paciente no entraba | Carrera en smart-booking (2 citas y 2 salas); el portal elegía la cancelada | dashboard `df74afe`; db_sojasa `06ab05f`, `f247596`, `9667d57` + `369667d` | Resuelto |
| 36 | 02/10 → 06/10 | SD0005717044 | IM0005454444 | jwRqkjR8SBetzxAircRbVw | Videoconsulta: teléfono con espacios no entra | Comparación exacta del teléfono; `VIDEO_CONSULTA` guarda su propia copia | db_sojasa `b60c9f0` | Resuelto |
| 37 | 03/10 | SD0005736617 | RF0001615859 | — | "Agendó cita de $800 y es con RM" | Sin datos | — | **Pendiente: pedir ID al cliente** |
| 38 | 04/10 | SD0005734230 | RF0001615152 | YwqkyrJRQgCQ-8yLL9J3sQ · voz Cliente_Existente | Pedía terapias y quedó como 1a vez | Tratamiento tratado como seguimiento y "sin costo" sin validar; valoración sin `acudio_pac` | `Agendar_cita_segunda_vez` (reglas 0.3, 0.4); zcc `a495d10` | Resuelto (el cliente debe marcar la asistencia) |
| 39 | 04/10 | SD0005732963 | RF0001614803 | JR3ZjZ1SSzuBFHPYUMQjng · voz primera vez | $800 agendada y $400 confirmada | El guard de 120 s descartaba la promo pedida después de agendar | db_sojasa `f2da3e4` + `116cb9e` | Resuelto |
| 40 | 04/10 | SD0005732714 | RF0001614737 | KuFudTp-SHqgVdfcRBnc7g · WA primera vez | No canaliza a recepción a quien quiere iniciar tratamiento | El agente no tenía transferencia | Skill `Transferir a Humano` + orientación; zcc `a495d10` | Resuelto |
| 41 | 04/10 | SD0005730495 | RF0001614077 | — | Médicos sin correo con citas del bot (6 sitios) | Correo vacío guardado como `''`; los pools de Rodilla y combinada no filtraban | db_sojasa `ff2848a` + `e2a3a6d` | Resuelto (el commit cita por error SD0005721558) |
| 42 | 04/10 | SD0005727119 | RF0001613726 | sin ID | Reagenda como 1a vez a paciente que ya acudió | Dos registros con teléfonos distintos | — (diseño) | Cerrado (quedó una cita duplicada activa) |
| 43 | 04/10 | SD0005726880 | RF0001613642 | wCM9-8P3QAu-DY3vpWCEUQ · WA primera vez | $800 agendada y "gratis con RM" confirmada | `codigo_promocion` opcional y después de agendar; la API no leía observaciones | Paso obligatorio en 3 agentes (zcc `0f2b4c3`); db_sojasa `54eaffb` | Resuelto |
| 44 | 04/10 | SD0005726407 | RF0001613488 | eYbKJLczSKi6j8fa8IAsUQ · WA cliente existente | Falló el cambio de sucursal | No existía "mover de sede" | db_sojasa `c2ed1c6` (`/cambiar-sucursal`); skill `Cambiar_sucursal` (zcc `04e7f9e`) | Resuelto |
| 45 | 04/10 | SD0005725025 y SD0005722411 | RF0001613060 / RF0001612320 | — | Foto de una médica en el agendador (Puebla) | Las fotos no vienen de SIHOWIN | agendador `8a23d9e` + `cd5ac39` | Resuelto |
| 46 | 05/10 | SD0005719886 y SD0005716851 | RF0001611511 / RF0001611021 | IEjc3fJ3R0mmwYd--jRvcg (+2) · voz | Cita online duplicada en SIHOWIN | Dos smart-booking concurrentes (4 workers, varias réplicas) | db_sojasa `9667d57` + `369667d` (`sp_getapplock`) | Resuelto |
| 47 | 05/10 | SD0005737113 | IM0005471026 | cdH5XtqlTEWuCsrXp64UJw · WA cliente existente | $800 registrada y $400 confirmada | Guard de 120 s + skill sin regla de promoción | db_sojasa `f2da3e4`; zcc `98a7160` | Resuelto (validar que se cobró $400) |
| 48 | 05/10 | SD0005734644 | IM0005469116 | Z8noRdQsR36Roro6ud89-w (+2) | Prospectos asignados a recepción de Satélite | Campaña 3 enviada desde el número de recepción (sin bot) | dashboard `502b288` (Bots/Recepciones + confirmación) | Resuelto |
| 49 | 05/10 | SD0005730528 | IM0005465922 | — | Campaña 1 con error en las 6 clínicas | Teléfono de prueba fijo, lista placeholder, payload inválido, duplicados, tope de campañas | campañas `01457ac`, `605dbde`, `a4e0888`, `1020226` | Resuelto (el Job 1 no corre solo) |
| 50 | 05/10 | SD0005725156 | IM0005461142 | VkNvE14ESDC2EO9asuE_Yg · WA primera vez | No aplicó consulta gratis con RM | La tabla de parámetros de `Consultar_precios` pedía campos inexistentes; el bot respondió de memoria | "## 3 - Precio" en 4 agentes (zcc `39c247b`) | Resuelto |
| 51 | 05/10 | SD0005724942 | IM0005461010 | iGh9j8U6S9aigNMUjQp7pg · WA cliente existente | 2a vez registrada como 1a | La skill tomaba "tiene historial" como 2a vez y no mandaba `es_segunda_vez`; consulta sin `acudio_pac` | `Agendar_cita_whatsapp_v4` (`Validar_2da_vez_wa4`); zcc `934cdfe` | Resuelto (**falta apagar la v3**) |
| 52 | 05/10 | SD0005723614 | IM0005459955 | — | Grabaciones no visibles en el dashboard | No había vista para llamadas del personal | dashboard `ad2c441` (`/grabaciones`) | Resuelto |
| 53 | 06/10 | SD0005723555 | IM0005459914 | zGZvYpw2Sp2IZds3rons1w · WA primera vez | Aseguradoras: dijo "valor de la consulta" | El modelo parafraseó la respuesta | `Informacion_general` en 4 agentes; zcc `19b3804` | Resuelto |

Requerimientos internos de agosto (sin folio):
- **Campaña 2:** filtros de HubSpot.
- **API de campañas congelada:** `requests` bloqueante en un loop async con 1 worker.
- **Job 7:** reconciliación HubSpot↔SIHOWIN (503/504 corregidos; nota de auditoría).
- **HubSpot:** registro del intento de llamada.

**Patrones que se repiten:**
- una regla implementada en un camino y no en su hermano (Rodilla vs. Columna, crear vs. reagendar);
- la asistencia sin marcar;
- pacientes con dos teléfonos;
- el bot afirmando algo sin haber llamado a la herramienta;
- parámetros obligatorios o en Query que Zoom descarta.

## Pendientes al 06/10/2026

### Del cliente

| Tema | Qué falta |
|---|---|
| SD0005736617 | Pedir el ID de conversación o el nombre/teléfono del paciente. **Recordárselo a Martin cuando diga "terminamos".** |
| SD0005715495 | El cliente debe elegir una opción (recomendada la 2). Después: aplicar en los 6 `WHATSAPP-RECP-*`, sincronizar `sojasa-zcc/flows/whatsapp` y mandar la Validación y Cierre |
| Asistencia sin marcar | Marcar `acudio_pac` (sobre todo el #38) |
| Pacientes con dos teléfonos | Unificar registros (#42, que tiene una cita duplicada activa, y #31) |
| #47 | Validar que se cobró $400 |
| Promociones | Definir la promo vigente por tipo (25 activas en Puebla). "Ingreso a tratamiento" no existe en el catálogo |
| Campaña 1 | Ejecutarla a diario desde el dashboard o activar `AUTO_JOB1_ENABLED` |
| Grabaciones | Dar el permiso "Grabaciones" al rol de quien lo necesite |

### De Martin (Zoom / Outlook)

- **Zoom:** apagar `Agendar_cita_whatsapp_v3` en `whatsapp_cliente existente` y publicar. Luego actualizar el export del
  repo.
- **Revisar los 24 borradores de Outlook del 06/10:**
  - SD0005730495: se le quitó del asunto un "(SD0005721558)" que no correspondía;
  - SD0005716851 dice "sale con el siguiente despliegue" y ya está en producción;
  - SD0005721615: el cierre venía cortado y se completó;
  - SD0005723614: faltaba "Saludos cordiales," y se agregó;
  - textos duplicados: SD0005725025/SD0005722411 y SD0005719886/SD0005716851;
  - SD0005737113 no tiene nombre en el saludo.
- **`guidance.md` de `whatsapp_cliente existente`:** decidir los 2 bloques del 01/09 (aplicar en Zoom o quitar del repo).
- **`WHATSAPP-RECP-*`:** decidir si su `langCode` en-US pasa a español.
- **`VOICE-AGENT-LOGIC-GDL-FLOW`:** estaba en "Depuración" el 15/09; revisar.

### Técnicos

- **Segunda vez:** `es_segunda_vez` solo lo manda la v4 de WhatsApp; falta en los demás agentes de chat.
- **Transferencias:**
  - homologar el mensaje de transferencia y el `triggerDesc` genérico en `chat_agent` y `whatsapp_cliente existente`;
  - replicar `Cambiar_sucursal` en `chat_agent` y `Cliente_Existente`.
- **Tools de Zoom:** revisar las PATCH/PUT con parámetros en Query (`Modify_Appointment`, `Modify_Appointment_8`).
- **db_sojasa:**
  - `DATABASE_URL`/`get_db` da `IM002` en producción;
  - `_find_available_clinica_virtual` no filtra STATUS;
  - SMTP sin timeout ni reintentos;
  - el Job 6 envía en serie.
- **Dashboard:** no refleja citas borradas o reagendadas en SIHOWIN.
- **Hallazgos en `sojasa-zcc`:** ver "Discrepancias conocidas" en `repos/sojasa-zcc.md` ("FALLOOOO", `Encuesta_v2` con
  `mixcoac` fijo, `recording_url` mal mapeado, `info.md` desactualizados).
- **Seguridad** (sin corregir; ver `repos/db_sojasa.md` y `repos/agendamiento-virtual-sojasa.md`):
  - `db_sojasa` imprime en logs el inicio de la URL de BD con credenciales;
  - grabaciones con datos personales versionadas y dentro de la imagen;
  - `DB_ECHO=True`;
  - API de citas y API de campañas sin autenticación;
  - contraseña SMTP escrita en el código del agendador;
  - secretos de Zoom/HubSpot en texto plano en el env de `sojasa-outbound-campaigns`;
  - un token de HubSpot se pegó en un chat el 05/08: confirmar que se rotó.
- **Limpieza:**
  - el clon viejo `sojasa-outbound-campaigns`;
  - un Container App viejo `app-omnichannel-sojasa` en `rg-zva-api-sojasa` (imagen del 24/07); el vigente está en
    `rg-sojasa-prod`.
