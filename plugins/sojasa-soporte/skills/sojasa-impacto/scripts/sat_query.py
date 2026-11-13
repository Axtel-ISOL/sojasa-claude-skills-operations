import json
from sqlalchemy import text
from app.core.database import get_site_db
db = next(get_site_db('satelite'))
def q(sql, **p):
    return [dict(r._mapping) for r in db.execute(text(sql), p)]
D,H = '2026-07-01','2026-09-29'
out = {}
out['bot_mes'] = q("""SELECT FORMAT(FEC_REG,'yyyy-MM') AS mes, COUNT(*) AS total,
 SUM(CASE WHEN STATUS='C' THEN 1 ELSE 0 END) AS canceladas,
 SUM(CASE WHEN acudio_pac=1 THEN 1 ELSE 0 END) AS atendidas,
 SUM(CASE WHEN confirma_cita=1 THEN 1 ELSE 0 END) AS confirmadas
 FROM HPAGENDACITAS WHERE OPERADOR='ALESTRA' AND FEC_REG>=:d AND FEC_REG<:h
 GROUP BY FORMAT(FEC_REG,'yyyy-MM') ORDER BY mes""", d=D, h=H)
out['bot_dia'] = q("""SELECT FORMAT(FEC_REG,'yyyy-MM-dd') AS dia, COUNT(*) AS n FROM HPAGENDACITAS
 WHERE OPERADOR='ALESTRA' AND FEC_REG>=:d AND FEC_REG<:h GROUP BY FORMAT(FEC_REG,'yyyy-MM-dd') ORDER BY dia""", d=D, h=H)
out['share_1ravez_mes'] = q("""SELECT FORMAT(a.FEC_REG,'yyyy-MM') AS mes,
 CASE WHEN a.OPERADOR='ALESTRA' THEN 'bot' ELSE 'otros' END AS quien, COUNT(*) AS n
 FROM HPAGENDACITAS a JOIN HPTIPO_CITA t ON a.ID_CITA=t.ID_CITA
 WHERE a.FEC_REG>='2026-01-01' AND a.FEC_REG<:h AND t.PRIMERA_VEZ=1
 GROUP BY FORMAT(a.FEC_REG,'yyyy-MM'), CASE WHEN a.OPERADOR='ALESTRA' THEN 'bot' ELSE 'otros' END""", h=H)
out['todas_mes'] = q("""SELECT FORMAT(a.FEC_REG,'yyyy-MM') AS mes,
 CASE WHEN a.OPERADOR='ALESTRA' THEN 'bot' ELSE 'otros' END AS quien, COUNT(*) AS n
 FROM HPAGENDACITAS a WHERE a.FEC_REG>='2026-01-01' AND a.FEC_REG<:h
 GROUP BY FORMAT(a.FEC_REG,'yyyy-MM'), CASE WHEN a.OPERADOR='ALESTRA' THEN 'bot' ELSE 'otros' END""", h=H)
payload = json.dumps(out, default=str)
import base64 as _b
enc = _b.b64encode(payload.encode()).decode()
for i in range(0, len(enc), 120):
    print("SATB64:" + enc[i:i+120])
print("SATB64_FIN")
