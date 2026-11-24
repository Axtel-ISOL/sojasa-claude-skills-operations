<!-- Copia de docs/07-despliegue.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/07-despliegue.md y vuelve a correr el script. -->

# Cómo llega cada cambio a producción

**Regla:** Claude prepara el cambio y le da a Martin los comandos. **Martin hace commit y push** y vigila GitHub
Actions. **Martin publica en Zoom.** Después, Claude verifica en producción.

## Entrega separada por destino

Al terminar un cambio, el resumen va en bloques, en el orden en que deben aplicarse:

1. **API db_sojasa → GitHub:** archivos tocados y los comandos.
2. **Skills → Zoom:** agente por agente, qué skill quedó nueva o editada (en borrador) y cuál apagar.
3. **Repo sojasa-zcc → GitHub:** comandos del respaldo.
4. **Dashboard / campañas / agendador → GitHub**, si aplica.

**La API va primero** si las skills nuevas mandan parámetros que el endpoint todavía no acepta.
Si con una parte basta para cerrar el caso reportado, se dice.

## Comandos de git que se le dan a Martin

En bloques separados para que pueda correrlos uno por uno:

```bash
cd ~/Developer/axtel/axte-v2/db_sojasa
```
```bash
git add app/api/routes/video_consulta.py app/services/video_consulta_service.py tests/test_video_consulta_telefono.py
```
```bash
git commit -m "fix: el portal de videoconsulta encuentra al paciente aunque el teléfono tenga espacios, guiones o lada (jwRqkjR8SBetzxAircRbVw)"
```
```bash
git push origin produccion-verdadera
```

- **Mensaje:** español, `fix:`/`feat:`/`backup:`/`diag:`/`chore:`, qué cambia para el usuario y, al final, el ID del
  reporte entre paréntesis (engagement de 22 caracteres o SD).
- **Sin `Co-Authored-By`** ni atribución.
- **`git add` con rutas explícitas**, nunca `git add -A`: los repos tienen archivos sin versionar que no deben subirse.

## Por repo

| Repo | Rama | Qué dispara | Cómo verificar |
|---|---|---|---|
| `db_sojasa` | `produccion-verdadera` | `.github/workflows/deploy.yml` → GHCR → `az containerapp update` sobre `app-zva-api-sojasa-production` (`rg-sojasa-prod`). **No corre tests** | 1) correr `python -m pytest` local; 2) `gh run list --repo Axtel-ISOL/db_sojasa --limit 3`, `gh run watch <id> --repo Axtel-ISOL/db_sojasa --exit-status`; 3) `az containerapp revision list -n app-zva-api-sojasa-production -g rg-sojasa-prod -o table`; 4) logs del primer caso real |
| `db_sojasa` (sandbox) | `dev` (antes `prod`) | El mismo workflow, en la versión propia de `dev` (`merge=ours`) → `app-zva-api-sojasa` (`rg-zva-api-sojasa`). Para igualarlo a producción: merge de `produccion-verdadera` en `dev` | `gh run watch <id>`; `az containerapp revision list -n app-zva-api-sojasa -g rg-zva-api-sojasa -o table`; `GET /docs` |
| `sojasa-omnichannel-platform` | `prod` | `deploy.yml` → ACR `sojasaregistry` → `app-omnichannel-sojasa` (`rg-sojasa-prod`); smoke `/api/health`. **No corre lint/tests** | correr `pnpm lint && pnpm typecheck && pnpm test` antes; revisión nueva; abrir la sección en el navegador |
| `sojasa-outbound-campaigns-nuevo` | `prod` | workflow `sojasa-outbound-campaigns-AutoDeployTrigger-*.yml` → `sojasa-outbound-campaigns` (`rg-zva-api-sojasa`) | `GET /health` y `/status?job=…` (solo lectura). ⚠️ Un redeploy puede disparar la Campaña 2 si `AUTO_HUBSPOT_ENABLED=true` |
| `agendamiento-virtual-sojasa` | `prod` | workflow `app-zva-app-sojasa-AutoDeployTrigger-*.yml` → `az acr build` → `app-zva-app-sojasa` (`rg-zva-api-sojasa`) | abrir el agendador y revisar el cambio (p. ej. la foto del médico) |
| `sojasa-zcc` | `main` | nada (respaldo) | `git status` limpio y JSON idéntico a lo exportado de Zoom |

