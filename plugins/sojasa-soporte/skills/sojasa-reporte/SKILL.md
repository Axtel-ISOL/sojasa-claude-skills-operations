---
name: sojasa-reporte
description: Dada la fecha de un reporte de Sojasa, baja de la API de Zoom todas las llamadas y chats del bot de ese día, los cruza con los logs de la API de citas y entrega la estadística del día (volumen por sede, canal y agente; resueltas, transferidas y abandonadas; intentos de agendado y citas creadas; errores) y el porcentaje que representan los casos reportados, con un criterio para clasificar cada reporte como error nuestro, comportamiento esperado, fuera de alcance o error del cliente. Acepta una fecha (YYYY-MM-DD o DD/MM/YYYY), "ayer" u "hoy", y opcionalmente IDs de conversación. Úsala cuando Martin diga "/sojasa-reporte ayer", "revisa las conversaciones de ayer", "el día X nos reportaron…", "cuántas llamadas hubo ese día", "qué porcentaje de fallo tuvimos" o "¿esto es un error o es lo esperado?".
---

# /sojasa-reporte: un día del bot en cifras

Invocación: `/sojasa-soporte:sojasa-reporte ayer`, `/sojasa-soporte:sojasa-reporte 2026-09-08 <ID> <ID>`.
El primer argumento es la fecha (o `ayer`/`hoy`); los demás, IDs de conversación reportados.

Responde tres preguntas sobre una fecha: **cuánto** atendió el bot, **cómo le fue** y **qué peso tiene** lo que
reportó el cliente. Todo es solo lectura. Las horas se manejan en hora de México (Zoom y Azure están en UTC).

## Qué necesita

- `.env` del dashboard con `ZOOM_CC_*` (app S2S "Sistema ALESTRA"); `az` con sesión para los logs de Azure.
- La fecha del reporte y, si se tienen, los IDs de conversación (engagement) reportados. Si no hay ID, se busca con
  `zoom-transcript-search` (por teléfono, nombre o texto) o con la receta de `sojasa-diagnostico`.

## Pasos

1. **Revisar el historial** (`sojasa-resolver-ticket`, `09-historial-y-pendientes.md`): quizá ese día o ese
   engagement ya se analizó.
2. **Correr la estadística:**
   ```bash
   python3 scripts/dia_en_cifras.py ayer --json /tmp/dia-ayer.json
   python3 scripts/dia_en_cifras.py 2026-09-08 --engagement <ID1> --engagement <ID2> --json /tmp/dia-2026-09-08.json
   ```
   Imprime el resumen en Markdown y guarda el detalle (todos los engagements del día con sede, agente, canal,
   desenlace, herramientas). `--sin-azure` omite los logs si solo se quiere el volumen.
3. **Leer las conversaciones reportadas** (transcript y, si lo bajó Martin, el tracing) y reconstruir qué pasó con
   `sojasa-diagnostico`: qué pidió el paciente, qué dijo el bot, qué mandó a la API y qué quedó en SIHOWIN.
4. **Clasificar cada reporte** con la tabla de abajo y **calcular las tasas**.
5. **Entregar** en el formato de `sojasa-entregables` cuando sea para el cliente, o como resumen interno.

## Cómo clasificar un reporte

| Clase | Qué significa | Ejemplos reales (ver historial) |
|---|---|---|
| **Error nuestro** | El bot, la API, el dashboard o las campañas hicieron algo distinto a lo diseñado, y lo corregimos | El bot dijo "quedó agendado" sin llamar a la herramienta (#22, #26); promo pedida después de agendar que se perdía (#39); parámetros en Query que Zoom descartaba (#27); cita duplicada por dos solicitudes simultáneas (#46) |
| **Comportamiento esperado (diseño)** | El sistema hizo lo que está definido; el cliente esperaba otra cosa. Se explica y, si aplica, se pide una acción al cliente | Paciente con otro teléfono no reconocido (#21, #31, #42, #54); asistencia sin marcar que convierte una 2a vez en 1a (#30, #38); promociones solo si el paciente las menciona |
| **Fuera de alcance** | Lo pedido no existe en la solución contratada; es una mejora o un requerimiento nuevo | Cambio de sucursal antes del 04/10 (#44); bot en el número de recepción (#29); engagement visible en el dashboard (#34) |
| **Error del cliente / dato de entrada** | El dato lo capturó mal el paciente o la clínica | Teléfono tecleado con un dígito distinto (#54); médicos sin correo en SIHOWIN (#41) |
| **No reproducible / sin evidencia** | No hay ID, el transcript no muestra lo reportado o faltan datos | #3, #14, #37 |

Reglas de negocio que deciden la mayoría de los casos: `sojasa-contexto` → "Reglas de negocio que más salen en
tickets" (1a vs 2a vez, paciente = teléfono, promociones, médicos sin correo, tratamiento → humano).

## Las tasas y cómo leerlas

- **Tasa de fallo reportado** = casos reportados del día ÷ conversaciones del día. Es la que pide Martin. Conviene
  darla también **sobre intentos de agendado** (conversaciones donde se llamó a una herramienta `Schedule_*`), porque
  un reporte de "agendó mal" solo puede ocurrir en esas.
- **Tasa de fallo confirmado** = solo los reportes clasificados como *error nuestro* ÷ conversaciones (o intentos).
- **Contención** = conversaciones con desenlace `Containment` (el bot resolvió sin humano). `Escalation` es
  transferencia a humano, que en voz es parte del diseño (tratamientos, promociones especiales, 3a visita).
  `nonEngagedDropOff` es abandono sin interacción; en chat suele ser gente que abre y no escribe.
- Señales de problemas en el día aunque nadie los reporte: `errores_agendado`, `tracebacks` y `http_5xx` en la API;
  `whatsapp_error`; `guardrails_disparados`; `discrepancias_1a_2a` altas.
- **Citas creadas vs intentos**: la diferencia son "sin disponibilidad", abandonos a medio camino y envíos a humano.

Ejemplo de redacción: "El 8 de septiembre el bot atendió 182 conversaciones (128 llamadas y 54 chats); en 61 hubo
intento de agendar y se crearon 38 citas. Se reportaron 2 casos: uno es error nuestro (…), el otro es comportamiento
esperado (…). Tasa de fallo reportado: 1.1% de las conversaciones y 3.3% de los intentos de agendado; fallo
confirmado: 0.5% y 1.6%."

## Trampas

- **Chats de hoy no aparecen:** Zoom cierra cada chat 24 h después de iniciar; analizar un día a partir del siguiente.
- **Sede de las llamadas:** sale de la grabación (`flow_name`); si la grabación ya se borró (~30 días) la llamada
  cuenta pero queda "sin grabación". El reporte de engagements dura más (el 08/09 seguía disponible el 12/10).
- **Un engagement de chat puede durar 24 h** (`duration` 86 400 s); por eso la duración promedio de chat no es
  comparable con la de voz.
- **Salientes:** el flujo `SOJASA OUTBOUND - MTY` son llamadas que hace el bot (campaña de HubSpot); se cuentan
  aparte como "voz saliente".
- **Nunca** meter nombres o teléfonos completos de pacientes en el kit; el script solo guarda los últimos 4 dígitos.
