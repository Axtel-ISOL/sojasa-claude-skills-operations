# Kit de soporte Sojasa: skills y documentación

Todo lo necesario para que cualquier agente (Claude Code en otra computadora, otra cuenta de Claude, o una persona)
atienda los tickets del proyecto **Sojasa / Centro de la Columna Vertebral** igual que se viene haciendo con Martin:
- cómo llegan los tickets y cómo se resuelven;
- qué hace cada repo;
- cómo se diagnostica y se despliega;
- cómo se redactan los mensajes al cliente;
- cómo se dejan los correos como borradores en Outlook.

Creado el 06/10/2026 a partir de las sesiones de trabajo de agosto a octubre de 2026.

Desde el 15/12/2026 trae también un plugin **genérico** para documentar tickets en el **Service Manager de Axtel** en
**cualquier proyecto**: `axtel-service-manager` (ver "Para otros proyectos").

## Contenido

```
sojasa-claude-skills/
├── README.md                     este archivo
├── CLAUDE.md                     cómo mantener el kit (para quien lo edite con Claude Code)
├── docs/                         documentación (fuente de verdad)
│   ├── 01-proyecto-y-cliente.md  cliente, sucursales, contactos, arquitectura, reglas de negocio, glosario
│   ├── 02-repos.md               los repos, ramas, despliegue y accesos
│   ├── repos/                    un documento por repo (db_sojasa, sojasa-zcc, dashboard, campañas, agendador)
│   ├── 03-forma-de-trabajo.md    cómo llegan los tickets, frases de Martin, ciclo de un ticket, quién hace qué
│   ├── 04-entregables.md         los 4 mensajes al cliente: formato, reglas y ejemplo
│   ├── 05-diagnostico.md         Zoom (archivos y API), logs de Azure, endpoints de lectura, trampas
│   ├── 06-zoom-ai-studio.md      editar, exportar e importar skills de los agentes virtuales
│   ├── 07-despliegue.md          cómo llega cada repo a producción y cómo se verifica
│   ├── 08-reglas.md              lo que nunca se hace y lo que siempre se hace
│   ├── 09-historial-y-pendientes.md   tickets atendidos y pendientes abiertos
│   └── 10-service-manager.md     documentar tickets en el Service Manager (genérica, cualquier proyecto)
├── plugins/
│   ├── sojasa-soporte/           plugin con las skills del proyecto Sojasa
│   │   ├── .claude-plugin/plugin.json
│   │   └── skills/<skill>/SKILL.md (+ scripts/ y references/)
│   └── axtel-service-manager/    plugin genérico: documentar tickets en el Service Manager
│       └── skills/documentar-tickets-sm/  SKILL.md, scripts/, references/ y perfiles/ (uno por proyecto)
├── .claude-plugin/marketplace.json   marketplace local "sojasa" (para instalar como plugin)
└── scripts/
    ├── instalar.sh               instala las skills en ~/.claude/skills o en un repo (--plugin para uno solo)
    ├── empaquetar.sh             genera zips en dist/ (otra cuenta, Claude.ai, compartir)
    └── sincronizar_referencias.sh  copia docs/ a references/ de cada skill
```

## Skills

| Skill | Cuándo se usa |
|---|---|
| `sojasa-contexto` | Al empezar cualquier trabajo del proyecto: cliente, repos, reglas |
| `sojasa-resolver-ticket` | Martin pega un ticket ("vamos con el siguiente reporte"): flujo completo de principio a fin |
| `sojasa-diagnostico` | Reconstruir qué hizo el bot o la API: transcript/tracing, API de Zoom, logs de Azure, endpoints de lectura |
| `sojasa-zoom-ai-studio` | Cambiar instrucciones o herramientas de un agente de Zoom y sincronizar `sojasa-zcc` |
| `sojasa-despliegue` | Preparar la entrega (GitHub vs Zoom), comandos de git y verificación en producción |
| `sojasa-entregables` | Redactar Correo, Comunicación con cliente, Log técnico y Validación y Cierre |
| `sojasa-reporte` | Dada la fecha de un reporte: todas las llamadas y chats del bot de ese día desde la API de Zoom, cruzados con los logs de la API; estadística del día y porcentaje que representan los casos reportados, con criterio para clasificarlos |
| `sojasa-correos-outlook` | Crear los correos como **borradores** en Outlook con "Plantilla SOJASA" (nunca enviarlos) |
| `documentar-tickets-sm` (plugin `axtel-service-manager`) | "Documentar" en el Service Manager: actividades, asistente, En validación por cliente, cierre y Avance al Cliente. Para Sojasa usa el perfil `sojasa` |

Cada skill funciona sola: trae sus `references/` (copias de `docs/`) y sus scripts.

## Para otros proyectos: documentar en el Service Manager

El plugin `axtel-service-manager` sirve para cualquier proyecto o cliente cuyos tickets (IM, RF, PM) se lleven en el
Service Manager de Axtel. No trae nada de Sojasa en los scripts. Lo que cambia por persona y por proyecto va en dos
archivos.

