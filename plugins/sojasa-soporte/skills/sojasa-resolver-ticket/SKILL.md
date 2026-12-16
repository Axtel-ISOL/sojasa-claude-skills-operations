---
name: sojasa-resolver-ticket
description: Flujo completo para atender un reporte o ticket de Sojasa (Centro de la Columna Vertebral) — leer el ticket y sus adjuntos de Zoom, revisar si ya se resolvió, diagnosticar, proponer y aplicar la corrección, coordinar con Martin la subida a GitHub y la publicación en Zoom, verificar y entregar los mensajes al cliente. Úsala cuando Martin diga "vamos con el siguiente reporte" o pegue un ticket (Descripción, Cuenta cliente 014537945, ID de engagement, Datos de contacto).
---

# Resolver un ticket de Sojasa

Detalle en `references/03-forma-de-trabajo.md`; reglas en `references/08-reglas.md`; tickets anteriores y pendientes
en `references/09-historial-y-pendientes.md`. Skills relacionadas:
- `sojasa-contexto`;
- `sojasa-diagnostico`;
- `sojasa-zoom-ai-studio`;
- `sojasa-despliegue`;
- `sojasa-entregables`;
- `sojasa-correos-outlook`.

## Pasos

1. **Leer el ticket.**
   - Quién reporta, canal, sucursal, fecha, ID de engagement (22 caracteres) y folio SD (cliente) o RF/IM (internos).
   - Leer los adjuntos: `zva_transcript_*.json`, `zva_llm_transcript_*.json` (voz), `zva_tracing_*.json`, `.eml`,
     capturas.
   - Si no hay ningún ID ni dato del paciente, decirlo. Se puede pausar y pedir el ID al cliente.
2. **¿Ya se resolvió?** Antes de investigar, buscar:
   - en `references/09-historial-y-pendientes.md`;
   - en el `git log` de los repos (`git -C ~/Developer/axtel/axte-v2/<repo> log --oneline -30`);
   - en la memoria y los chats previos del proyecto.

   Si ya está, responder con la evidencia (commit, fecha, qué cambió). Ir a entregables si Martin lo pide.
3. **Diagnosticar** con la skill `sojasa-diagnostico`.
   - Línea de tiempo en hora de México.
   - Qué dijo el bot, qué mandó a la API, qué respondió la API, qué quedó en SIHOWIN y qué editó la clínica después.
   - Causa raíz en una frase.
3b. **Avance al Cliente primero** (regla del 15/10/2026). Antes de aplicar la solución:
   1. llenar en el Service Manager el "Avance al Cliente" con lo diagnosticado (formato en la skill
      `sojasa-entregables`; pasos del Service Manager en la skill `documentar-tickets-sm` del plugin
      `axtel-service-manager`, perfil `sojasa`);
   2. **no guardar**: mostrar el texto a Martin y esperar su OK;
   3. con su OK, guardar llenando "Próximo comentario" con la fecha del siguiente avance.
4. **Proponer.** Explicar la causa y la corrección (u opciones A/B con recomendación) y dónde va:
   - código (repo) o skill de Zoom (agente);
   - si es regla de negocio, preguntar.

   **Esperar el "sí"** de Martin.
5. **Aplicar:**
   - **Código:**
     - cambio mínimo y pruebas nuevas con el caso real en el docstring;
     - correr la suite;
     - **no hacer push:** dar a Martin los comandos `cd` / `git add <rutas>` / `git commit -m "fix: … (<ID>)"` /
       `git push origin <rama>` en bloques separados, sin Co-Authored-By.
   - **Zoom:** editar o importar (queda en borrador), replicar en `sojasa-zcc` y decir qué publicar y qué apagar
     (skill `sojasa-zoom-ai-studio`).
   - **Resumen separado por destino** y con orden (la API antes que las skills que la usan).
6. **Verificar** cuando Martin diga "ya lo subí" / "ya lo publiqué":
   - revisión nueva activa y primer caso real en los logs;
   - "Publicado" en cada agente;
   - versión vieja apagada.

   Avisar cualquier pendiente (p. ej. "la v3 sigue activa").
7. **Entregables** cuando Martin pida "los mensajes para el cliente": las 4 piezas de la skill `sojasa-entregables`.
   Si después pega los correos con `RF…|SD…`, usar `sojasa-correos-outlook`.
8. **Registrar:** en el kit (`~/Developer/axtel/axte-v2/sojasa-claude-skills/`):
   - agregar el ticket a `docs/09-historial-y-pendientes.md` (SD, engagement, causa, corrección, estado);
   - si salió una regla o técnica nueva, agregarla al doc que corresponda;
   - correr el script `sincronizar_referencias.sh` de la carpeta `scripts` del kit.
   
   Si el kit no está en esta máquina, avisar a Martin qué hay que agregar.

## Al cerrar la tanda

Cuando Martin diga **"terminamos"**, recordarle los pendientes de `references/09-historial-y-pendientes.md`. Por
ejemplo, pedir el ID de conversación de SD0005736617.
