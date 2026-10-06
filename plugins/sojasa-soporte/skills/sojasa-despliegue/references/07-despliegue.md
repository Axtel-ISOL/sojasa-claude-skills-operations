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
| `sojasa-omnichannel-platform` | `prod` | `deploy.yml` → ACR `sojasaregistry` → `app-omnichannel-sojasa` (`rg-sojasa-prod`); smoke `/api/health`. **No corre lint/tests** | correr `pnpm lint && pnpm typecheck && pnpm test` antes; revisión nueva; abrir la sección en el navegador |
| `sojasa-outbound-campaigns-nuevo` | `prod` | workflow `sojasa-outbound-campaigns-AutoDeployTrigger-*.yml` → `sojasa-outbound-campaigns` (`rg-zva-api-sojasa`) | `GET /health` y `/status?job=…` (solo lectura). ⚠️ Un redeploy puede disparar la Campaña 2 si `AUTO_HUBSPOT_ENABLED=true` |
| `agendamiento-virtual-sojasa` | `prod` | workflow `app-zva-app-sojasa-AutoDeployTrigger-*.yml` → `az acr build` → `app-zva-app-sojasa` (`rg-zva-api-sojasa`) | abrir el agendador y revisar el cambio (p. ej. la foto del médico) |
| `sojasa-zcc` | `main` | nada (respaldo) | `git status` limpio y JSON idéntico a lo exportado de Zoom |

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
| `app-omnichannel-sojasa` | `--0000061` | `502b288` |
| | `--0000062` | `ad2c441` (06/10/2026) |
| `sojasa-outbound-campaigns` | `--0000115` | `1020226` |

Para validar una revisión nueva en los logs, filtrar por `RevisionName_s` (no solo por hora): la réplica vieja sigue
contestando unos minutos.

## Problemas conocidos

- **`gh run list` sin `--repo`** puede mostrar runs de otro remoto (el clon viejo). Siempre `--repo Axtel-ISOL/<repo>`.
- **GitHub Actions caído o lento:** Martin vigila; no insistir ("ahorita no te esfuerces en correr los jobs").
- **Commit vacío para forzar un deploy:** sirve si se perdió el webhook (p. ej. `ca84ba9` en el dashboard).
  También existe `workflow_dispatch`.
- **Dashboard local:** puerto 3000 ocupado → `PORT=3005`. "Cannot find package nunjucks" → `pnpm install --frozen-lockfile`.
- **`.claude/launch.json` temporal:** si se crea para levantar el dashboard, borrarlo al terminar.
- **Builds amd64 en la Mac:** no hay Docker, pero sí Podman (`podman build --platform linux/amd64`).
- **Imagen base:** Debian 11 dejó de tener paquetes (404 de apt); las imágenes se migraron a bookworm y Python 3.11.
- **Dos Container Apps `app-omnichannel-sojasa`:** la vigente está en `rg-sojasa-prod`; la de `rg-zva-api-sojasa` es una
  copia vieja (imagen del 24/07). Fijarse en el resource group.
