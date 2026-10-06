---
name: sojasa-contexto
description: Contexto base del proyecto Sojasa / Centro de la Columna Vertebral (cliente de Axtel/Alestra) — sucursales, contactos, cómo funciona el agente virtual de Zoom, para qué sirve cada repo y las reglas que nunca se rompen. Úsala al empezar cualquier trabajo del proyecto Sojasa o cuando haya dudas de qué repo, ambiente o regla aplica.
---

# Proyecto Sojasa: contexto base

Lee primero `references/08-reglas.md` (reglas de trabajo) y luego lo que necesites:
- `references/01-proyecto-y-cliente.md`: cliente, sucursales, contactos, arquitectura, reglas de negocio, glosario;
- `references/02-repos.md` y `references/repos/*.md`: cada repo a detalle.

## En 30 segundos

- **Cliente:** SOJASA MEXICO SC (Centro de la Columna Vertebral), 6 clínicas: `mixcoac`, `satelite`, `guadalajara`,
  `monterrey`, `puebla`, `queretaro`.
  - Cuenta cliente 014537945, Llave de Servicio 1-2RJXWO3.
- **Soporte:** Martin De La Torre Vázquez (Axtel/Alestra). Habla en español; trabaja un ticket a la vez.
- **Solución:** agentes virtuales de **Zoom** (voz, WhatsApp, chat web, Facebook/Instagram) que agendan en **SIHOWIN**
  a través de la **API de citas `db_sojasa`**. Además hay un **dashboard**, un servicio de **campañas** y un
  **agendador web**.
- **Repos** (`~/Developer/axtel/axte-v2/`, GitHub Axtel-ISOL):

  | Repo | Qué es | Rama de producción |
  |---|---|---|
  | `db_sojasa` | API de citas | `produccion-verdadera` |
  | `sojasa-zcc` | respaldo de las skills y flujos de Zoom | `main` (se importa a mano) |
  | `sojasa-omnichannel-platform` | dashboard | `prod` |
  | `sojasa-outbound-campaigns-nuevo` | campañas | `prod` |
  | `agendamiento-virtual-sojasa` | agendador web | `prod` |

  ⚠️ Nunca usar el clon viejo `sojasa-outbound-campaigns` (sin `-nuevo`).

## Reglas que nunca se rompen (resumen)

1. No ejecutar campañas ni nada que llame, mande WhatsApp/correo o suba contactos a Zoom.
2. No usar "Depurar" en Zoom (crea citas reales). No prender/apagar skills ni publicar: eso lo hace Martin.
3. No hacer push. Se le dan a Martin los comandos de git, sin Co-Authored-By.
4. Al cliente solo el folio **SD…**; RF…/IM… son internos.
5. No enviar correos: solo borradores.
6. No iniciar sesión, no escribir contraseñas, no imprimir secretos. No meter datos de pacientes en documentación.
7. Todo cambio en Zoom se replica en `sojasa-zcc` en el mismo turno.
8. Entregar separado por destino (GitHub / Zoom), con el orden de aplicación.

## Reglas de negocio que más importan

- **2a vez sin costo:** asistió (`ACUDIO_PAC=1`), misma especialidad, últimos 90 días, misma sede. Si no se marcó la
  asistencia, se registra como 1a vez.
- **Paciente = teléfono** desde el que se comunica. Con otro número no se ve su historial.
- **Promociones** solo si el paciente las menciona. El bot debe mandar el código al agendar.
- **Médicos sin correo** no aparecen. **Tratamiento** (terapias, infiltraciones) se transfiere a recepción.

Para el flujo completo de un ticket usa la skill `sojasa-resolver-ticket`.
