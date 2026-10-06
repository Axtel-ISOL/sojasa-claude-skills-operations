<!-- Copia de docs/02-repos.md generada por scripts/sincronizar_referencias.sh. No editar aquí: edita docs/02-repos.md y vuelve a correr el script. -->

# Repos del proyecto

Todos viven en `~/Developer/axtel/axte-v2/` y en GitHub bajo la organización **Axtel-ISOL**.
El detalle de cada uno está en `repos/<nombre>.md`.

| Repo (carpeta local) | Para qué sirve | Rama de producción | Cómo llega a producción | Destino |
|---|---|---|---|---|
| `db_sojasa` | **API de citas** que usan los bots, el portal de video, el dashboard, las campañas y el agendador web; lee y escribe SIHOWIN | `produccion-verdadera` | Push → GitHub Actions (GHCR) | Container App `app-zva-api-sojasa-production` (`rg-sojasa-prod`) |
| `sojasa-zcc` | **Respaldo de Zoom:** export de skills, orientaciones y flujos de los agentes | `main` | No se despliega: se edita o importa a mano en Zoom y se publica | Zoom AI Studio / Contact Center (subcuenta SOJASA MEXICO SC) |
| `sojasa-omnichannel-platform` | **Dashboard "SOJASA ADMIN"**: citas, timeline del paciente, campañas, videoconsultas, grabaciones, consumos, permisos | `prod` | Push → GitHub Actions (ACR `sojasaregistry`) | Container App `app-omnichannel-sojasa` (`rg-sojasa-prod`) |
| `sojasa-outbound-campaigns-nuevo` | **Campañas:** llamadas de confirmación (Campaña 1), HubSpot, WhatsApp masivo, confirmaciones y recordatorios, correo, reconciliación | `prod` | Push → GitHub Actions | Container App `sojasa-outbound-campaigns` (`rg-zva-api-sojasa`) |
| `agendamiento-virtual-sojasa` | **Agendador web** público de citas (fotos de médicos) | `prod` | Push → GitHub Actions (`az acr build`) | Container App `app-zva-app-sojasa` (`rg-zva-api-sojasa`) |

## Repos que NO se usan

- **`sojasa-outbound-campaigns`** (sin `-nuevo`): clon viejo del mismo remoto, atrasado. No trabajar ni hacer commit ahí.
- **`ios-office-dashboard`:** otro cliente (IOS Office). Panel de colas de Zoom Contact Center en la misma cuenta
  principal de Zoom. No tiene que ver con citas de Sojasa.

## Hosts de producción

| Servicio | URL |
|---|---|
| API de citas | `https://app-zva-api-sojasa-production.livelyglacier-e781e576.eastus.azurecontainerapps.io` (Swagger `/docs`) |
| Campañas | `https://sojasa-outbound-campaigns.victoriouscoast-8d300701.eastus.azurecontainerapps.io` |
| Dashboard | Container App `app-omnichannel-sojasa` (`rg-sojasa-prod`); obtener el FQDN con `az containerapp show` |
| Zoom (consola) | `https://alestra-mx.zoom.us/ai-studio/virtual-agent/agents` (subcuenta SOJASA MEXICO SC) |

## Accesos que se necesitan en una máquina nueva

- **Repos:** los cinco clonados en `~/Developer/axtel/axte-v2/`, con la rama de producción de cada uno.
- **`gh`:** con sesión iniciada en la organización Axtel-ISOL. Usar siempre `--repo Axtel-ISOL/<repo>`.
- **`az`:** con sesión iniciada en la suscripción **COLABORACION-DESARROLLOS-PROD-01-ALESTRA-AI**. Se usa para:
  - logs (Log Analytics);
  - revisiones de Container Apps;
  - leer credenciales de Zoom sin imprimirlas.
- **Navegador:** con sesión en Zoom (subcuenta SOJASA MEXICO SC) y en Outlook. Las sesiones las inicia Martin.
- **Python 3.11** para db_sojasa; **Node 22 + pnpm** para el dashboard y el agendador.