## Correr la API y el dashboard en local (solo bases de pruebas)

Martin, 23/10/2026: en local **solo bases de pruebas, no se tocan datos de producción** (ni SIHOWIN ni formularios de
producción, ni Zoom, Meta, HubSpot, correo o Authentik). Con el túnel SQL abierto
(127.0.0.1:1433–1438, lo abre Martin):

```bash
./scripts/levantar_local_pruebas.sh            # API http://127.0.0.1:8010/docs · dashboard http://localhost:3010
./scripts/levantar_local_pruebas.sh detener
```

- El script no edita los `.env`. Fuerza por variables de entorno:
  - las bases de pruebas por sede: `pruebas`, salvo Guadalajara `prueba` y Puebla `PRUEBA`, también para
    `formularios`, que no tiene copia de pruebas (la de ese nombre es de producción); si alguna no es de pruebas, aborta;
  - credenciales vacías de Zoom, Meta, HubSpot, correo y Authentik (las pantallas que dependen de ellos fallan en local);
  - el túnel para las seis sedes (el `.env` del dashboard trae la IP pública de Satélite);
  - el dashboard escribe en la API local y no envía WhatsApp.
- Puertos 8010 y 3010: el 8000 y el 3000 los usan otros proyectos de la Mac.
- La API necesita `ODBCSYSINI=/opt/homebrew/etc`: el Python de Anaconda no ve el driver 18 de Homebrew.
- Al dashboard se entra con "Entrar como Dev" (`DEV_AUTH_BYPASS`).
- **Pendiente:**
  - Satélite no conecta: el túnel da "Protocol error in TDS stream".
  - Lo que la API lee de `formularios` (rutas de actividades y médicos, caché de catálogos) puede fallar en local si esas
    tablas no están en las bases de pruebas.
  - Las bases de pruebas traen pocos datos: el calendario sale casi vacío.

## Zoom (agentes virtuales)

1. Claude edita o importa la skill: queda en **borrador** y el agente muestra el botón azul "Publicar".
2. Martin **publica** y, si hay versión nueva, **apaga la vieja** (el clasificador de permisos no deja a Claude tocar
   interruptores).
3. Claude verifica que cada agente diga **"Publicado"** y que la skill vieja esté apagada.
4. Las conversaciones que empezaron antes de publicar siguen con la versión anterior: probar con una conversación nueva.

## Revisiones recientes (referencia)

| Container App | Revisión | Commit |
|---|---|---|
| `app-zva-api-sojasa-production` | `--0000081` | `6045cda` |
| | `--0000082` | `f2da3e4` |
| | `--0000085` | `c2ed1c6` |
| | `--0000086` | `9667d57` |
| | `--0000087` | `369667d` |
| | `--0000088` | `b60c9f0` (06/10/2026) |
| | `--0000089` | `1d3a5a5` (15/10/2026) |
| | `--0000090` | `1b01eba` (16/10/2026) |
| | `--0000091` | `e7349a3` (19/10/2026 01:02, referidores activos) |
| | `--0000092` | `a4b2df8` (19/10/2026 01:29, cancelación busca en otras sedes) |
| | `--0000093` | `53c2b93` (19/10/2026 02:45, código de promo tolerante) |
| | `--0000094` | `e809753` (19/10/2026 12:55, montos "3.99", "precio especial" y anuncios como señal de promo) |
| | `--0000095` | `7805eb4` (20/10/2026 13:03, política `PROMO_DEFAULT_PRIMERA_VEZ` + `/system/sites/{site}/tipos-cita`) |
| | `--0000096` | misma imagen; `az containerapp update --set-env-vars PROMO_DEFAULT_PRIMERA_VEZ=true` (20/10/2026 13:18, política encendida por Martin) |
| | `--0000097` | `829957a` (20/10/2026 13:19, tipo SIHOWIN por precio cuando el bridge del dashboard no lo trae; conserva `PROMO_DEFAULT_PRIMERA_VEZ=true`) |
| `app-omnichannel-sojasa` | `--0000061` | `502b288` |
| | `--0000064` | `7b19714` (19/10/2026 01:30, envío masivo responde 202 y panel "Últimos envíos") |
| | `--0000062` | `ad2c441` (06/10/2026) |
| | (15/10/2026) | `edb9f52` |
| `sojasa-outbound-campaigns` | `--0000115` | `1020226` |

