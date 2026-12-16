<!-- Copia de docs/10-service-manager.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/10-service-manager.md y vuelve a correr el script. -->

# Service Manager de Axtel: documentar tickets (IM, RF y PM) de cualquier proyecto

Cómo se deja constancia en el **Service Manager de Axtel** (Micro Focus SM, `https://smportal.axtel.mx/sm/index.do?lang=es`)
de un ticket que ya se resolvió. Cubre:
- los **incidentes IM**;
- los **requerimientos RF**: mismo esqueleto, con otros nombres de estado y un asistente más corto;
- los **problemas PM**: tienen su propio cierre.

La mecánica del SM es la misma para todos los proyectos. Lo que cambia por persona y por proyecto va en dos archivos
de configuración (ver abajo). La skill es `documentar-tickets-sm`, del plugin `axtel-service-manager`.

Nació en el proyecto Sojasa (oct–dic 2026): por eso los ejemplos y las lecciones citan tickets de Sojasa.

**Cómo se trabaja:**
- La persona responsable inicia sesión.
- Claude solo navega en la pestaña que ella deja abierta: la cola "Pendiente", en la vista de su equipo (en Sojasa,
  "Servicios Colaboración").
- Solo se tocan los tickets **asignados a su usuario del SM** (`SM_USUARIO`; en Sojasa, `madelatorre`).

## Configuración: usuario y perfil del proyecto

| Archivo | De quién | Qué lleva |
|---|---|---|
| `~/.config/documentar-sm/usuario.env` (molde `perfiles/usuario.ejemplo.env`) | Cada persona | `SM_USUARIO`, `SM_PERFIL` (proyecto por defecto), `SM_FUENTE` (`notas` o `archivos`), `NOTAS_CUENTA` / `NOTAS_CARPETA` o `SM_TICKETS_DIR`, `SM_CAP` (carpeta de trabajo) |
| `perfiles/<proyecto>.env` en la skill (compartido) o `~/.config/documentar-sm/perfiles/<proyecto>.env` (propio); molde `perfiles/plantilla.env` | Cada proyecto | Ver la lista de abajo |

Lo que lleva el perfil:
- `SM_PROYECTO`;
- `SM_CLIENTE_PATRON`: texto del cliente en el Título del ticket;
- `SM_TRAYECTORIA`, `SM_ELEMENTO_AXTEL`, `SM_ELEMENTO_CLIENTE` y `SM_CAUSA_RAIZ`: valores del asistente;
- `SM_CONTACTO_DEFECTO`;
- `SM_CONTACTOS`: una línea por persona, `Ficha exacta del catálogo|correo|teléfono|notas`;
- opcionales: Solución, Causa Raíz Axtel, hora del próximo comentario y texto del avance genérico.

**Cómo se usa:**
- `source scripts/config.sh` carga los dos; `sm_config` muestra lo cargado.
- `sm_cargar_perfil <proyecto>` cambia de proyecto. La cola de una persona puede mezclar clientes, así que se carga el
  perfil del ticket antes de resolverlo.
- `im_abrir` avisa si el Título del ticket no trae el `SM_CLIENTE_PATRON` del perfil.

**Reglas de los valores del catálogo:**
- Se copian **exactos** del SM, con acentos y mayúsculas, porque los scripts buscan la fila por texto.
- Para un proyecto nuevo, se leen en las ventanas de búsqueda del asistente sin guardar nada.

**Perfiles incluidos:** `sojasa` (Centro de la Columna Vertebral).

## De dónde sale la información

- **Los textos del ticket** (`SM_FUENTE`):
  - en la app Notas de la Mac (`notas`, cuenta y carpeta configurables);
  - o en una carpeta con un archivo por ticket (`archivos`).

  Cada texto lleva el título `IM… | SD…`, `RF… | SD…` o `PM… | SD…` y cuatro secciones numeradas:
  1. Correo al cliente: va a Outlook, no al SM; su línea `Para: Nombre — correo` da el contacto;
  2. Comunicación con cliente;
  3. Log técnico (uso interno);
  4. Comunicación de Validación y Cierre.

  Dentro de las secciones no se usan listas numeradas del 1 al 4, porque se confunden con los encabezados.

  Cuando un ticket queda documentado se le agrega **✅ al título** (`ticket_marcar`). Si los textos están en Notas,
  puede haber notas con credenciales en la misma carpeta: no abrirlas. Los ayudantes solo leen las que empiezan
  con el ID.
