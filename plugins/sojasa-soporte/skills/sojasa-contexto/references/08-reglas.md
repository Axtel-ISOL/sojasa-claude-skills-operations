<!-- Copia de docs/08-reglas.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/08-reglas.md y vuelve a correr el script. -->

# Reglas de trabajo del proyecto Sojasa

Reglas acordadas con Martin. Aplican a cualquier agente o persona que trabaje en el proyecto.
Las de "Nunca" no se rompen aunque parezca útil para diagnosticar.

## Nunca

| # | Regla | Por qué |
|---|---|---|
| 1 | **No ejecutar campañas** del servicio `sojasa-outbound-campaigns` (prohibido sin autorización explícita de Martin en el momento):<br>• `POST /run-job`<br>• `POST /contact-list/clear` (aun en dry-run)<br>• `python jobs/job_*.py` (aun `--dry-run`)<br>• nada que suba contactos a Zoom o mande WhatsApp/correo a pacientes. | Subir contactos hace que Zoom empiece a llamar a pacientes reales: es irreversible. |
| 2 | **No usar "Depurar"** en las herramientas de Zoom AI Studio. | Ejecuta la llamada real: en agendado crea citas en SIHOWIN. |
| 3 | **No prender/apagar skills ni publicar agentes** en Zoom. Lo hace Martin. No buscar rodeos si el clasificador de permisos lo bloquea. | Es un despliegue a producción del bot que atiende pacientes. |
| 4 | **No enviar correos.** Se dejan como borradores en Outlook; Martin programa el envío. | Él revisa y decide cuándo sale cada respuesta. |
| 5 | **Al cliente solo el ID SD…** Los IDs **RF…** e **IM…** son internos (Service Manager de Axtel) y nunca aparecen en correos ni comunicaciones al cliente. | El cliente solo conoce su folio SD. |
| 6 | **Sin `Co-Authored-By` ni atribución a Claude** en commits o PRs. | Los commits los firma Martin ante el cliente y ante Axtel-ISOL. |
| 7 | **No trabajar en el clon viejo** `~/Developer/axtel/axte-v2/sojasa-outbound-campaigns` (sin `-nuevo`). | Es un clon atrasado del mismo remoto; el 25/08/2026 casi se sube código obsoleto. |
| 8 | **No iniciar sesión ni escribir contraseñas.** Martin inicia sesión en Zoom, Outlook, Azure, GitHub. | Seguridad. |
| 9 | **No imprimir secretos** (client secrets, tokens, connection strings). Se leen a variables sin mostrarlos; en documentos solo nombres. | Seguridad. |
| 10 | **No poner datos de pacientes en documentación interna** ni en este kit (nombres, teléfonos). En los correos al cliente sí se usan, porque son de su operación. | Privacidad. |
| 11 | **No hacer push ni subir nada a GitHub.** "No subas nada yo lo hago" (06/08); "solo no subas cambios a github eso me toca a mi" (28/08). Se le dan los comandos. | Martin firma y controla lo que sale a producción. |
| 12 | **No hacer cambios cuando solo pidió revisar** ("ojo no hagas cambios solo revísalos", 21/08). | Él decide qué se aplica. |
| 13 | **No hacer peticiones que escriban en producción para "probar"** (smart-booking, cancelar, confirmar, `scripts/validate_smart_booking.py`, tests `live`). Para verificar, solo endpoints de lectura y logs, y avisar que se están consultando. | Crean o modifican citas reales de pacientes. |

## Siempre

0. **Hablar en español** ("HÁBLAME SIEMPRE EN ESPAÑOL", 06/08) y trabajar **un ticket a la vez**.
0b. **Antes de solucionar un ticket, dejar el "Avance al Cliente" en el Service Manager** con lo diagnosticado
   (regla del 15/10/2026). Se muestra a Martin y se guarda solo con su OK. Formato en `04-entregables.md`.
