---
name: documentar-tickets-sm
description: Documenta en el Service Manager de Axtel (smportal.axtel.mx, navegador de cmux) tickets IM, RF y PM de cualquier proyecto o cliente. Registra Comunicación con Cliente, Log Técnico y Validación y Cierre; pasa el ticket a Resuelto (IM) o Cumplido (RF) con su asistente y lo deja En validación por cliente. También deja los Avance al Cliente (de diagnóstico y genérico) y hace el cierre definitivo. Usa un perfil por proyecto (trayectoria, elementos, contactos del catálogo) y la configuración de cada persona (usuario del SM, de dónde salen los textos). Úsala cuando pidan "documentar", "resolver en el SM/PM", "cerrar en el Service Manager" o "poner el avance" de uno o varios tickets.
---

# Documentar tickets en el Service Manager (cualquier proyecto)

La guía completa está en `references/10-service-manager.md`: campos, catálogos, criterio Axtel/Cliente y trampas.
Léela antes de empezar. Esta receta es el orden de trabajo.

## 0. Configuración: una vez por persona y una vez por proyecto

Lo que cambia entre personas y proyectos no está en los scripts:

| Qué | Archivo | Contiene |
|---|---|---|
| **Usuario** (cada persona) | `~/.config/documentar-sm/usuario.env` (molde `perfiles/usuario.ejemplo.env`) | Usuario del SM, proyecto por defecto y fuente de los textos: Notas de la Mac o una carpeta de archivos |
| **Proyecto** (cada cliente) | `perfiles/<proyecto>.env` de esta skill, compartido en el kit, o `~/.config/documentar-sm/perfiles/<proyecto>.env`, solo tuyo (molde `perfiles/plantilla.env`) | Patrón del cliente en el Título, trayectoria y elementos del asistente, causa raíz y contactos del catálogo con correo y teléfono |

```bash
cd <esta skill>/scripts
source ./config.sh && sm_config        # muestra qué se cargó y qué falta
sm_perfiles                             # perfiles disponibles (incluido: sojasa)
```

Si falta algo:
1. Pregúntale a la persona los datos.
2. Crea el archivo a partir del molde.
3. Muéstraselo antes de usarlo.

Los valores del catálogo se copian **exactos** del SM: trayectoria, elemento y fichas de contacto. Si no se conocen,
se abre la ventana de búsqueda del asistente y se leen sin guardar nada. **No inventarlos.**

Si el proyecto tiene su propia skill de contexto (p. ej. `sojasa-contexto`), léela también: sus reglas mandan.

## Reglas

- **Usuario y tickets:**
  - solo tickets **asignados a tu usuario** (`SM_USUARIO`);
  - un ticket a la vez.
- **Sesión:** la persona inicia sesión en el SM. Claude navega en el panel de navegador de cmux que ella deja abierto
  (`cmux browser <surface>`). Nunca escribir contraseñas.
- **Campos con lista o búsqueda:**
  - nunca escribir texto en ellos; siempre seleccionar la opción;
  - verificar el valor antes de Guardar.
- **Contacto:** siempre la ficha **exacta** del catálogo que trae el perfil (`perfil_contacto <correo|apellido>`). El
  catálogo tiene variantes mal escritas.
- **Varios proyectos:** si la cola mezcla clientes, cargar el perfil de cada ticket antes de resolverlo
  (`sm_cargar_perfil <proyecto>`). Si `im_abrir` muestra «AVISO: el Título … no coincide con el perfil», detenerse.
- **Sin SQL en los textos** (`WHERE`, `INSERT`, `='X'`): el firewall rechaza el guardado y cuelga el cliente.
- **Al cliente solo el folio SD.** Los IM, RF y PM son internos.
- **Al terminar:**
  - marcar el texto del ticket con ✅ (`ticket_marcar ID`);
  - si algo falla, detenerse y reportar; no improvisar.
- **Estados:**
  - IM: Resuelto → En validación por cliente;
  - RF: Cumplido → En validación por cliente;
  - **"Cerrar"** solo cuando la persona lo pida (procedimiento "Cerrar un ticket" de la guía).
- **Pestañas:**
  - antes de abrir un ticket, revisar si ya hay una pestaña suya y activarla: dos pestañas del mismo registro lo
    bloquean;
  - al terminar con un ticket, cerrar su pestaña (`sm_cerrar_pestana ID`): las pestañas abiertas saturan el servidor.

## De dónde salen los textos

Una nota de la Mac o un archivo por ticket, según `SM_FUENTE`, con este formato:

```
IM0000000000 | SD0000000000
1. Correo al cliente
Para: Nombre Apellido — correo@cliente.com
…
2. Comunicación con cliente
…
3. Log técnico
…
4. Comunicación de Validación y Cierre
…
```

- No usar listas numeradas del 1 al 4 dentro de las secciones: el separador las confundiría con encabezados.
- La sección 1 no se pega en el SM; su línea "Para:" da el contacto.

## Avance al Cliente (antes de solucionar)

Cada ticket que se va a solucionar se documenta **primero** con un "Avance al Cliente" (Actividades → tipo
"Avance al Cliente"):
1. escribir el avance con el formato de la guía;
2. mostrárselo a la persona;
3. guardarlo solo con su OK, llenando "Próximo comentario" con la fecha del siguiente avance.

