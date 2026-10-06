---
name: sojasa-despliegue
description: Cómo se sube a producción cada pieza de Sojasa (API db_sojasa, dashboard, campañas, agendador web, skills de Zoom) — ramas, workflows, Container Apps, los comandos de git que se le dan a Martin y cómo verificar el despliegue. Úsala al terminar un cambio para preparar la entrega, o cuando Martin diga "ya lo subí" / "ya lo publiqué".
---

# Despliegue y entrega de cambios

Detalle en `references/07-despliegue.md`; repos en `references/02-repos.md` y `references/repos/*.md`.

## Quién hace qué

- **Claude:** prepara el cambio, corre las pruebas, le da a Martin los comandos de git y verifica en producción.
- **Martin:** hace commit y push, vigila GitHub Actions y publica en Zoom (y prende o apaga skills).

## Entrega (siempre separada por destino y en orden)

1. **API db_sojasa → GitHub** (rama `produccion-verdadera`): archivos y comandos.
2. **Skills → Zoom:** agente por agente, qué skill quedó en borrador y cuál apagar.
3. **sojasa-zcc → GitHub** (rama `main`): comandos del respaldo.
4. **Dashboard / campañas / agendador → GitHub** (rama `prod`), si aplica.

La API va primero si las skills mandan parámetros nuevos.

Comandos en bloques separados:

```bash
cd ~/Developer/axtel/axte-v2/<repo>
```
```bash
git add <rutas explícitas>
```
```bash
git commit -m "fix: <qué cambia para el usuario> (<engagement o SD>)"
```
```bash
git push origin <rama>
```

Mensaje en español, sin Co-Authored-By, sin `git add -A`.

## Verificar

| Repo | Verificación |
|---|---|
| **db_sojasa** | 1. `gh run watch <id> --repo Axtel-ISOL/db_sojasa --exit-status`<br>2. `az containerapp revision list -n app-zva-api-sojasa-production -g rg-sojasa-prod -o table`<br>3. Logs del primer caso real (Log Analytics) |
| **Dashboard** | Antes del push: `pnpm lint && pnpm typecheck && pnpm test` (el deploy no los corre). Después: revisión nueva de `app-omnichannel-sojasa` y abrir la sección |
| **Campañas** | Solo `GET /health` y `/status`. ⚠️ Un redeploy puede disparar la Campaña 2 si `AUTO_HUBSPOT_ENABLED=true`: avisar a Martin antes |
| **Zoom** | Cada agente dice "Publicado" y la versión vieja está apagada. Probar con una conversación nueva: las que ya estaban abiertas siguen con la versión anterior |

Si GitHub Actions está lento o caído, Martin lo vigila. No insistir.