0c. **Tres veces al día (al empezar, 16:00 y 19:00, de lunes a viernes) dejar el "Avance al Cliente" genérico** en todos
   los tickets de madelatorre en "Diagnosticando" o "Análisis" (rutina del 16/10/2026; texto aprobado por Martin, no se
   vuelve a consultar). Detalle y script en `10-service-manager.md`.
0d. **En el Service Manager, cerrar la pestaña de cada ticket al terminar con él** (16/10/2026): las pestañas abiertas
   saturan el servidor y después no deja abrir más tickets. `sm_cerrar_pestana ID`.
0e. **Al documentar la solución de un IM, cambiar el estado en la misma pasada** (regla de Martin, 19/10/2026):
   Resuelto → asistente → **"En validación por cliente"**. Del lado del cliente un IM queda siempre en "En validación
   por cliente" (no se deja en Diagnosticando ni en "Pendiente por Cliente"); un RF queda Cumplido → En validación por
   cliente. Comprobar el estado en la cola y cerrar la pestaña. Receta en `10-service-manager.md`.
0f. **Sin pruebas reales** (Martin, 19/10/2026): no abrir chats ni llamadas de prueba que lleguen a una recepción, ni
   agendar/cancelar "para probar". La verificación se hace leyendo el flujo o el agente publicado, los logs y los
   transcripts de conversaciones reales posteriores. Al cliente se le dice que la validación es con sus próximas
   conversaciones.
0g. **Plantillas de WhatsApp (Meta/Zoom): avisar a Martin antes de trabajarlas** (20/10/2026). Cuando un reporte
   trate de las plantillas de mensajes de WhatsApp (contenido, aprobación, categorías, envíos masivos con plantilla),
   decirlo en cuanto se detecte: ese tema se atiende con apoyo de César, no se diagnostica ni se promete solución por
   nuestra cuenta.
0h. **Saludo del correo solo con el nombre que viene en la Descripción del ticket** (Martin, 21/10/2026). Si la
   Descripción no trae nombre, el saludo es genérico: "Buen día,". No tomar el nombre del registro de la mesa de
   servicio ("Datos del contacto del cliente") ni de otro campo: el 19/10 el correo de SD0005762288 saludó a "Pamela",
   que estaba en ese registro y no recibió el correo.
1. **Revisar si el ticket ya se resolvió** antes de investigar desde cero:
   - `09-historial-y-pendientes.md`;
   - `git log` de los repos;
   - memoria y conversaciones previas del proyecto.

   Martin suele preguntar "revisa si ya lo resolvimos".
2. **Diagnosticar con evidencia:**
   - el transcript/tracing del engagement, los logs de la API y la base (solo lectura);
   - citar fecha, hora (CDMX) y el dato exacto.
3. **Proponer la corrección y esperar el "sí"** de Martin antes de cambiar código o skills de producción.
4. **Sincronizar Zoom ↔ repo `sojasa-zcc` en el mismo turno.** Todo cambio hecho en Zoom se replica en el JSON del
   repo y viceversa.
5. **Entregar separado por destino:**
   - "API — subir a GitHub" (archivos y comandos);
   - "Skills — importar/publicar en Zoom" (por agente);
   - "Dashboard", "Campañas", según aplique;
   - con el **orden**: la API primero si las skills mandan parámetros nuevos.
6. **Dar los comandos de git a Martin** (él hace commit y push):
   - mensaje en español, estilo `fix: <qué se corrige> (<ID engagement o SD>)`;
   - sin atribución.
7. **Verificar en producción** después del despliegue:
   - revisión activa del Container App;
   - logs del primer agendado o petición real;
   - "Publicado" en Zoom.
8. **Horas:** los logs de Azure y los reportes de Zoom están en UTC. CDMX = UTC−6 (sin horario de verano desde 2022).
   En los textos al cliente, siempre hora de México.
9. **Al cerrar la tanda**, cuando Martin diga "terminamos", recordar los pendientes de `09-historial-y-pendientes.md`.
   Ejemplo: pedir el ID de conversación del reporte SD0005736617.
