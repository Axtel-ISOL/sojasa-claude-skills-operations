<!-- Copia de docs/04-entregables.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/04-entregables.md y vuelve a correr el script. -->

# Entregables de un ticket (lo que se le da a Martin al cerrar)

Cuando un ticket queda resuelto (corrección publicada o desplegada y verificada), Martin pide
"dame los mensajes para el cliente" / "dame el correo, comunicación con cliente, log técnico y cierre".
Se entregan **cuatro piezas, en este orden y con estos títulos**:

| # | Pieza | Quién la ve | Dónde la usa Martin |
|---|---|---|---|
| 1 | **Correo al cliente** | El cliente | Outlook, con "Plantilla SOJASA" (ver skill `sojasa-correos-outlook`) |
| 2 | **Comunicación con cliente** | El cliente | Actualización del ticket en el PM (Service Manager), visible al cliente |
| 3 | **Log técnico** *(uso interno)* | Solo Axtel/Alestra | Actualización "Log Técnico" del PM, no visible al cliente |
| 4 | **Comunicación de Validación y Cierre** | El cliente | Campo de validación y cierre del PM |

Reglas generales (todas las piezas):
- **Al cliente solo el ID SD…** Nunca RF… ni IM… (son internos).
  - En el correo, el asunto lleva el SD.
  - Si Martin no lo ha dado, se escribe el asunto sin SD ("Respuesta a reporte — …") y se agrega al crear el borrador.
- **Trato de usted.**
  - "Nosotros" para las acciones ("Ajustamos…", "Revisamos…").
  - Sin primera persona del asistente ni notas de la conversación ("por indicación de Martin").
- **Sin términos de código en lo que ve el cliente:** nada de funciones, endpoints, commits, tablas, JSON ni "skill".
  Se dice "el asistente virtual", "el sistema de agendamiento", "la página de ingreso", "el dashboard", "SIHOWIN".
  Tampoco se dice "sistema de cotización" (corrección del 23/08).
- **Hechos verificables:** fecha, hora de México, sucursal, canal, qué dijo el bot y qué quedó en SIHOWIN.
  Si algo no se pudo verificar, se dice. Si la causa fue del paciente (otro número) o de la clínica (asistencia sin
  marcar), se explica sin culpar y se pide la acción concreta.
- **Datos de pacientes:** en el correo se usan nombre, sucursal y fecha, porque el cliente los necesita para ubicar el
  caso. Teléfonos o expedientes completos, solo si son indispensables. En este kit y en la documentación interna, nunca.
- **No inventar** lo que el cliente no maneja: p. ej. "ellos no manejan número de expediente" (10/09).

## 1. Correo al cliente

Estructura:

```
Asunto: Respuesta a reporte — <título del reporte del cliente> (ID <engagement>)
        (variantes: "Respuesta a solicitud — …" para peticiones; "Reporte — …" cuando se le pide una decisión)

Buen día <nombre de pila de quien reportó>,      (si la Descripción no trae nombre: "Buen día,")

Concluimos el análisis del caso que nos reportó. Le comparto el resultado.

Lo que ocurrió. <qué pasó, con fecha, hora de México, sucursal y canal>
La causa. <por qué, en lenguaje de negocio>
Corrección aplicada. <qué se cambió; viñetas si son varias cosas>
[Lo que necesitamos de ustedes. <acción concreta del cliente, si aplica>]
[Recomendación. <sugerencia operativa, si aplica>]
[Observamos que la cita ya fue corregida en clínica / que el paciente acudió…]

[Le ofrecemos una disculpa por la afectación (a la paciente).]

Quedo al pendiente de cualquier duda.

Saludos cordiales,
```

- **Etiquetas iniciales:** "Lo que ocurrió.", "La causa.", "Corrección aplicada.", etc. Terminan en punto y van en
  negritas en el correo; el generador de borradores las pone solo.
- **Sin firma:** no se pone nombre ni firma, porque la plantilla de Outlook ya la trae.
- **Extensión:** 220–410 palabras. Viñetas con `* ` y listas con `1. `.
- **Tabla:** solo si aporta (p. ej. médicos por sucursal), con columnas separadas por tabulador.
- **Para quién:** el saludo va a quien levantó el reporte, con el nombre que viene en la Descripción del ticket. Si la
  Descripción no trae nombre, saludo genérico "Buen día," (regla 0h); nunca el nombre del registro de la mesa de
  servicio. Contactos en `01-proyecto-y-cliente.md`. En la
  entrega se indica "Para: Nombre — buzón" para que Martin sepa a quién va, aunque la plantilla ya trae los destinatarios.
- **Engagement equivocado:** si el ID que dieron es incorrecto, se dice cuál es el correcto y se pide que en adelante
  compartan el engagement (10/09).

## 2. Comunicación con cliente