## Avance al Cliente genérico (rutina diaria)

A todos los tickets de tu usuario en "Diagnosticando" (IM) o "Análisis" (RF) se les deja el texto de
`scripts/avance_generico.txt` (o `SM_AVANCE_PLANTILLA`). La frecuencia la acuerda cada proyecto; en Sojasa es al
empezar, a las 16:00 y a las 19:00. Se reporta lo guardado.

```bash
export SURF=surface:N   # pestaña del SM en el navegador de cmux
source ./config.sh; source ./sm.sh; source ./documentar_im.sh; source ./avance_generico.sh
avance_candidatos                                    # solo lectura
AV_DESDE=15:00 AV_OMITIR="IM…" avance_lote "<hoy> 19:00:00" "<siguiente hábil> 19:00" $(avance_candidatos | cut -d'|' -f1)
```

Si tu vista de la cola tiene otras columnas, ajusta `SM_COL_ESTADO`, `SM_COL_ASIGNADO` y `SM_COL_DESC`.

## Procedimiento (ticket resuelto)

1. **Ubicar el navegador:**
   - `cmux browser surface:N url` hasta encontrar `smportal.axtel.mx`;
   - confirmar con una captura que la cola "Pendiente" está abierta;
   - exportar `SURF=surface:N`.
2. **Cargar ayudantes:**
   ```bash
   source ./config.sh; source ./sm.sh; source ./documentar_im.sh
   ```
3. **Pendientes:** `ticket_pendientes` lista los textos sin ✅. Para cada ticket:
   1. `ticket_texto ID | python3 -I nota_a_archivos.py ID "$CAP"` → 4 archivos + meta. Revisar `faltan`, `avisos` y
      `sql_sospechoso`, y parafrasear en los `.txt` lo que marque.
   2. **Comparar el texto con la Descripción del ticket.** Un texto puede venir copiado de otro ticket. Si no
      coinciden, no documentar y avisar.
   3. **Criterio** (solo IM): leer "Causa" y "Corrección" del log.
      - `axtel`: error nuestro, ya corregido.
      - `cliente`: funcionó como se diseñó, es alcance nuevo o la causa está del lado del cliente. Con Solución
        "Rediseño…" si además se construyó algo.

      Detalle y ejemplos en la guía y en el perfil.
   4. **Contacto:** `perfil_contacto <correo de la sección 1>` → `Ficha|correo|teléfono`.
   5. **Abrir y verificar:** `im_abrir ID` verifica el ID, el SD (`Relacionado: SD…`), el estado, la Persona de
      Contacto y que el cliente del Título coincida con el perfil.
   6. **Actividades:**
      - IM: `im_actividades ID`;
      - RF: `rf_actividades ID`.

      Deben quedar tres guardadas: "Registro de … actualizado." tres veces.
   7. **Resolver:**
      - IM: `im_resolver ID axtel|cliente "<Ficha>" <tel> <correo> ["<Solución>"]` → asistente completo, sin campos
        vacíos, Siguiente, Guardar;
      - RF: `rf_resolver ID "<Ficha>" <tel> <correo>` → Enviar para aprobación si existe, Cumplido, asistente corto.
   8. **Validación:** `im_validacion` (IM) o `rf_validacion` (RF) → En validación por cliente, Guardar e historial
      del día.
   9. **Marcar y cerrar pestaña:** `ticket_marcar ID` y `sm_cerrar_pestana ID`.

   Los pasos 5 a 8 tardan entre 1.5 y 4 minutos. Para varios tickets, usar el lote en segundo plano y leer la salida:
   ```bash
   zsh lote.sh RF… IM…:axtel IM…:cliente
   ```
   El lote se detiene ante cualquier aviso.
4. **Reportar** por ticket:
   - horas de las tres actividades;
   - criterio aplicado y contacto;
   - cualquier desvío, p. ej. un estado intermedio que quedó en el historial.
5. **Registro del proyecto:** si el proyecto lleva historial de tickets (en Sojasa, `docs/09-historial-y-pendientes.md`),
   agregar la fila.
6. **Cerrar definitivamente (solo si la persona lo pide):**
   - `im_cerrar ID "<inicio>" "<fin>"`; el fin es la hora de envío del correo de respuesta (Outlook, Elementos
     enviados);
   - verificar que quede "Cerrado".

   Los PM tienen su propio cierre: ver "Los PM" en la guía.

## Si algo se traba

- **Sin "Registro de … actualizado." tras Guardar:**
  1. `cmux browser $SURF errors list`;
  2. un 403 en `detail.do?async=1` es el firewall: `cmux browser $SURF reload`;
  3. volver a Actividades y repetir con el texto corregido.
- **Botón que no reacciona:** `cmux browser $SURF focus-webview` y reintentar.
- **Panel angosto:** la barra esconde Guardar y Cerrar. Usar `cmux browser $SURF viewport 1440 900` y, al terminar,
  `viewport reset`.
- **Ventana de búsqueda que no aparece:** esperar (el servidor es lento) y mirar `popupFrame`; no leer la lista
  anterior.
- **Varias pestañas de ticket abiertas:** los ayudantes trabajan sobre el iframe visible; dejar una sola pestaña de
  ticket mientras corre un asistente.
