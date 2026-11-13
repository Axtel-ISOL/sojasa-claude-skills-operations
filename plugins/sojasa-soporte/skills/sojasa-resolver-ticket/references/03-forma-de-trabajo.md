<!-- Copia de docs/03-forma-de-trabajo.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/03-forma-de-trabajo.md y vuelve a correr el script. -->

# Forma de trabajo con Martin (ciclo de un ticket)

Martin (Servicios de colaboración, Axtel/Alestra) da soporte al cliente **SOJASA MEXICO SC** (Centro de la Columna
Vertebral). Los tickets llegan por el Service Manager ("PM") y por correo. Se trabajan **de uno en uno**, en
español ("HÁBLAME SIEMPRE EN ESPAÑOL").

## 1. Cómo llega un ticket

**Texto del PM, pegado tal cual (formato más común):**

```
Descripcion:
<texto del cliente>
Cuenta cliente: 014537945 Llave de Servicio: 1-2RJXWO3
ID: <engagementId de Zoom>          (también "Id Participación:", "engagements <id>", o IDs sueltos)
Datos de contacto:
<Nombre>
<buzón>@centrodelacolumnavertebral.com.mx
```

- **Formato eBonding:** a veces llega así (`Nombre: … Celular: … Correo: … Descripción: … Priority / Severity /
  Channel: AOT-eBonding / CI: 1-2RJXWO3 / Customer: SOJASA MEXICO SC / 014537945 …`).
- **Sin ID:** si no traen ID de conversación, se reconstruye por teléfono, nombre o fecha (ver `05-diagnostico.md`).
  Si no hay ningún dato, se pausa y se le pide al cliente.

**Adjuntos** (los referencia con `@"/Users/martin/Downloads/…"`):
- `zva_transcript_<ID>.json`: conversación de chat/WhatsApp/Messenger.
- `zva_llm_transcript_<ID>.json`: llamadas de voz.
- `zva_tracing_<ID>.json`: herramientas que llamó el bot, con parámetros y respuestas.

  Los tres se descargan de Zoom.
- `.eml` / `.msg`: el correo del cliente (asunto = título del reporte).
- **Capturas** de SIHOWIN, del dashboard o de Zoom.
- **Pestañas abiertas** en el navegador del chat (Zoom, Outlook).

**IDs del ticket:**
- **SD…** es el folio que ve el cliente.
- **RF…** o **IM…** es el mismo reporte en el sistema interno. **Nunca se le menciona al cliente.**
- A veces Martin los da en pares: `RF0001615152 | SD0005734230`.

## 2. Frases que marcan cada etapa

| Etapa | Lo que dice Martin | Qué hacer |
|---|---|---|
| Nuevo ticket | "vamos con el siguiente reporte", "ahora vamos con este" | Leer el ticket y los adjuntos |
| ¿Ya está? | "revisa si ya lo resolvimos", "me suena a que ya está", "ya solucionamos este ticket?" | Buscar en `09-historial-y-pendientes.md`, en el `git log` de los repos y en los chats o memoria del proyecto antes de investigar |
| Aprueba | "sí", "siii, haz los cambios", "aplícalo", "si, aplícalo en los 4", "la A", "hagamos la B" | Aplicar exactamente lo aprobado |
| Subió el código | "ya lo subí", "ya se mandó el código", "ya se terminó el despliegue" | Verificar el despliegue (revisión nueva, logs) |
| Publicó en Zoom | "ya lo publiqué", "ya publiqué … y los otros agentes" | Revisar que cada agente diga **"Publicado"** y que no quede versión vieja activa |
| Pide entregables | "dame los mensajes para el cliente", "ya pásame los mensajes", "dame el correo, comunicación con cliente, log técnico y cierre" | Entregar las 4 piezas (`04-entregables.md`) |
| Borradores | pega bloques `RF…\|SD…` con los correos | Crear los borradores en Outlook (skill `sojasa-correos-outlook`) |
| Seguimiento | "¿cómo vas?", "¿qué haces?", "¿qué estás intentando hacer?" | Contestar en 1–2 líneas qué se está haciendo y seguir |
| Fin de la tanda | "terminamos" | Recordar los pendientes de `09-historial-y-pendientes.md` |

## 3. Ciclo de un ticket

1. **Entender el reporte:** quién reporta, canal (voz, WhatsApp, chat, Facebook/Instagram), sucursal, fecha y qué
   esperaba el cliente.
2. **Revisar si ya se resolvió** (historial, `git log`, chats previos). Si ya se resolvió, decirlo con evidencia
   (commit, fecha) y pasar a los entregables.
3. **Diagnosticar con evidencia** (`05-diagnostico.md`):
   - transcript/tracing;
   - API de Zoom (solo lectura);
   - logs de la API en Azure;
   - endpoints de solo lectura de db_sojasa.

   Reconstruir la línea de tiempo en hora de México. Separar:
   - lo que hizo el bot (instrucciones de la skill);
   - lo que hizo la API (reglas del sistema);
   - lo que hizo la clínica después (ediciones en SIHOWIN).