- **Forma:** 1–2 párrafos en **prosa impersonal** ("Se identificó…", "Se ajustó…"), 80–170 palabras.
- **Formato:** sin encabezados, negritas ni viñetas.
- **Contenido:** resume qué pasaba, por qué y qué se corrigió. "No debe de ser muy largo" (31/08).
- **Si el ticket apenas se tomó (acuse) o va en curso (avance):** "como si ya estuviéramos revisando y no que apenas
  vamos a tomar el caso" (22/09). Ejemplo de Martin:
  "Buen día Eduardo, tomamos el caso y lo seguimos revisando, en el transcurso del día te vamos a ir comentando".

## 3. Log técnico (uso interno)

Lo lee el equipo; el cliente no. **Siempre breve** (decisión de Martin, 06/10/2026):
- **Forma:** texto corrido con viñetas simples, **media cuartilla**, que se pegue limpio en el PM.
  Sin tablas, sin `#` y sin negritas.
- **Contenido:**
  - reporte e IDs (engagement, SD/RF/IM si se conocen);
  - "Cuenta cliente 014537945, Llave de Servicio 1-2RJXWO3";
  - síntoma;
  - causa;
  - corrección: qué componente y desde cuándo está en producción;
  - validación en producción;
  - pendientes.
- **Sin** nombres de funciones, rutas de archivo, commits ni tests.
- **Sin** primera persona ni notas de la conversación ("por indicación de Martin").
- **Solo se amplía si Martin lo pide en ese momento** ("puedes especificar en grande").

Antecedente: el 10/09 Martin corrigió un log largo y técnico ("no me gusta como hiciste el log"); el 06/10 confirmó
que se queda breve.

## 4. Comunicación de Validación y Cierre

- **Forma:** prosa **sin encabezados ni negritas**, 120–250 palabras: "hazlo igual que el de comunicación con cliente
  porque los dos lo ve el cliente" (22/09).
- **Contenido:**
  - abre con "Se validó (en los registros de la conversación / del sistema) que…";
  - cuenta la causa y la corrección;
  - **termina siempre con "El cambio se encuentra en producción. El caso queda cerrado por nuestra parte."**
    (decisión de Martin, 06/10/2026; reemplaza la indicación del 31/08 de no mencionar el cierre).
- **Sin cambio que desplegar** (p. ej. el comportamiento era el diseño del sistema): se omite la frase de producción
  y se termina con "El caso queda cerrado por nuestra parte."

## Otros textos que puede pedir (formularios del PM)

| Pieza | Formato |
|---|---|
| **Acuse** al tomar el ticket | 1–2 líneas: "ya estamos revisando el reporte…" |
| **Avance al Cliente** (Service Manager) | **Se hace siempre antes de solucionar** (regla 15/10/2026). Formato abajo |
| **Comentarios de Cierre** | Lo ve el cliente: **muy corto**, 1–2 líneas |
| **Causa Raíz / Solución** | Campos de la pestaña "Causa Raíz" del cierre: una línea cada uno |

## Ejemplo completo (SD0005717044 — videoconsulta con teléfono con espacios, 06/10/2026)

Datos de paciente sustituidos por `[…]`.

**1. Correo al cliente**

```
Para: Carlos Eduardo Hernández Nava — sist2.mex@centrodelacolumnavertebral.com.mx
Asunto: Respuesta a reporte — Acceso a videoconsulta con teléfono registrado con espacios

Buen día Carlos,

Concluimos la atención del caso que nos reportó. Le comparto el resultado.

Lo que ocurría. Para dar acceso a una videoconsulta, la página de ingreso busca el número del paciente en el registro de su videoconsulta. La búsqueda comparaba el número exactamente como estaba guardado. Si el registro tenía espacios, por ejemplo «[tel. con espacios]», no coincidía con el número que escribía el paciente, y la página le indicaba que agendara una cita.

Además, el registro de la videoconsulta guarda su propia copia del teléfono, que no se actualiza al modificar la cita en SIHOWIN. Por eso tampoco funcionó corregirlo desde ahí y fue necesario modificarlo directamente en la base de datos.

Corrección aplicada (en producción desde el 6 de octubre):
* La página de ingreso compara únicamente los 10 dígitos del número, sin importar espacios, guiones, paréntesis o la lada (+52). Aplica tanto a lo que escribe el paciente como al número registrado.
* Si el teléfono se corrige en SIHOWIN, la página también localiza la videoconsulta a partir de las citas del paciente de ese día en adelante, aunque el registro de la videoconsulta conserve el número anterior.
* Las videoconsultas nuevas se registran con el número sin espacios ni lada.

Con esto ya no es necesario corregir el teléfono directamente en la base de datos. Verificamos en producción, con un registro existente, que el número escrito con espacios, con guiones o con lada localiza correctamente la videoconsulta del paciente.

Quedo al pendiente de cualquier duda.

Saludos cordiales,
```

