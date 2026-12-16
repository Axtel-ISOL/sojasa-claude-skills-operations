# Cómo mantener este kit

Este directorio es el kit de skills y documentación del proyecto Sojasa (ver `README.md`).

- **Dos plugins:**
  - `plugins/sojasa-soporte` (proyecto Sojasa);
  - `plugins/axtel-service-manager` (documentar en el Service Manager, **genérico**).
- **El plugin genérico no lleva datos de un proyecto** en `SKILL.md` ni en `scripts/`:
  - lo de cada proyecto va en `skills/documentar-tickets-sm/perfiles/<proyecto>.env`;
  - lo de cada persona va en `~/.config/documentar-sm/usuario.env`, fuera del kit.
- **La fuente de verdad es `docs/`.** Los `plugins/*/skills/*/references/` son copias generadas.
  - No editarlas a mano.
  - Después de cambiar `docs/`, correr `./scripts/sincronizar_referencias.sh`.
- **SKILL.md:**
  - concisos (receta paso a paso + reglas);
  - el detalle va en `docs/`;
  - el frontmatter lleva `name` (igual al nombre de la carpeta) y una `description` que diga **cuándo** usarla.
- **Scripts de una skill** en `skills/<skill>/scripts/`:
  - `generar_correos.py` (correos → HTML de borradores);
  - `outlook_helpers.js` (llenar la plantilla de Outlook);
  - `zoom_helpers.js` y `huella_skill.py` (Zoom AI Studio).
- **Prohibido escribir en el kit:**
  - secretos;
  - datos de pacientes (nombres, teléfonos, expedientes);
  - IDs internos RF/IM asociados a textos para el cliente.
- **Al cerrar un ticket:** agregar una fila a `docs/09-historial-y-pendientes.md` y quitar el pendiente si se resolvió.
- **Idioma:** todo en español.
