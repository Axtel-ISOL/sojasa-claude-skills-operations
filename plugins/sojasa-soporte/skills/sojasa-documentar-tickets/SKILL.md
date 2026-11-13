---
name: sojasa-documentar-tickets
description: Documenta en el Service Manager de Axtel (smportal.axtel.mx, navegador de cmux) los tickets IM y RF de Sojasa ya resueltos; registra Comunicación con Cliente, Log Técnico y Validación y Cierre, pasa el ticket a Resuelto (IM) o Cumplido (RF) con su asistente y lo deja En validación por cliente, tomando los textos de las Notas de la Mac de Martin. Úsala cuando Martin pida "documentar", "resolver en el PM" o "cerrar en el Service Manager" uno o varios IM o RF.
---

# Documentar tickets IM y RF en el Service Manager

El detalle (campos, catálogos, criterio Axtel/Cliente, trampas) está en `references/10-service-manager.md`.
Léelo antes de empezar. Esta receta es el orden de trabajo.

## Reglas

- Solo tickets **asignados a `madelatorre`**. Un ticket a la vez.
- **Martin inicia sesión**; Claude navega en el panel de navegador de cmux que él deja abierto (`cmux browser <surface>`).
- **Nunca escribir texto en un campo con lista o búsqueda**: siempre seleccionar la opción. Verificar el valor antes de Guardar.
- **No equivocarse con los nombres**: contacto del catálogo con el nombre correcto (`Santoyo Nuñez, Eduardo`,
  `Hernandez Nava, Carlos Eduardo`, `Nieto, Alejandro`, `Garcia Martinez, Hector Ivan`).
- **Sin SQL en los textos** (`WHERE`, `INSERT`, `='X'`): el firewall rechaza el guardado y cuelga el cliente.
- Al terminar un ticket, poner **✅ en el título de su nota**. Si algo falla, detenerse y reportar; no improvisar.
- Estados: Resuelto → En validación por cliente. El botón **"Cerrar"** solo cuando Martin lo pida, con el procedimiento
  "Cerrar un ticket" de `references/10-service-manager.md` (fecha de interrupción de la ficha + hora del correo enviado).
- **Antes de abrir un ticket, revisar si ya hay una pestaña suya y activarla.** Dos pestañas del mismo registro lo bloquean.
- **Al terminar con un ticket, cerrar su pestaña** (`sm_cerrar_pestana ID`): las pestañas abiertas saturan el servidor
  y deja de abrir más tickets (regla del 16/10/2026).

## Avance al Cliente (antes de solucionar)

Regla del 15/10/2026: cada ticket que se va a solucionar se documenta **primero** con un "Avance al Cliente"
(Actividades → tipo "Avance al Cliente"):
1. escribir el avance;
2. mostrárselo a Martin;
3. guardarlo solo con su OK, llenando "Próximo comentario" con la fecha del siguiente avance.

Pasos en `references/10-service-manager.md` → "Avance al Cliente (antes de solucionar)".

## Avance al Cliente genérico (tres veces al día)

Rutina del 16/10/2026: al empezar la jornada, a las 16:00 y a las 19:00 (lunes a viernes), todos los tickets de
`madelatorre` en "Diagnosticando" o "Análisis" reciben un "Avance al Cliente" genérico con el texto aprobado
(`scripts/avance_generico.txt`). No se vuelve a pedir OK por el texto; sí se reporta lo guardado.

```bash
export SURF=surface:N   # pestaña del SM en el navegador de cmux
source scripts/sm.sh; source scripts/documentar_im.sh; source scripts/avance_generico.sh
avance_candidatos                                    # solo lectura
AV_DESDE=15:00 AV_OMITIR="IM…" avance_lote "<hoy> 19:00:00" "<siguiente hábil> 19:00" $(avance_candidatos | cut -d'|' -f1)
```

`AV_DESDE` evita repetir si ya hay un avance de hoy desde esa hora; `AV_OMITIR` excluye los tickets que ese día llevan su
propia comunicación. Próximo comentario: la siguiente corrida (16:00 → 19:00 → siguiente día hábil 16:00).
Detalle en `references/10-service-manager.md`, sección "Avance al Cliente genérico".

## Procedimiento

1. **Ubicar el navegador:** `cmux browser surface:N url` hasta encontrar `smportal.axtel.mx`. Confirmar con una
   captura que la cola "Pendiente" (vista Servicios Colaboración) está abierta. Exportar `SURF=surface:N`.
2. **Cargar ayudantes:** `source scripts/sm.sh; source scripts/documentar_im.sh; source scripts/notas.sh`.
3. **Pendientes:** listar las notas `IM… | SD…` sin ✅ (`nota_titulo`). Para cada IM:
   1. `nota_texto IM… | python3 -I scripts/nota_a_archivos.py IM… /tmp/sojasa-cap` → 4 archivos + meta.
      Revisar los avisos `sql_sospechoso` y parafrasear en los `.txt` lo que marque.
   2. **Criterio:** leer "Causa" y "Corrección" del log. Error nuestro corregido → `axtel`. Funcionó como se
      diseñó / alcance nuevo / otro número → `cliente` (con Solución "Rediseño…" si además se construyó algo).
   3. `im_abrir IM…` → verifica IM, `Relacionado: SD…`, estado "Diagnosticando" y la Persona de Contacto.
   4. `im_actividades IM…` → tres actividades guardadas (ver "Registro de Incidente actualizado." tres veces).
   5. IM: `im_resolver IM… axtel|cliente "<Apellido, Nombre>" <tel> <correo> ["<Solución>"]` → asistente completo,
      sin campos vacíos, Siguiente, Guardar. RF: `rf_actividades RF…` en el paso 4 y aquí
      `rf_resolver RF… "<Apellido, Nombre>" <tel> <correo>` (Enviar para aprobación si existe, Cumplido, asistente corto).
   6. `im_validacion` (IM) o `rf_validacion` (RF) → En validación por cliente, Guardar, y el historial del día.
   7. `nota_marcar IM…`.
   Los pasos 4 a 6 tardan 1.5–4 minutos; para varios RF usar `scripts/lote_rf.sh` (editar la tabla RF|contacto|tel|correo)
   en segundo plano y leer la salida.
   **Antes de documentar, comparar la nota con la Descripción del ticket:** una nota puede estar copiada de otro
   ticket (pasó con RF0001611021). Si no coinciden, no documentar y avisar.
4. **Reportar a Martin** por ticket: horas de las tres actividades, criterio aplicado, contacto y cualquier
   desvío (p. ej. un estado intermedio que quedó en el historial).
5. **Cierre:** agregar la fila en `docs/09-historial-y-pendientes.md` si el ticket no estaba.
6. **Cerrar definitivamente (solo si Martin lo pide):** `im_cerrar IM… "<inicio>" "<fin>"`; el fin es la hora de envío del
   correo de respuesta (Outlook, Elementos enviados). Verificar que quede "Cerrado" y anotarlo en el historial.

## Si algo se traba

- Sin "Registro de Incidente actualizado." tras Guardar → `cmux browser $SURF errors list`. Un 403 en
  `detail.do?async=1` es el firewall: `cmux browser $SURF reload`, volver a Actividades y repetir con el texto
  corregido.
- Botón que no reacciona → `cmux browser $SURF focus-webview` y reintentar.
- Ventana de búsqueda que no aparece → esperar (servidor lento) y mirar `popupFrame`; no leer la lista anterior.
- Varias pestañas de incidente abiertas → los ayudantes trabajan sobre el iframe visible; no cerrar pestañas a mano.
