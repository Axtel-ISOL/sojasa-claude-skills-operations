---
name: sojasa-entregables
description: Redacta los cuatro entregables de cierre de un ticket de Sojasa — Correo al cliente, Comunicación con cliente, Log técnico (interno) y Comunicación de Validación y Cierre — con el formato, tono y extensión que pide Martin, más acuses, avances y comentarios de cierre del PM. Úsala cuando Martin pida "los mensajes para el cliente" o cualquiera de esas piezas.
---

# Entregables al cliente

Formato completo, correcciones históricas de Martin y un ejemplo real en `references/04-entregables.md`.

## Las 4 piezas (en este orden)

1. **Correo al cliente**:
   - **Encabezado:** `Para: Nombre — buzón` y
     `Asunto: Respuesta a reporte — <título> (ID <engagement>)`, o "Respuesta a solicitud — …" / "Reporte — …".
   - **Arranque:** "Buen día <nombre>," (solo si la Descripción trae el nombre; si no, "Buen día,") y "Concluimos el análisis del caso que nos reportó. Le comparto el resultado."
   - **Párrafos con etiqueta inicial:** "Lo que ocurrió.", "La causa.", "Corrección aplicada.",
     "Lo que necesitamos de ustedes.", "Recomendación.". Viñetas con `* `.
   - **Cierre:** disculpa opcional, "Quedo al pendiente de cualquier duda.", "Saludos cordiales,".
     Sin firma (la pone la plantilla).
   - **Extensión:** 220–410 palabras.
2. **Comunicación con cliente**: 1–2 párrafos en prosa impersonal ("Se identificó…", "Se ajustó…"), sin encabezados
   ni negritas ni viñetas, 80–170 palabras.
3. **Log técnico (uso interno), siempre breve:**
   - **Contenido:** reporte e IDs, "Cuenta cliente 014537945, Llave de Servicio 1-2RJXWO3", síntoma, causa,
     corrección (componente y desde cuándo en producción), validación y pendientes.
   - **Formato:** texto corrido, media cuartilla, que se pegue limpio en el PM (sin tablas, `#` ni negritas).
   - **Sin código:** sin funciones, rutas, commits ni tests.
   - Solo se amplía si Martin lo pide en ese momento.
4. **Comunicación de Validación y Cierre:**
   - prosa sin encabezados, 120–250 palabras;
   - arranca "Se validó que…";
   - termina **siempre** con "El cambio se encuentra en producción. El caso queda cerrado por nuestra parte."
     Si no hubo cambio que desplegar, solo "El caso queda cerrado por nuestra parte."

## Reglas

- **Solo el folio SD al cliente**: nunca RF ni IM.
- **Trato de usted y "nosotros" para las acciones**; sin primera persona del asistente ni notas de la conversación.
- **Nada de jerga técnica en lo que ve el cliente**:
  - se dice "el asistente virtual", "el sistema de agendamiento", "la página de ingreso", "SIHOWIN";
  - nunca "sistema de cotización".
- **Hechos con fecha, hora de México, sucursal y canal.** Si la causa es del paciente o de la clínica, se explica sin
  culpar y se pide la acción concreta (p. ej. marcar la asistencia, unificar el teléfono).
- **Acuse o avance** ("como si ya estuviéramos revisando"):
  - el avance va en máximo 3 renglones con los campos del PM;
  - los Comentarios de Cierre son muy cortos (los ve el cliente).
- **Avance al Cliente (Service Manager):** se escribe antes de solucionar cada ticket, con el formato de
  `references/04-entregables.md` ("*** Situación actual ***", "*** Próximos pasos ***", fechas de solución y del
  siguiente avance, y el nombre y correo del contacto de la descripción). Martin lo revisa antes de guardar.