1. **Instalarlo:**
   - **Solo este plugin:**
     ```bash
     claude plugin marketplace add <ruta o org/repo del kit>
     ```
     ```bash
     claude plugin install axtel-service-manager@sojasa
     ```
   - **O por copia:**
     ```bash
     ./scripts/instalar.sh --plugin axtel-service-manager
     ```
2. **Tu configuración**, una vez por persona: `~/.config/documentar-sm/usuario.env`, a partir de
   `perfiles/usuario.ejemplo.env`. Lleva:
   - tu usuario del SM;
   - el proyecto por defecto;
   - de dónde salen los textos: Notas de la Mac o una carpeta de archivos.
3. **El perfil de tu proyecto**, una vez por proyecto: `perfiles/<proyecto>.env`, a partir de `perfiles/plantilla.env`.
   Lleva:
   - el cliente como aparece en el Título;
   - la trayectoria y los elementos del asistente, copiados exactos del SM;
   - los contactos del catálogo con correo y teléfono.

   Dónde guardarlo:
   - en el kit, para compartirlo con el equipo;
   - o en `~/.config/documentar-sm/perfiles/`, solo para ti.
4. **Pedirle a Claude "documenta el IM…"**:
   - la skill carga la configuración;
   - si falta algo, pregunta y arma los archivos;
   - sigue `docs/10-service-manager.md`.

Requisitos: macOS con zsh, Python 3 y `cmux` (su navegador integrado, con la sesión del SM iniciada por la persona).

## Instalación

### Claude Code en otra computadora

1. Copiar esta carpeta a `~/Developer/axtel/axte-v2/sojasa-claude-skills` (o clonarla si se versiona en git).
2. Instalar las skills:
   - **Opción A (recomendada):**
     ```bash
     ./scripts/instalar.sh
     ```
     Las copia a `~/.claude/skills/` y quedan disponibles en todas tus sesiones. Con `--link` se usan enlaces y se
     actualizan solas al editar el kit. Con `--proyecto <ruta del repo>` se instalan solo en ese repo.
   - **Opción B (como plugin):**
     ```bash
     claude plugin marketplace add ~/Developer/axtel/axte-v2/sojasa-claude-skills
     ```
     ```bash
     claude plugin install sojasa-soporte@sojasa
     ```
     Si el kit se sube a un repo privado de GitHub, se agrega con `claude plugin marketplace add <org>/<repo>` y se
     actualiza con `claude plugin update sojasa-soporte@sojasa`.
3. Abrir una sesión nueva de Claude Code: las skills aparecen al escribir `/` (p. ej. `/sojasa-resolver-ticket`) y
   Claude también las usa solo cuando el tema coincide.

**Lo que necesita la máquina** (detalle en `docs/02-repos.md`):
- los 5 repos clonados en `~/Developer/axtel/axte-v2/`;
- `gh` y `az` con sesión iniciada (suscripción COLABORACION-DESARROLLOS-PROD-01-ALESTRA-AI);
- Python 3.11, y Node 22 + pnpm;
- navegador con sesión en Zoom (subcuenta SOJASA MEXICO SC) y en Outlook.

### Otra cuenta de Claude (Claude.ai) o para compartir

```bash
./scripts/empaquetar.sh
```

Genera en `dist/`:
- `dist/skills/<skill>.zip`: cada skill por separado, para subirla en la sección de Skills de la configuración.
- `dist/sojasa-soporte-plugin.zip`: el plugin completo, si la cuenta admite subir plugins.
- `dist/sojasa-claude-skills.zip`: el kit entero, para llevarlo a otra computadora.

En Claude.ai no hay acceso a la terminal ni al navegador de Martin. Ahí las skills sirven sobre todo para redactar
entregables, revisar transcripts y explicar el sistema. Diagnosticar y desplegar requiere Claude Code con los repos y
los accesos.

### Otro agente (no Claude)

Todo es markdown. Leer en este orden:
1. `docs/08-reglas.md`;
2. `docs/03-forma-de-trabajo.md`;
3. `docs/01-proyecto-y-cliente.md`;
4. lo demás según la tarea.

Los `SKILL.md` son las recetas paso a paso.

## Mantenimiento

- **Perfiles de proyecto** (`plugins/axtel-service-manager/skills/documentar-tickets-sm/perfiles/*.env`):
  - son datos que leen los scripts y se editan ahí mismo;
  - no llevan secretos ni datos de usuarios finales.

- **La fuente de verdad es `docs/`:**
  1. editar ahí;
  2. correr `./scripts/sincronizar_referencias.sh`, que actualiza los `references/` de cada skill;
  3. si se instaló por copia, reinstalar.
- **Al cerrar un ticket**, agregarlo a `docs/09-historial-y-pendientes.md`. Al aprender una regla o técnica nueva,
  agregarla al documento que corresponda.
- **Versionarlo en git** (p. ej. un repo privado en Axtel-ISOL) permite llevarlo a otras computadoras e instalarlo
  como plugin desde GitHub.

## Qué NO contiene

- **Secretos:** ni contraseñas, tokens o client secrets; solo nombres de variables y cómo leerlas sin imprimirlas.
- **Datos de pacientes.**
- **Sí contiene** nombres de recursos de Azure, hosts, IDs de engagement de tickets y contactos del cliente, que hacen
  falta para trabajar. Trátalo como material interno.
