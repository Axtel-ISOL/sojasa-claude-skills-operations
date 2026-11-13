#!/usr/bin/env python3
"""Agregados BD 5 sitios túnel: bot_mes, bot_dia, share 1ra vez, todas las citas ene–sep."""
import json, os, sys, time, re
from urllib.parse import quote_plus
sys.path.insert(0, "/Users/cesarvazquez/PycharmProjects/db_sojasa/venv/lib/python3.9/site-packages")
import logging; logging.disable(logging.CRITICAL)
from sqlalchemy import create_engine, text
PROD = {"mixcoac": (1434, "SIHOWINXE"), "guadalajara": (1435, "SIHOWIN"),
        "monterrey": (1436, "SIHOWINXE"), "puebla": (1437, "SIHOWIN"), "queretaro": (1438, "SIHOWINQ")}
env = open("/Users/cesarvazquez/PycharmProjects/sojasa-omnichannel-platform/.env").read()
PW = re.search(r'^DB_PASSWORD=(.*)$', env, re.M).group(1).strip()
BASE = os.path.dirname(os.path.abspath(__file__))
D, H = "2026-07-01", "2026-09-29"
res = {"sites": {}}
for site, (port, dbn) in PROD.items():
    s = {}
    for _ in range(3):
        try:
            url = f"mssql+pyodbc://alestraproductivo:{quote_plus(PW)}@127.0.0.1:{port}/{dbn}?driver=ODBC+Driver+18+for+SQL+Server&TrustServerCertificate=yes"
            c = create_engine(url, connect_args={"timeout": 25}).connect()
            q = lambda sql, **p: [dict(r._mapping) for r in c.execute(text(sql), p)]
            s["bot_mes"] = q("""SELECT FORMAT(FEC_REG,'yyyy-MM') AS mes, COUNT(*) AS total,
                SUM(CASE WHEN STATUS='C' THEN 1 ELSE 0 END) AS canceladas,
                SUM(CASE WHEN acudio_pac=1 THEN 1 ELSE 0 END) AS atendidas,
                SUM(CASE WHEN confirma_cita=1 THEN 1 ELSE 0 END) AS confirmadas
                FROM HPAGENDACITAS WHERE OPERADOR='ALESTRA' AND FEC_REG>=:d AND FEC_REG<:h
                GROUP BY FORMAT(FEC_REG,'yyyy-MM') ORDER BY mes""", d=D, h=H)
            s["bot_dia"] = q("""SELECT FORMAT(FEC_REG,'yyyy-MM-dd') AS dia, COUNT(*) AS n
                FROM HPAGENDACITAS WHERE OPERADOR='ALESTRA' AND FEC_REG>=:d AND FEC_REG<:h
                GROUP BY FORMAT(FEC_REG,'yyyy-MM-dd') ORDER BY dia""", d=D, h=H)
            s["share_1ravez_mes"] = q("""SELECT FORMAT(a.FEC_REG,'yyyy-MM') AS mes,
                CASE WHEN a.OPERADOR='ALESTRA' THEN 'bot' ELSE 'otros' END AS quien, COUNT(*) AS n
                FROM HPAGENDACITAS a JOIN HPTIPO_CITA t ON a.ID_CITA=t.ID_CITA
                WHERE a.FEC_REG>=:d AND a.FEC_REG<:h AND t.PRIMERA_VEZ=1
                GROUP BY FORMAT(a.FEC_REG,'yyyy-MM'), CASE WHEN a.OPERADOR='ALESTRA' THEN 'bot' ELSE 'otros' END""", d=D, h=H)
            s["todas_mes"] = q("""SELECT FORMAT(a.FEC_REG,'yyyy-MM') AS mes,
                CASE WHEN a.OPERADOR='ALESTRA' THEN 'bot' ELSE 'otros' END AS quien, COUNT(*) AS n
                FROM HPAGENDACITAS a WHERE a.FEC_REG>='2026-01-01' AND a.FEC_REG<:h
                GROUP BY FORMAT(a.FEC_REG,'yyyy-MM'), CASE WHEN a.OPERADOR='ALESTRA' THEN 'bot' ELSE 'otros' END""", h=H)
            c.close(); print(site, "ok", flush=True); break
        except Exception as e:
            print(site, "retry", type(e).__name__, flush=True); time.sleep(3)
    res["sites"][site] = s
json.dump(res, open(f"{BASE}/db_aggregates.json", "w"), default=str)
print("WROTE db_aggregates.json")
