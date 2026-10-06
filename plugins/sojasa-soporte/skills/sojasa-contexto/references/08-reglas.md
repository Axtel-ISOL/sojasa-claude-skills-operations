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