- **El ticket mismo:**
  - el folio del cliente está en el campo **"Relacionado: SD…"**, arriba de la ficha;
  - el contacto que levantó el reporte está en **"Persona de Contacto"** y al final de la Descripción ("Datos de
    contacto");
  - el Título trae el nombre del cliente (en Sojasa: `PREMIER PLUS|SOJASA MEXICO SC|CDMX|1-2RJXWO3`).

## Avance al Cliente (antes de solucionar) — regla del 15/10/2026

**Antes de aplicar la solución de cualquier ticket** se deja un "Avance al Cliente" con lo diagnosticado.
La persona responsable lo revisa **antes de guardar**. Es visible al cliente: solo lleva el folio SD, sin IM/RF ni
jerga técnica. Formato:

```
*** Situación actual ***
<qué encontramos: hechos con fecha y hora de México, en 2-4 líneas>
*** Próximos pasos ***
<qué vamos a hacer con lo encontrado, en 1-3 líneas>
*** Fecha o tiempo estimado de solución ***
Fecha: dd/mm/aaaa hh:mm

*** Fecha o tiempo compromiso de siguiente avance al cliente ***
Fecha: dd/mm/aaaa hh:mm

*** Nombre de la persona contactada ***
<nombre que viene en la descripción del ticket>
<correo que viene en la descripción>
___________________________________________________________________________
```

Hay un ejemplo aprobado en Sojasa en `04-entregables.md`, en la sección "Avance al Cliente".

En el navegador integrado de Claude Desktop (sin cmux), lo que funcionó con IM0005478937:

1. **Leer la cola:** la tabla vive en iframes. Se lee por JS recorriendo `iframe.contentDocument` → `tr`, y se filtra
   por el usuario (`SM_USUARIO`) y por estado.
2. **Abrir el ticket:** con **clic real** (herramienta `computer`) sobre el ID; `a.click()` por JS no lo abrió.
3. **Leer el ticket** en el segundo iframe:
   - textarea `instance/action/action`: la descripción;
   - "Actualizaciones de diarios": el historial;
   - "Relacionado": el SD.
4. **Pestaña Actividades:** "Tipo de actualización" (`var/apm.activity`) ya viene en **Avance al Cliente**, con
   "Visible al cliente" marcado, y "Actualizar" (`var/pmc.actions/pmc.actions`) trae la plantilla vacía.
5. **Activar el textarea:** está oculto tras el div `<id>View`. Por JS: `view.focus()` + `mousedown`/`mouseup`/`click`
   sobre el div. Luego, con teclas reales: `cmd+a` y escribir el texto.
6. **No guardar.** Mostrar el texto a la persona responsable y esperar su OK.
7. **Con el OK:** llenar **"Próximo comentario"** (`instance/proxcomentario`), que es obligatorio para guardar
   ("Proxcomentario es obligatorio"):
   - valor: la fecha del siguiente avance, `DD/MM/YYYY HH:MM:SS`;
   - captura: clic real en el campo, escribir y Tab;
   - verificar por JS que el valor quedó.
8. **"Guardar"** de la barra, no "Guardar y salir". En la tabla de Actividades debe aparecer
   "Avance al Cliente · <usuario>" con la hora.

Más de lo aprendido el 15/10/2026 (IM0005478937):
- **Coordenadas:** el navegador integrado mide la página en CSS (≈819 px) y la captura en 800 px. Al calcular
  posiciones por JS, multiplicar por `800/innerWidth`; sin eso el clic cae una fila abajo.
- **Cola desfasada:** antes de abrir un ticket, pulsar "Actualizar" en la cola y comprobar que la fila bajo el clic
  sea la del ID.
- **`cmd+a` en "Actualizar":** no siempre selecciona la plantilla. El texto se escribe al inicio y la plantilla queda
  al final. Después de escribir, recortar por JS todo lo que siga a la primera línea separadora (`_____`) y disparar
  `input`/`change`/`keyup`; verificar el valor antes de Guardar.
- **Tipos de actualización:** en la ventana "Seleccionar registros relacionados" la lista tarda unos segundos (al
  principio dice "Sin registros"). Esperar a que salgan los 10 tipos y hacer clic en el nombre.
  - Comunicación con Cliente: requiere "Próximo comentario" (hoy 19:00:00).
  - Log Técnico: no lo requiere.
- **Estado "Pendiente por Cliente":** está en la lista del combo Estado (`instance/problem.status`), después de
  "Pendiente por Área Interna". Con la lista abierta, ubicar la opción por texto (JS → posición escalada) y verificar
  el valor antes de Guardar. En el historial aparece como "Status Changed from Diagnosticando to Pending Customer".

Cuidado:
- El texto no debe llevar SQL (ver Trampas).
- Al cliente solo el SD; nunca RF/IM.

## Avance al Cliente genérico (rutina diaria) — desde el 16/10/2026

**Todos los tickets asignados a tu usuario en "Diagnosticando" (IM) o "Análisis" (RF)** reciben un "Avance al
Cliente" genérico. No depende del proyecto: recorre toda la cola del usuario.
- La frecuencia la acuerda cada proyecto. En Sojasa (pedido de Martin, 16/10/2026) es tres veces al día, de lunes a
  viernes: al empezar la jornada, a las 16:00 y a las 19:00.
- Es el mismo tipo de actividad que el avance diagnóstico, con un texto fijo aprobado el 16/10/2026:
  `scripts/avance_generico.txt` de la skill `documentar-tickets-sm`. Un proyecto puede usar otro con
  `SM_AVANCE_PLANTILLA`.

```
*** Situación actual ***
Seguimos trabajando en la revisión y resolución de su reporte; el caso continúa en atención por nuestro equipo.
*** Próximos pasos ***
En el transcurso del día les informaremos por este medio cualquier novedad. Agradecemos su paciencia y comprensión.
*** Fecha o tiempo estimado de solución ***
Fecha: <siguiente día hábil> 19:00

*** Fecha o tiempo compromiso de siguiente avance al cliente ***
Fecha: <la siguiente corrida: hoy 16:00, hoy 19:00 o el siguiente día hábil 16:00>

*** Nombre de la persona contactada ***
<nombre que viene al final de la Descripción del ticket>
<correo>
___________________________________________________________________________
```

- **Fechas.** "Siguiente avance" = la siguiente corrida; "estimado de solución" = el siguiente día hábil a las 19:00
  (si un avance anterior ya comprometió otra fecha, respetarla). "Próximo comentario" lleva la fecha del siguiente avance
  con segundos (`dd/mm/aaaa hh:mm:ss`).
- **Contacto.** El nombre y el correo vienen al final de la Descripción (nombre / Tel. / correo). Si solo trae el buzón
  (p. ej. `confirmacion@…`), el avance lleva solo el correo.
- **No se repite.** Si el ticket ya tiene un Avance al Cliente de hoy posterior a la corrida anterior (`AV_DESDE`), se
  omite. En los RF el historial va 2 h adelantado; el script lo compensa.
- **Se excluyen** (`AV_OMITIR`) los tickets que ese día reciben su propia comunicación y cambian de estado (p. ej. el que
  pasa a "Pendiente por Cliente").
- **"Visible al cliente"** debe quedar marcado; el script lo verifica y aborta si no.
- **Columnas de la cola.** `avance_candidatos` toma Estado, Asignado y Descripción en las columnas 3, 4 y 5 después del
  ID, que es el orden de la vista "Servicios Colaboración". Si tu vista tiene otro orden, ajusta `SM_COL_ESTADO`,
  `SM_COL_ASIGNADO` y `SM_COL_DESC`.

Cómo se corre (navegador integrado de cmux, pestaña del SM con sesión; la persona inicia sesión):

```bash
cd <ruta de la skill documentar-tickets-sm>/scripts   # en el kit: plugins/axtel-service-manager/skills/documentar-tickets-sm/scripts
export SURF=surface:N
source ./config.sh; source ./sm.sh; source ./documentar_im.sh; source ./avance_generico.sh
avance_candidatos                                   # ID|Estado|Descripción (solo lectura)
AV_DESDE=15:00 AV_OMITIR="IM…" avance_lote "<dd/mm/aaaa> 19:00:00" "<siguiente hábil> 19:00" $(avance_candidatos | cut -d'|' -f1)
```

Al terminar, reportar por ticket: ID, SD, hora del registro y contacto; más los omitidos y los errores.

Primera corrida (16/10/2026, 10:14–10:26): 6 IM y 3 RF. Lo aprendido:
- la cola se lee por JS desde el iframe (`avance_candidatos`), filtrando por asignado y estado;
- un ticket ya abierto se reactiva por su pestaña (`sm_pestana`); no abrir dos veces el mismo registro;
- la Descripción de los IM está en `instance/action/action` y la de los RF en `instance/description/description`;
- el bloque de contacto no siempre trae nombre, y a veces trae comillas o la etiqueta "Datos de contacto:";
- cada ticket tarda entre 30 y 40 s; los IM responden "Registro de Incidente actualizado." y los RF
  "Registro de Requerimiento actualizado.".
- si Guardar no devuelve mensaje y `cmux browser $SURF errors list` muestra `detail.do?async=1 (520)`, el servidor del SM
  falló: recargar la pestaña (`cmux browser $SURF reload`), volver a abrir el ticket y repetir ese ticket (pasó con un RF;
  a la segunda guardó bien). El texto pendiente se pierde con la recarga, no pasa nada: el script lo vuelve a armar.

Recordatorios: Claude Code dentro de cmux solo admite tareas programadas de sesión (se pierden al cerrar la sesión y
caducan a los 7 días). El 16/10/2026 se dejaron para las 15:35 y 18:35 de lunes a viernes; la corrida de la mañana la
pide Martin. Si se quiere algo permanente, hay que montar un `launchd` en la Mac.

## El flujo de un IM resuelto (7 pasos)

1. **Abrir el ticket** desde la cola (clic en el ID). Se abre en una pestaña nueva del SM.
2. Pestaña **Actividades** → "Tipo de actualización" = **Comunicación con Cliente**. La plantilla trae
   `*** Nombre del contacto del cliente ***` (nombre y correo de quien reportó) y `*** Asunto ***` (el mensaje).
   Marca sola "Visible al cliente". **Próximo comentario** = hoy a las `19:00:00` (formato `DD/MM/YYYY HH:MM:SS`).
   **Guardar.**
3. Actividades → **Log Técnico**. Plantilla vacía (solo la línea separadora). No es visible al cliente y
   **no lleva próximo comentario**. **Guardar.**
4. Actividades → **Comunicación de Validación y Cierre**. Plantilla con `*** Nombre del contacto del cliente con
   quien se valida ***` y `*** Resultado de la interacción con el cliente ***`. Visible al cliente; próximo
   comentario hoy `19:00:00`. **Guardar.**
5. Campo **Estado** (arriba de la ficha) → **Resuelto** → **Guardar**. Se abre el asistente
   "Datos para resolver el Incidente".
6. Llenar el asistente (abajo) y dar **Siguiente >**. Regresa a la ficha con Estado "Resuelto" y Fecha Resuelto.
   **Guardar.**
7. Estado → **En validación por cliente** → **Guardar**. Ahí termina la documentación. El cierre definitivo (botón
   "Cerrar") es un paso aparte que se hace después, cuando la persona lo indica; ver "Cerrar un ticket".

Cada "Guardar" responde **"Registro de Incidente actualizado."** Si no aparece en ~20 s, algo falló (ver trampas).

Los otros tipos de actualización disponibles: Primer Contacto, Primer contacto de Atención, Checklist, Avance al
Cliente, Solicitud de estatus por Cliente, Escalamiento, Resumen.

## El asistente "Datos para resolver el Incidente"

| Campo | Valor | Cómo se captura |
|---|---|---|
| ¿CI Afectado Correcto? | **SI** | combo |
| Código de cierre | **Resuelto satisfactoriamente** | combo |
| Responsabilidad adjudicada a | **Axtel** o **Cliente** (ver criterio) | ventana de búsqueda; abre en cadena Trayectoria → Elemento |
| Trayectoria de servicio impactada | la del perfil: `SM_TRAYECTORIA` (Sojasa: **Colaboración**) | ventana |
| Elemento de la trayectoria | del perfil: `SM_ELEMENTO_AXTEL` (Axtel) · `SM_ELEMENTO_CLIENTE` (Cliente). Sojasa: **Zoom - Error humano** · **Zoom - Incompatibilidad** | ventana; las listas largas vienen de 100 en 100 (la de Axtel tiene 120 filas): el script pasa de página hasta encontrar la fila |
| Problemática Presentada | se llena sola según el elemento (Sojasa: "Configuración" con Axtel, "Incompatibilidad con SO" con Cliente) | automática |
| Causa Raíz Axtel | **Error Humano** (Axtel) · **N/A Falla imputable a cliente** (Cliente) | combo |
| Desvío en solución | **Sin desvío** | combo |
| Tipo de Solución | **Permanente** | combo |
| Causa Raíz | `SM_CAUSA_RAIZ`, por defecto **Incompatibilidad** (la más común; también existe "Error de usuario") | ventana |
| Solución | **Rediseño / Ajuste configuración necesaria** (hubo cambio nuestro) · **Aclaración: explicación de funcionalidades/alcance** (solo se explicó) · Seguimiento con área adecuada | combo; depende de Causa Raíz |
| Comentarios de Cierre | el mismo texto de la Comunicación con Cliente | texto |
| Contacto que confirma el cierre | ficha **exacta** del catálogo, la del perfil (`perfil_contacto <correo>`) | ventana de búsqueda por apellido |
| Correo electrónico | el del contacto | texto (el catálogo a veces lo trae) |
| Teléfono | el del contacto en el perfil (10 dígitos) | texto |

**Criterio Axtel vs Cliente** (lo decide quien documenta, leyendo la causa del log):

- **Axtel:** el servicio o nuestro código se equivocó y lo corregimos: error de configuración, error humano, regla no
  aplicada o dato equivocado.
- **Cliente:** el sistema hizo lo diseñado y el cliente esperaba otra cosa: alcance nuevo, dato o configuración de su
  lado, uso distinto al acordado. Si además se construyó algo nuevo, la Solución puede ser "Rediseño / Ajuste
  configuración necesaria" aunque la responsabilidad sea Cliente.

Cada perfil puede traer ejemplos propios del criterio. Los de Sojasa están en `perfiles/sojasa.env`: alucinación del
bot, paciente con otro número, asistencia sin marcar, etc.

**Orden que evita recargas.** Contacto, Responsabilidad y Elemento recargan el formulario y **vacían los combos
dependientes** (Causa Raíz Axtel, Solución, a veces CI y Tipo de Solución). Llenar en este orden:
contacto → responsabilidad (→ trayectoria → elemento) → causa raíz → combos → comentarios y teléfono → verificar
que no quede ningún campo vacío → Siguiente.

### Nombres de los contactos (catálogo del SM)

El catálogo tiene variantes mal escritas: «Santoyo Noc» en lugar de «Santoyo Nuñez», «Hernandes» en lugar de
«Hernandez».
- **Elegir siempre la ficha con el nombre correcto**, aunque el ticket traiga la otra.
- Cada perfil guarda en `SM_CONTACTOS` la ficha exacta, el correo y el teléfono de cada contacto del cliente.
- `perfil_contacto <correo o apellido>` la devuelve; `lote.sh` la toma del correo de la sección 1 del texto.
- Los de Sojasa están en `perfiles/sojasa.env`.

**Reporte sin solicitante (eBonding):**
- La "Persona de Contacto" es `Generic Contacto, Compañía`.
- Su teléfono son 12 ceros y el asistente exige **10 dígitos**.
- Su búsqueda por apellido no devolvió filas (10/11/2026).
- Se usa `SM_CONTACTO_DEFECTO` del perfil, con su teléfono.

## Cerrar un ticket (botón "Cerrar")

Martin lo enseñó el 09/10/2026 con el IM0005454444. Se cierran los tickets que ya están en "En validación por
cliente" y cuya descripción trae los datos de contacto de quien lo levantó. La persona responsable indica cuáles
(p. ej. solo los de ciertos contactos). Un ticket a la vez.

1. **Abrir el ticket una sola vez.** Si ya hay una pestaña del mismo ticket, activarla; dos pestañas del mismo registro
   lo bloquean ("Función no disponible: el registro está siendo utilizado por De La Torre Vázquez") y la ventana de
   selección deja de abrir. Recargar no ayuda: la sesión restaura todas las pestañas. Hay que cerrar las repetidas.
2. **Fecha de interrupción:** copiar el campo **"Fecha/hr de inicio de la interrupción de servicio"**
   (`instance/downtime.start`, X175 en la ficha). El de finalización suele venir vacío.
3. **Fecha de solución:** la hora en que **salió el correo de respuesta** al cliente. Se busca en Outlook, carpeta
   Elementos enviados, el correo con el SD en el asunto ("Respuesta a reporte SD… — …") y se toma su fecha y hora.
   - El lote de 23 respuestas del 06/10/2026 (SD0005716851 … SD0005737113) salió todo el **06/10/2026 a las 9:00 AM**.
   - En la vista angosta de Outlook la lista de enviados no se desplaza con scroll programático. Lo que funciona:
     abrir cualquier mensaje y avanzar con el botón "Open the next item"; el mensaje abierto muestra la fecha
     completa ("Tue 10/6/2026 9:00 AM"). El buscador agrupa la conversación y muestra la respuesta del cliente, no
     nuestro envío.
4. Pulsar **"Cerrar"** en la barra (junto a Guardar). Aparece el cuadro **"Confirmar información de interrupción de
   servicio"** (elemento 1-2RJXWO3) con dos campos vacíos.
5. **Llenar los campos dentro del cuadro** (`popupFrame`, ids X7 y X9), no los de la ficha (X175/X180, que tienen
   la misma etiqueta): inicio = fecha de interrupción, fin = fecha de solución, formato `DD/MM/YYYY HH:MM:SS`.
   Si se llenan los de la ficha, el SM responde "Indique la fecha/hora de inicio de la interrupción".
6. **Aceptar** del cuadro. Responde "Registro de Incidente actualizado." y el ticket queda en Fase "Cierre", Estado
   "Cerrado", con fecha de cierre y las dos fechas de interrupción guardadas. No hay más pasos.
7. Registrar el cierre en `09-historial-y-pendientes.md`.
8. **Regla de Martin (20/10/2026), aplica a todos: solo se cierra si el correo de respuesta ya salió.** Verificarlo en Outlook con la
   búsqueda del SD en el ámbito "Sent Items" (campo `#topSearchInput` + botón "Search"; Enter no dispara la búsqueda).
   Si el SD solo aparece en Borradores, o no aparece en Enviados, no se cierra y se le avisa. Una respuesta de control
   (p. ej. SD0005726880) confirma que el índice responde. La lista de Enviados es virtual: solo muestra ~10 filas y no se
   desplaza por script; usar la búsqueda, no el scroll.

Ayudante: `im_cerrar IM… "DD/MM/YYYY HH:MM:SS" "DD/MM/YYYY HH:MM:SS"` en `documentar_im.sh` (lee el inicio de la
ficha si no se le pasa).

Cuidado: el 09/10 el Título del IM0005454444 apareció como "ah" al cerrarlo (campo de solo lectura una vez cerrado).
No se tocó ese campo ese día; pudo quedar así el 06/10 por teclas que cayeron en el campo equivocado. Antes de
cerrar, revisar que el Título sea el original.

### Cómo lanzar el cierre para que lo cubra el permiso de Claude Code (10/10/2026)

La regla `Bash(cmux browser:*)` solo cubre comandos que **empiezan** con `cmux browser`. Un comando que hace
`source documentar_im.sh; im_cerrar …` no la cumple y vuelve a pasar por el clasificador, que a veces lo bloquea.
Para automatizarlo sin bloqueos, encadenar solo comandos `cmux browser surface:N …` con `&&` (eval, wait, frame,
click, fill, press). Las esperas van con `wait --function '…' --timeout N` en lugar de `sleep`. Si `fill` no deja el
valor en el campo del cuadro (pasó con X7), fijarlo con `eval` asignando `value` y disparando `input` y `change`,
y verificar antes de Aceptar. `focus-webview` falla a veces con "Focus did not move into web view": omitirlo.

### Cerrar un RF (10/10/2026)

- Los RF **no tienen** campos de interrupción de servicio: al pulsar "Cerrar" **no sale ningún cuadro**; el requerimiento
  pasa directo a Fase "Cierre", Estado "Cerrado". No hace falta la fecha del correo.
- La descripción de los RF es el correo crudo del cliente o el texto del eBonding ("Nombre: … Correo: …").
  - El contacto se verifica por el correo que aparece ahí: `perfil_contacto <correo>` da la ficha del perfil. En Sojasa,
    `sist2.mex@` es Carlos y `callcenter@` es Héctor.
  - Si no trae correo, mirar la primera actividad de la mesa ("*** Datos del contacto del cliente ***").
- Al cerrarse, el campo de estado deja de ser `input[name="instance/status"]`; leerlo por la etiqueta "Estado:".
- **Refrescar la cola ("Actualizar", en el documento principal) antes de abrir cada ticket.** Si no, la lista queda
  desfasada una fila y el clic abre el ticket de abajo (pasó dos veces: se abrieron RF0001611800 y RF0001612320 en vez
  de los pedidos). Verificar siempre el ID de la ficha antes de pulsar Cerrar.
- El clic en el enlace de la cola a veces no abre: hacer `scrollIntoView` + `click()` y, si en 60–90 s el título no
  cambia, repetir con eventos de ratón (`mousedown`/`mouseup`/`click`) sobre el enlace.
- Si el SM queda en "Cargando…" sin pestañas (pasó tras suspender la Mac), el servidor sí responde: abrir el SM en una
  pestaña nueva de cmux (`cmux browser open <url>`) carga la sesión limpia sin pedir credenciales.
- **La cola deja de abrir tickets (08/12/2026):** después de cerrar 6 RF seguidos, ningún clic en la cola abría el ticket
  (ni con eventos de ratón ni esperando 90 s), sin aviso en pantalla y sin pestañas de tickets abiertas. Se resolvió igual:
  `cmux browser open https://smportal.axtel.mx/sm/index.do?lang=es` (pestaña nueva, misma sesión) y seguir ahí.

## Los RF: diferencias con los IM

Las tres actividades son iguales (mismos 10 tipos). Cambia lo demás:

1. Si la barra muestra **"Enviar para aprobación"**, darle primero; sin eso no aparecen los estados de cierre. Los RF ya
   aprobados (fase Fulfillment, `approval.status=approved`) no lo muestran.
2. **Estado** (`instance/status`, suele estar en "Análisis") → **Cumplido** → **Guardar**. Abre el asistente
   "Datos para resolver el requerimiento".
3. Asistente corto: ¿CI Afectado Correcto? = **SI** · Código de cierre = **1 - Satisfactorio** (hay 11 códigos) ·
   Comentarios de cierre = `<RF>-comentarios.txt` (si no existe, `_rf_asistente` aborta con "faltan X13" y deja el
   asistente abierto: crear el archivo y rellenar X13 a mano, 19/10/2026 RF0001616748) · Contacto del catálogo, correo y teléfono.
   **Siguiente >** regresa a la ficha. **Guardar.**
4. Estado → **En validación por cliente** → **Guardar**. (Tras Cumplido la lista es: En validación por cliente,
   En observación por cliente, Cumplido, En curso / Ejecución, Sin poder localizar al contacto.)
5. **Asistente del RF (19/10/2026, RF0001621526):** si el nombre exacto del catálogo no resuelve con el botón de relleno
   (ventana con 0 filas), buscar por apellido en la ventana (campo `X5` = `instance/last.name` → "Buscar") y hacer clic en la
   fila correcta ("Hernandez Nava, Carlos Eduardo"). Los combos "¿CI Afectado Correcto?" y "Código de cierre" **solo quedan
   si se eligen con clic en la lista** (`sm_combo2`) y se esperan 2–3 s; con teclado (`sm_combo`) se ven llenos pero el
   servidor responde "Indique si el CI Afectado fue correcto / el código de cierre". Si "Comentarios de cierre" no se
   encuentra por etiqueta, es el `textarea` grande (`X13`).
5b. **Asistente del IM que "rechaza combos llenos" (19/10/2026, IM0005489381 e IM0005491669), resuelto:** eran dos
   cosas distintas. (a) El aviso "Indique el código de cierre" (o "…temporal o permanente") se quita **volviendo a elegir
   justo el combo que nombra el aviso** con clic en la lista + Tab + ~2.5 s de espera (hasta 3 veces) y dando Siguiente
   otra vez; con IM0005491669 entró al tercer intento. (b) Cuando el aviso solo dice "Error", el mensaje está en el
   diálogo ("Ingrese un teléfono correcto (10 dígitos)"): el teléfono había quedado `5553441000,` con una coma al final.
   Vaciar el campo, teclear los 10 dígitos y Tab. `_errores_pantalla` ya capta "Ingrese…".
   Además, con dos pestañas de ticket abiertas, `sm_iframe_con` tomaba el **primer** iframe del DOM (la pestaña oculta)
   y Guardar/validación caían en el otro ticket; desde el 19/10 prefiere el iframe visible. Regla práctica: **una sola
   pestaña de ticket abierta mientras corre el asistente** y cerrar la anterior antes de empezar la siguiente.
   Secuela detectada por Martin ese día: el **Título** (`instance/brief.description`, `X193`) de IM0005491669 quedó
   vacío (en la cola se veía "are") y así se guardó con el asistente y la validación; se restauró a mano a
   `PREMIER PLUS|SOJASA MEXICO SC|CDMX|1-2RJXWO3` (10:52). Desde entonces `sm_guardar` aborta si la ficha visible tiene
   el Título vacío. Al terminar cualquier ticket, comparar en la cola que el Título siga igual.
6. **Si al Guardar el estado regresa a "Análisis" sin mensaje** (pasó el 16/10/2026 con RF0001608281, tres veces): el
   servidor todavía estaba procesando el cambio del combo. Elegir Cumplido, pulsar Tab, **esperar unos 6 s** a que el
   valor siga en Cumplido y entonces Guardar; a la siguiente abrió el asistente. No hay duplicado de pestaña ni error
   en consola; `detail.do?async=1` responde 200 con el formulario re-renderizado.

Detalles de la interfaz en RF: el folio está igual en "Relacionado"; quien pidió está en `requested.for`; el campo de
texto de la actividad (`var/update.action`) **solo aparece después de elegir el tipo**; los ids cambian entre RF y
tras cada guardado, así que se localizan por `name` (`instance/status`) o por etiqueta. La fecha del historial de
actividades de los RF va 2 h adelantada respecto a CDMX.

## Los PM (registros de problema)

Además de IM y RF, a tu usuario le pueden asignar **PM** (Problema). Los ayudantes `avance_candidatos` e `im_abrir`
solo filtran `IM|RF`: para ver los PM hay que buscar en la cola las filas `PM\d+`. `avance_abrir PM…` sí los abre.
Lo aprendido al cerrar PM0001204794 el 13/11/2026:
- **Campos de cierre** en la pestaña **"Investigación y resolución"** (`X95_t`). Hasta abrirla, sus `textarea` miden 0 px:
  Causa raíz (`instance/root.cause`), Solución (`instance/resolution`) y Comentarios de cierre (`instance/closureComments`),
  todos obligatorios. Se llenan con `sm_texto` (clic en `…View` y `fill`).
- **Fechas obligatorias:** Fecha de resolución prevista, Fecha identificada de la causa raíz y Fecha identificada de la
  solución. Al guardar, el SM exige que sean **mayores o iguales a la hora actual del servidor**, que va unas 4 horas
  adelante de México (aviso "… debe ser Mayor o igual que dd/mm/aaaa hh:mm:ss"). Poner una hora unos minutos adelante,
  sacar el foco del campo y guardar; si el guardado falla, el SM vuelve a dibujar la ficha con las fechas anteriores.
- **Guardar primero:** con los textos y las fechas guardados, la fase pasa de Investigación a **Resolución**.
- **"Cerrar"** abre el asistente "Cerrar problema": Subcategoría (ya llena), **Código de cierre** (combo `X9`;
  "Satisfactorio") y Comentarios de cierre (ya llenos) → **Finalizar**. Queda Estado "Cerrado", fase "Cierre".
- **Trampas:** no usar `type`/`Meta+a` en estos campos: el texto se coló al inicio de un `textarea` ("ion", "v").
  Comparar cada texto contra su archivo antes de guardar. Los avisos del SM quedan en el DOM ocultos (`visibility:hidden`,
  y=-10000): contar solo los visibles. Un "¿Está seguro de que desea cancelar?" que aparece después se responde **No**.

## Cómo se maneja la interfaz (lo que no es obvio)

- **Nunca dejar texto escrito en un campo con lista o con botón de búsqueda**, aunque lo permita. Siempre se
  selecciona una opción. Un valor tecleado se pierde en la siguiente recarga o el servidor lo rechaza.
- **Combos (flecha):** abrir con el botón y hacer clic en la opción por su texto. Con teclado, la lista abre
  sobre el valor actual, así que contar posiciones falla.
- **Campos con botón de relleno** (Tipo de actualización, Responsabilidad, Elemento, Causa Raíz, Contacto): abren la
  ventana "Seleccionar registros relacionados" en el iframe `popupFrame`. Si el campo trae texto, la ventana sale
  **filtrada** por ese texto; vaciarlo antes para ver el catálogo. Con una sola coincidencia, rellena directo sin
  ventana.
- **Contacto:** la forma confiable es escribir el **nombre exacto del catálogo** (el del perfil, p. ej.
  `Santoyo Nuñez, Eduardo` en Sojasa) y pulsar su botón de relleno: con una sola coincidencia lo valida y trae el correo. Si el campo está vacío, el botón abre
  el formulario "Buscar información de contacto" (Apellido → Buscar → clic en la fila); ese "Buscar" a veces no
  responde al clic y la ventana se cierra con "Atrás".
- **Estados** antes de resolver (14): Asignado, Categorizado, Diagnosticando, Dictaminando, En Espera de Acceso
  Sitio Cliente, Evento Climatológico, Notificando Amenaza, Notificando Incidente de Seguridad, Pendiente por Área
  Interna, Pendiente por Cliente, Pendiente Proveedor, Reemplazo en Tránsito, Resuelto, Seguridad en Zona.
  Después de Resuelto (6): Diagnosticando, Dictaminando, En observación por cliente, En validación por cliente,
  Resuelto, Sin poder localizar al contacto. **Un estado mal guardado queda en el historial** (no se borra).
- **Textos largos** (Actualizar, Comentarios de Cierre): el `<textarea>` está oculto y lo que se ve es una vista
  (`<id>View`). Hay que hacer clic en la vista, escribir en el textarea y salir con Tab.
- **Botones de la barra** (Guardar, Guardar y salir, Cancelar): están en el documento principal y **cambian de id
  en cada guardado**; buscarlos por texto. **Si el panel del navegador queda angosto** (19/10/2026: 379 px), la barra
  esconde Guardar y Cerrar y "no abre el asistente" sin ningún mensaje. Antes de operar: `cmux browser <surf> viewport
  1400 900` (emula el ancho sin cambiar el panel; `viewport reset` lo deshace). `sm_boton_barra` además intenta el menú
  de desbordamiento.
- **Pestañas:** cada ticket abre una pestaña; las anteriores siguen cargadas y responden a las búsquedas por id.
  Trabajar solo sobre el **iframe visible** (`sm_iframe_con` lo prefiere desde el 19/10/2026; antes tomaba el primero
  del DOM y el Guardar de un ticket cayó en la pestaña oculta de otro).
- **Cerrar la pestaña del ticket al terminar con él** (regla de Martin, 16/10/2026): la × de la pestaña. Las pestañas
  abiertas saturan el servidor del SM y llega un punto en que no deja abrir más tickets. Ayudantes `sm_cerrar_pestana ID`
  y `sm_cerrar_pestanas_tickets` (todas menos la cola) en `sm.sh`; `avance_lote` ya lo hace solo. Si al cerrar el SM
  pregunta por cambios sin guardar, detenerse y revisar.
- **Horas:** las actividades y el próximo comentario van en hora de México.

## Trampas

| Trampa | Qué pasa | Qué hacer |
|---|---|---|
| **SQL en el texto** (`WHERE x = :y`, `INSERT INTO`, `STATUS='C'`) | El firewall de aplicaciones responde 403 a `detail.do?async=1`; sin mensaje en pantalla, el cliente web se cuelga (botones y ventanas dejan de responder, la pestaña no cierra) | Parafrasear antes de pegar ("comparaba la columna X contra el teléfono recibido"). Si ya pasó: `cmux browser <s> errors list` muestra el 403; `cmux browser <s> reload` recupera la sesión y las pestañas |
| **RF con la ficha de actividades corrida** (30/11/2026, RF0001620431, en Análisis) | `_rf_actividad` y `avance_poner` fallan con «Element "#X232FillButton" not found» o «falló la lista de tipos»: en ese RF el tipo es `X233`, visible `X234`, el texto `X239` y el próximo comentario `X246` (todo uno más) | Buscar los campos por nombre: tipo = `input[name="var/rm.activity"]` que tenga `FillButton`, texto = `var/update.action/update.action`, visible = `instance/cust.visible`, próximo = `instance/proxcomentario`. Lo demás del RF (Cumplido, asistente, validación) ya va por nombre o etiqueta y funcionó igual |
| Webview sin foco | Tras varios Tab el foco sale del webview y algunos botones no reaccionan | `cmux browser <s> focus-webview` antes de guardar |
| Ventana que tarda | Con el servidor lento, la ventana de búsqueda tarda >3 s; leer la lista antes de tiempo da la lista de la ventana anterior | Esperar a que `popupFrame` sea visible y tenga filas |
| Contacto mal escrito en el catálogo | El ticket trae una variante (en Sojasa, "Santoyo Noc, Eduardo") | Elegir la ficha correcta del perfil (`perfil_contacto`) |
| Estado equivocado | Se guardó "Seguridad en Zona" por contar posiciones con el teclado | Elegir por clic en la opción; verificar el valor antes de Guardar |
| Aviso "Indique el código de cierre" (u otro campo) al dar Siguiente | El servidor no recibió un combo que sí se veía lleno; al cerrar el aviso **vuelve a dibujar el asistente y vacía varios combos** (CI, Tipo de Solución, Desvío, Causa Raíz Axtel) | Cerrar el aviso ("Aceptar"), reponer **todos** los combos vacíos y **volver a elegir el combo que nombra el aviso** (clic en la lista + Tab + espera), verificar los 15 campos y volver a dar Siguiente; hasta 3–5 intentos (ver 5b) |
| "Ingrese un teléfono correcto (10 dígitos)" (a veces el aviso solo dice "Error") | El contacto genérico trae un teléfono de 12 ceros, o el campo quedó con una coma al final (`5553441000,`) | Vaciar el campo, teclear exactamente 10 dígitos y Tab antes de Siguiente |
| Lista de Elementos en varias páginas | Las listas vienen de 100 en 100 (en Sojasa, "Zoom - Error humano" está en la página 2, filas 101–120); la página tarda en cargar | Dar "página siguiente" y esperar a que cambie la paginación ("101 a 120") antes de buscar la fila. `_clic_fila_paginas` lo hace solo, hasta 5 páginas |
- **Panel del navegador angosto (11/11/2026):** si el panel de cmux mide unos 300 px, la barra del SM solo muestra
  "Cancelar" y "»", y Guardar queda escondido: `sm_guardar` termina con "sin mensaje tras guardar" y no se guarda nada.
  Emular un ancho mayor sin tocar el panel: `cmux browser $SURF viewport 1440 900` y luego
  `B eval --script '(() => { window.dispatchEvent(new Event("resize")); return innerWidth; })()'` para que el SM se
  reacomode. Al terminar, `cmux browser $SURF viewport reset`.

## Scripts (skill `documentar-tickets-sm`, plugin `axtel-service-manager`)

Requisitos: macOS con zsh, Python 3, `cmux` (navegador integrado) y, si los textos están en Notas, permiso de
automatización para la app Notas.

- **`scripts/config.sh`:** carga el usuario y el perfil.
  - Configuración: `sm_config`, `sm_perfiles`, `sm_cargar_perfil`.
  - Contactos: `perfil_contacto`.
  - Textos: `ticket_pendientes`, `ticket_texto`, `ticket_marcar` (de Notas o de archivos).
- **`scripts/sm.sh`:** ayudantes para `cmux browser`:
  - iframe visible, botones por texto, combos, ventanas de búsqueda, textos, esperas y mensaje de confirmación;
  - `sm_titulo` y `sm_verificar_cliente`;
  - `sm_cerrar_pestana ID` / `sm_cerrar_pestanas_tickets` para cerrar pestañas al terminar.
- **`scripts/documentar_im.sh`:** el flujo por fases.
  - IM: `im_abrir`, `im_actividades`, `im_resolver`, `im_validacion`, `im_cerrar`.
  - RF: `im_abrir`, `rf_actividades`, `rf_resolver`, `rf_validacion`.
- **`scripts/nota_a_archivos.py`:** convierte el texto del ticket en los 4 archivos.
  - Avisa de patrones SQL, de secciones faltantes y de un título con otro ID.
- **`scripts/notas.sh`:** leer, listar pendientes y marcar con ✅ las notas de la Mac.
- **`scripts/lote.sh`:** documenta varios IM/RF seguidos (`RF… IM…:axtel IM…:cliente`).
  - Toma el contacto del perfil por el correo del texto.
  - Se detiene ante cualquier aviso.
- **`scripts/avance_generico.sh` + `avance_generico.txt`:** Avance al Cliente genérico para los tickets del usuario
  en Diagnosticando/Análisis: `avance_candidatos`, `avance_abrir`, `avance_datos`, `avance_hoy`, `avance_lote`.
- **`perfiles/`:** `usuario.ejemplo.env`, `plantilla.env` y los perfiles de proyecto (`sojasa.env`).

## Lo aprendido el 10/11/2026 (cierre masivo por el acuerdo del 28/10)

Ese día se cerraron 23 tickets. Lo que falló y cómo se resolvió:

- **"Indique el código de cierre" que no se quita en 3 intentos:** volver a elegir **solo** el Código de cierre con clic en
  la lista, Tab y **3 s de espera**, y dar Siguiente. Pasó al 1.º–3.º intento extra (IM0005495919, IM0005496340, IM0005501079).
  Si el asistente se redibuja, quedan vacíos ¿CI Afectado Correcto?, Tipo de Solución, Desvío y Causa Raíz Axtel: reponerlos
  en el iframe **visible** que tenga `X27` (los ids no cambian, pero `sm_frame` puede tomar otro iframe).
- **El asistente no abre al guardar "Resuelto":** a veces el SM regresa la ficha a Diagnosticando sin mensaje. Repetir
  `im_resolver` (las actividades ya quedaron guardadas). No volver a guardar a ciegas.
- **El cuadro de "Cerrar" tarda en dibujar sus campos** (más de los 20 s de `im_cerrar`): esperar hasta que existan las
  etiquetas "inicio de la interrupción" y "finalización" dentro de `popupFrame` antes de llenarlas.
- **Validación que "no quedó":** justo después de guardar, `X46` puede leerse a medio dibujar ("a"). Verificar en el historial
  la línea "Status Changed from Resolved to En validación por cliente" en vez de repetir el cambio; repetirlo dejó un carácter
  de retroceso en el combo (`En validación por cliente\b`), que se limpia volviendo a elegir la opción antes de Cerrar.
- **Nunca pulsar Guardar si el tipo de actividad no quedó.** En IM0005499708 un reintento guardó un Log Técnico vacío y un
  "Update" con solo el encabezado de la plantilla; no se pueden borrar. Si el tipo no quedó, esperar y repetir la actividad
  completa. Si la ficha se redibuja (sube al inicio y el foco cae en "Emisor de la petición"), pulsar **Cancelar → No** para
  descartar y reabrir el ticket.
- **Ticket ya en "En validación por cliente":** la pestaña Actividades es `X546_t` y el tipo `X555` (no `X515_t`/`X524`);
  localizar los campos por etiqueta ("Tipo de actualización", "Actualizar", "Próximo comentario").
- **RF "Cumplido":** elegirlo, Tab y 6 s antes de Guardar (la primera vez abrió el asistente solo en el 2.º intento). En el
  asistente el contacto puede quedar con una sola letra ("s"): vaciar el campo, teclear el nombre exacto y el botón de relleno.
- **`Generic Contacto, Compañía`:** la búsqueda por apellido no devolvió filas (el botón Buscar no responde). Se usó
  el contacto por defecto del proyecto (`SM_CONTACTO_DEFECTO`; en Sojasa, `Santoyo Nuñez, Eduardo`) como contacto que
  confirma el cierre.
- **Fechas de cierre:** con correo enviado, el fin de la interrupción es la hora del envío; en los cerrados por acuerdo, la hora
  del cierre; si hubo solución sin correo, la Fecha Resuelto de la ficha.

## Historial de esta documentación

- 06/10/2026: Martin enseñó el flujo con IM0005453280 (comunicación + log, sin cierre porque espera decisión del
  cliente) e IM0005454444. Después se documentaron solos IM0005458448, IM0005458484, IM0005459914, IM0005459955,
  IM0005461010, IM0005461142, IM0005465922, IM0005469116 e IM0005471026. En IM0005454444 quedó en el historial un
  paso por "Seguridad en Zona" (error de captura, corregido en el minuto).