Para validar una revisión nueva en los logs, filtrar por `RevisionName_s` (no solo por hora): la réplica vieja sigue
contestando unos minutos.

## Problemas conocidos

- **`gh run list` sin `--repo`** puede mostrar runs de otro remoto (el clon viejo). Siempre `--repo Axtel-ISOL/<repo>`.
- **`git push` responde `Repository not found` (15/10/2026):** git tomaba la cuenta guardada en el Llavero de macOS
  (`osxkeychain`), que no tiene acceso a la organización Axtel-ISOL; GitHub contesta "not found" en vez de "sin permiso".
  `gh` sí tenía la cuenta correcta (`gh api` funcionaba). Arreglo de una sola vez, lo corre Martin: `gh auth setup-git`
  (git usa las credenciales de `gh`). Alternativa por push: `git -c credential.helper= -c 'credential.helper=!gh auth git-credential' push …`.
  Los commits locales quedan bien; después de un push, confirmar que llegó (`gh run list --repo Axtel-ISOL/<repo>`).
  **19/10/2026, volvió a pasar:** `gh` tiene dos cuentas (`martin-vazquez_innova`, sin acceso a Axtel-ISOL, y `martinDTV`) y la
  activa era la de Innova, así que hasta el ayudante de `gh` daba "not found". Diagnóstico: `gh auth status` y
  `printf 'protocol=https\nhost=github.com\n\n' | git credential fill | grep username`. Arreglo: `gh auth switch --user martinDTV`
  y luego `gh auth setup-git` (deja `credential.helper=` vacío + `!gh auth git-credential` para github.com, por encima del
  `osxkeychain` de `/opt/homebrew/etc/gitconfig`). Si Martin vuelve a usar la cuenta de Innova para otra cosa, el push a
  Axtel-ISOL fallará igual: cambiar de cuenta con `gh auth switch` antes de empujar.
- **Variable `PROMO_DEFAULT_PRIMERA_VEZ`** (db_sojasa, 20/10/2026): política de promo por defecto en primera vez sin
  código. Apagada por defecto; se enciende sin redesplegar con
  `az containerapp update -n app-zva-api-sojasa-production -g rg-sojasa-prod --set-env-vars PROMO_DEFAULT_PRIMERA_VEZ=true`
  (crea una revisión nueva). Encenderla solo con la confirmación del cliente de que el beneficio aplica a todo paciente nuevo.
- **GitHub Actions caído o lento:** Martin vigila; no insistir ("ahorita no te esfuerces en correr los jobs").
- **Commit vacío para forzar un deploy:** sirve si se perdió el webhook (p. ej. `ca84ba9` en el dashboard).
  También existe `workflow_dispatch`.
- **Dashboard local:** puerto 3000 ocupado → `PORT=3005`. "Cannot find package nunjucks" → `pnpm install --frozen-lockfile`.
- **`.claude/launch.json` temporal:** si se crea para levantar el dashboard, borrarlo al terminar.
- **Builds amd64 en la Mac:** no hay Docker, pero sí Podman (`podman build --platform linux/amd64`).
- **Imagen base:** Debian 11 dejó de tener paquetes (404 de apt); las imágenes se migraron a bookworm y Python 3.11.
- **Dos Container Apps `app-omnichannel-sojasa`:** la vigente está en `rg-sojasa-prod`; la de `rg-zva-api-sojasa` es una
  copia vieja (imagen del 24/07). Fijarse en el resource group.

