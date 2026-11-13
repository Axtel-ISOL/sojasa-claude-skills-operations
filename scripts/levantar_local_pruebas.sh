#!/bin/bash
# Levanta en local la API db_sojasa (puerto 8010) y el dashboard (puerto 3010) SOLO contra las bases de PRUEBAS
# (Martin, 23/10/2026: "no toquemos producción" / "no toques datos de producción"): SIHOWIN y formularios de pruebas
# y sin credenciales de Zoom, Meta, HubSpot, correo ni Authentik. Requiere el túnel SQL abierto (127.0.0.1:1433–1438).
# No modifica los .env de los repos: los nombres de base, hosts y banderas se fuerzan con variables de entorno,
# que ganan sobre el .env (load_dotenv y Nuxt no las sobrescriben).
# Uso: ./scripts/levantar_local_pruebas.sh [detener]
AXTE=~/Developer/axtel/axte-v2
LOG=/tmp/sojasa-local; mkdir -p "$LOG"

detener() {
  for p in 8010 3010; do for pid in $(lsof -nP -tiTCP:$p -sTCP:LISTEN); do kill "$pid"; done; done
  pkill -f "uvicorn main:app --host 127.0.0.1 --port 8010" 2>/dev/null
  pkill -f "nuxt dev --port 3010" 2>/dev/null
  sleep 2
}
detener
[ "$1" = "detener" ] && { echo "detenidos"; exit 0; }

# Bases de pruebas por sede (Guadalajara: prueba; Puebla: PRUEBA) y túnel local para las seis, Satélite incluido.
export SATELITE_SIHOWIN_DB=pruebas MIXCOAC_SIHOWIN_DB=pruebas GUADALAJARA_SIHOWIN_DB=prueba
export MONTERREY_SIHOWIN_DB=pruebas PUEBLA_SIHOWIN_DB=PRUEBA QUERETARO_SIHOWIN_DB=pruebas
i=1433
for s in SATELITE MIXCOAC GUADALAJARA MONTERREY PUEBLA QUERETARO; do
  export ${s}_DB_HOST=127.0.0.1 ${s}_DB_PORT=$i; i=$((i+1))
  # "formularios" no tiene copia de pruebas (la comparte producción): se apunta a la misma base de pruebas.
  v=${s}_SIHOWIN_DB; export ${s}_FORMULARIOS_DB="${!v}"
done
# Legado de la API: ninguna URL de base completa.
for s in SATELITE MIXCOAC GUADALAJARA MONTERREY PUEBLA QUERETARO FORMULARIOS; do export ${s}_DATABASE_URL=; done
export DATABASE_URL=

# Candado: si alguna base (SIHOWIN o formularios) no es de pruebas, no se arranca nada.
for s in SATELITE MIXCOAC GUADALAJARA MONTERREY PUEBLA QUERETARO; do
  for t in SIHOWIN FORMULARIOS; do
    v=${s}_${t}_DB
    case "${!v}" in pruebas|prueba|PRUEBA) ;; *) echo "ABORTO: $v=${!v} no es una base de pruebas"; exit 1;; esac
  done
done

# Sin servicios externos de producción (Zoom, Meta/WhatsApp, HubSpot, correo, Authentik): credenciales vacías.
export ZOOM_CLIENT_ID= ZOOM_CLIENT_SECRET= ZOOM_ACCOUNT_ID= ZOOM_ACCESS_TOKEN= ZOOM_WEBHOOK_SECRET_TOKEN=
export HUBSPOT_API_TOKEN= WHATSAPP_ENABLED=false MAIL_PASSWORD= MAIL_SMTP_SERVER=127.0.0.1 MAIL_PORT=9 REINTENTO_CORREOS=0
export ZOOM_CC_CLIENT_ID= ZOOM_CC_CLIENT_SECRET= ZOOM_CC_ACCOUNT_ID= ZOOM_OAUTH_CLIENT_ID= ZOOM_OAUTH_CLIENT_SECRET=
export ENABLE_ZOOM_OAUTH=false ENABLE_AUTHENTIK_OAUTH=false AUTHENTIK_CLIENT_ID= AUTHENTIK_CLIENT_SECRET=
export ENABLE_META_GRAPH=false META_GRAPH_ACCESS_TOKEN= META_WABA_ID= ENABLE_WHATSAPP_SEND=false

for p in 1433 1434 1435 1436 1437 1438; do
  nc -z -G 2 127.0.0.1 $p 2>/dev/null || echo "aviso: el puerto $p del túnel no responde"
done

# API: ODBCSYSINI para que el Python de Anaconda encuentre el driver 18 de Homebrew.
( cd "$AXTE/db_sojasa" && ODBCSYSINI=/opt/homebrew/etc nohup uvicorn main:app --host 127.0.0.1 --port 8010 --reload \
    > "$LOG/api.log" 2>&1 & )

# Dashboard: escrituras a la API local; sin envíos de WhatsApp; la API de campañas apunta a un puerto vacío
# (en el .env es localhost:8000, que en esta Mac es otro proyecto).
( cd "$AXTE/sojasa-omnichannel-platform" && BASE_URL=http://localhost:3010 DB_SOJASA_BASE_URL=http://127.0.0.1:8010 \
    ENABLE_WHATSAPP_SEND=false OUTBOUND_CAMPAIGNS_BASE_URL=http://127.0.0.1:9 \
    nohup pnpm dev --port 3010 --host 127.0.0.1 > "$LOG/dashboard.log" 2>&1 & )

echo "API:       http://127.0.0.1:8010/docs   (log $LOG/api.log)"
echo "Dashboard: http://localhost:3010         (log $LOG/dashboard.log)"
