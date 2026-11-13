---
name: sojasa-impacto
description: Pipeline de monitoreo y reporte de impacto del asistente virtual Sojasa — baja los engagements de Zoom (voz y chat), agrega métricas por mes/día/hora y desenlaces, saca de SIHOWIN las citas del bot por sede (6 sedes por el túnel), genera gráficas y arma el deck PPTX ejecutivo. Úsala para "reporte de impacto", "cuántas citas agendó el bot", "conversaciones por día", "monitoreo diario/semanal del bot" o "deck para el cliente".
---

# Impacto y monitoreo del bot (kit de César Vázquez, adaptado a la Mac de Martin)

Todo es **solo lectura**. Los datos y salidas se escriben en `~/Developer/axtel/axte-v2/sojasa-impacto-datos/`
(cámbialo con `SOJASA_IMPACTO_OUT`), nunca dentro del plugin.

## Prerrequisitos
- Túnel arriba: `ssh -fN sql-tunnel` (127.0.0.1:1433–1438; 1433 es Satélite).
- `.env` del dashboard con `ZOOM_CC_*` y `DB_PASSWORD` (ya está); `az login` solo si se usa `run_satelite_azure.sh`.
- Python 3 con sqlalchemy, pyodbc, matplotlib, python-pptx, Pillow (ya instalados).

## Pipeline completo (reporte de impacto)
```bash
S=scripts   # relativo a esta skill
python3 $S/download_zva.py 2026-07-01 2026-10-07      # engagements ai_voice + ai_chat y mensajes por chat (API de Zoom)
python3 $S/aggregate.py                                # zva_aggregates.json, chat_msgs_agg.json
python3 $S/db_all.py 2026-07-01 2026-10-08            # citas del bot por sede (6 sedes por túnel) → db_aggregates.json
python3 $S/make_charts.py && python3 $S/build_deck.py # charts/ y el PPTX
```
`run_satelite_azure.sh` ejecuta la consulta de Satélite **dentro del contenedor de producción**; ya no hace falta
porque `db_all.py` incluye Satélite por el túnel. Dejarlo solo como respaldo y avisar a Martin antes de usarlo.

## Monitoreo diario (propuesta)
1. `download_zva.py <ayer> <ayer>` y `aggregate.py`: volumen por canal y hora, desenlaces (Containment / Escalation /
   nonEngagedDropOff), herramientas usadas.
2. `db_all.py <ayer> <hoy>`: citas creadas por el bot por sede, canceladas, confirmadas.
3. Logs de Azure (ver `sojasa-diagnostico`): errores 5xx, `Error creating smart appointment`, `No availability`.
4. Resumen corto con alertas: caída de volumen frente al promedio de 7 días, sede sin citas, errores repetidos.

## Cuidados
- Los textos de `make_charts.py` y `build_deck.py` están escritos para jul–sep 2026 (meses y narrativa fijos): ajustar
  `MESES`, `MES_LBL` y las tarjetas "antes/después" antes de reutilizarlos en otro periodo.
- Zoom retiene grabaciones ~30 días; el reporte de chats trae ~24 h de rezago.
- Nunca mostrar montos al cliente en el dashboard; al cliente solo folios SD.