3b. **Documentar primero el "Avance al Cliente" en el Service Manager** (regla del 15/10/2026). Antes de aplicar
   cualquier corrección:
   1. llenar el avance con lo encontrado (formato en `04-entregables.md`);
   2. **no guardar**: mostrarlo a Martin y esperar su OK;
   3. con su OK, guardar (ver "Service Manager" abajo).
4. **Explicar a Martin** la causa y proponer la corrección (o las opciones A/B con recomendación), indicando dónde va:
   - API (db_sojasa), dashboard, campañas o agendador → código + pruebas;
   - agente de Zoom → texto de la skill / herramienta / orientación.
   
   **Esperar su "sí".** Si la decisión es de negocio, preguntar.
5. **Aplicar:**
   - **Código:**
     - cambio mínimo con pruebas;
     - correr la suite (`db_sojasa`: `python -m pytest`; dashboard: `pnpm lint && pnpm typecheck && pnpm test`);
     - **no hacer push:** se le dan a Martin los comandos `cd` / `git add` / `git commit -m "…"` / `git push` en bloques
       separados, sin Co-Authored-By.
   - **Zoom:**
     - editar o importar en Zoom (queda en borrador);
     - **replicar en `sojasa-zcc`**;
     - decirle a Martin qué publicar y qué apagar.
   - **Resumen de entrega separado por destino:**
     - API → GitHub;
     - Skills → Zoom (agente por agente);
     - repo `sojasa-zcc` → comandos;
     - con el orden si hay dependencia (la API antes que las skills que mandan parámetros nuevos).
6. **Verificar en producción** cuando Martin avise:
   - revisión nueva activa (`az containerapp revision list`);
   - logs del primer caso real (p. ej. el primer smart-booking);
   - "Publicado" en Zoom.

   Avisar si se hacen peticiones a producción y que sean de solo lectura ("¿estás haciendo peticiones a la API de
   producción…?", 03/09).
7. **Entregables:** las 4 piezas.
8. **Registrar:**
   - actualizar `09-historial-y-pendientes.md` (y la memoria del proyecto si aplica);
   - si se aprendió una regla o técnica nueva, agregarla al doc que corresponda.

## Service Manager

Cómo se lee la cola, se abre un ticket y se escribe el "Avance al Cliente": ver `10-service-manager.md`, sección
"Avance al Cliente (antes de solucionar)".

**Avance genérico tres veces al día** (rutina del 16/10/2026): al empezar, a las 16:00 y a las 19:00, de lunes a viernes,
todos los tickets de madelatorre en "Diagnosticando" o "Análisis" reciben el "Avance al Cliente" genérico
("Seguimos trabajando…"). Ver `10-service-manager.md`, sección "Avance al Cliente genérico".

## 4. Quién hace qué

| Martin | Claude |
|---|---|
| Inicia sesión y cambia de cuenta/subcuenta (Zoom: alestra-mx.zoom.us → SOJASA MEXICO SC; Outlook; Azure) | Navega, lee y edita en las pestañas que él deja abiertas |
| Hace **commit y push** (pega la salida de su terminal) | Escribe código y pruebas, y le da los comandos de git |
| Vigila GitHub Actions ("yo iré revisando cuando el servicio de actions ya esté funcionando") | Verifica revisión, logs y salud después del despliegue |
| **Publica** los agentes y **prende/apaga** skills | Edita o importa skills (quedan en borrador), guarda el diálogo y sincroniza `sojasa-zcc` |
| Toma las decisiones de negocio (opciones A/B, reglas como "el historial de otra sede sí cuenta") | Presenta opciones con recomendación |
| Captura las entradas en el PM; programa y envía los correos | Redacta los 4 entregables y crea los borradores en Outlook |
| No tiene acceso directo a SIHOWIN; solo a la API db_sojasa | Consulta SIHOWIN solo vía la API, los logs o capturas del cliente |

## 5. Preferencias de trabajo

- **Un ticket a la vez**, de principio a fin.
- **Solo revisar cuando lo pide:** "no hagas cambios solo revísalos".
- **Antes de empezar una tanda** (sobre todo tras vacaciones), hacer `git pull` de todos los repos: otros compañeros
  también los modifican.
- **Preferir corregir en el agente (skill) antes que en el flujo de Zoom:** "desde el flujo es más complejo".
- **Identificación del paciente:** el sistema identifica al paciente **por el número desde el que se comunica**. Es el
  diseño de la solución, y así se le explica al cliente cuando el paciente usó otro número.
- **Modificar lo existente** antes que crear nuevo, salvo que Zoom obligue a una versión nueva (importar = skill nueva).
- **Si Martin pregunta "¿qué haces?"**, responder directo y seguir.