**2. Comunicación con cliente**

> La página de ingreso a videoconsultas buscaba el teléfono del paciente exactamente como estaba guardado, así que
> un registro con espacios no coincidía con el número que escribía el paciente, y la página le pedía agendar una
> cita. El registro de la videoconsulta guarda su propia copia del teléfono, que no cambia al modificar la cita en
> SIHOWIN; por eso fue necesario corregirlo en la base de datos. Se ajustó la búsqueda para comparar solo los 10
> dígitos del número, sin importar espacios, guiones o lada. También localiza la videoconsulta por el teléfono
> corregido en SIHOWIN, y las nuevas videoconsultas se registran con el número limpio.

**3. Log técnico**

> Reporte de Carlos Eduardo Hernández Nava (sist2.mex@), ID jwRqkjR8SBetzxAircRbVw. Cuenta cliente 014537945, Llave
> de Servicio 1-2RJXWO3.
>
> Síntoma: un paciente no podía entrar a su videoconsulta y el portal le pedía agendar cita. Su teléfono tenía
> espacios en el registro de VIDEO_CONSULTA; corregirlo en SIHOWIN no ayudó, porque ese registro guarda su propia
> copia del teléfono, y lo cambiaron directo en la base.
>
> Causa: la búsqueda del portal comparaba el teléfono exacto (con espacios) y el parámetro aceptaba como máximo 15
> caracteres, así que un número con lada y espacios devolvía error.
>
> Corrección (API de citas, en producción desde el 06/10/2026):
> - El portal compara los últimos 10 dígitos sin espacios, guiones, paréntesis, puntos ni "+".
> - Como respaldo, busca por la cita de SIHOWIN de hoy en adelante.
> - Las videoconsultas nuevas se guardan con el teléfono limpio.
>
> Validación en producción (solo lectura): antes, el número con espacios daba "no existe" y con lada daba error.
> Después, los cuatro formatos localizan la videoconsulta en Monterrey (1 a 3.7 s), sin errores en las demás sedes.
>
> Pendientes: ninguno.

**4. Comunicación de Validación y Cierre**

> Se validó que la página de ingreso a videoconsultas no localizaba al paciente cuando su teléfono estaba registrado
> con espacios, porque comparaba el número exactamente como estaba guardado, y que la corrección hecha en SIHOWIN no
> se reflejaba en el registro de la videoconsulta. Se ajustó la búsqueda para comparar solo los 10 dígitos del
> número, sin importar espacios, guiones o lada, y para localizar también la videoconsulta por el teléfono corregido
> en SIHOWIN. Las nuevas videoconsultas se registran con el número limpio. Se verificó en producción que el acceso
> funciona con el número escrito en distintos formatos. El cambio se encuentra en producción. El caso queda cerrado
> por nuestra parte.

## Cómo se entregan en el chat

Se entregan las cuatro piezas seguidas, cada una con su título ("1. Correo al cliente", "2. Comunicación con cliente",
"3. Log técnico", "4. Comunicación de Validación y Cierre"):
- el correo con sus líneas "Para:" y "Asunto:";
- las demás listas para copiar y pegar.

Si Martin los va a pasar a Outlook, los pegará después en bloques "RF…|SD…" o "IM…|SD…" para crear los borradores.

## Avance al Cliente (Service Manager)

Se escribe **antes de aplicar la solución**, en cuanto hay diagnóstico. Martin lo revisa antes de guardarlo.
Es visible al cliente: solo el folio SD, sin RF/IM ni jerga técnica.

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

Ejemplo aprobado (IM0005478937, 15/10/2026):

```
*** Situación actual ***
Revisamos la conversación 1iujp_u6S8KGLo4h0CaTag del 07/10. El asistente sí transfirió al paciente a las 12:39 y dejó el resumen para la recepción de Monterrey, pero el número de WhatsApp al que escribió está ligado al flujo general, que envía las transferencias a la cola general y no a la recepción de la sucursal. Por eso la conversación esperó 15 minutos y se reasignó manualmente a Recepción Monterrey a las 12:55.
*** Próximos pasos ***
Ajustaremos el flujo para que las conversaciones que el asistente transfiere desde ese número lleguen directamente a la recepción de la sucursal que elige el paciente, y revisaremos por qué el asistente lo atendió como paciente de primera vez.
*** Fecha o tiempo estimado de solución ***
Fecha: 17/10/2026 19:00

*** Fecha o tiempo compromiso de siguiente avance al cliente ***
Fecha: 16/10/2026 13:00

*** Nombre de la persona contactada ***
Eduardo Santoyo
cmanager@centrodelacolumnavertebral.com.mx
___________________________________________________________________________
```
