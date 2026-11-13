#!/usr/bin/env python3
"""
Helper de consulta a la BASE DE DATOS DE PRODUCCIÓN de SOJASA (SIHOWIN).

Credenciales: el usuario es `alestraproductivo`. La CONTRASEÑA NO está hardcodeada:
se lee de la variable de entorno SOJASA_PROD_DB_PASSWORD (o se pasa con --password).
Ej:  export SOJASA_PROD_DB_PASSWORD='...'   (o:  source vm.env si la guardas ahí)

PROD ≠ DEV. La config de la app (`app/core/db_config.py`) usa la base `pruebas`
(usuario `alestra`) = ambiente DEV/ISOL, que NO tiene los datos de PROD. Las citas
reales viven en SIHOWINXE / SIHOWIN / SIHOWINQ con el usuario alestraproductivo.

Uso:
  python prod_db.py --site mixcoac --sql "SELECT TOP 5 CVE_CITA,DESC_PAC,TEL_PAC FROM HPAGENDACITAS ORDER BY FEC_REG DESC"
  python prod_db.py --site satelite --phone 5553396430      # atajo: citas recientes por teléfono
  python prod_db.py --all-sites --phone 8343570798          # busca el teléfono en las 6 sucursales
"""
import argparse, logging, os, sys, time
from urllib.parse import quote_plus

logging.disable(logging.CRITICAL)
from sqlalchemy import create_engine, text

USER = "alestraproductivo"
DRIVER = "ODBC+Driver+18+for+SQL+Server"

# (host, port, sihowin_db). formularios siempre se llama 'formularios'.
# OJO: satélite es IP DIRECTA y a veces va intermitente (timeouts) -> usar retry.
PROD = {
    "satelite":    ("200.188.55.138", 1433, "SIHOWINXE"),
    "mixcoac":     ("127.0.0.1", 1434, "SIHOWINXE"),
    "guadalajara": ("127.0.0.1", 1435, "SIHOWIN"),
    "monterrey":   ("127.0.0.1", 1436, "SIHOWINXE"),
    "puebla":      ("127.0.0.1", 1437, "SIHOWIN"),
    "queretaro":   ("127.0.0.1", 1438, "SIHOWINQ"),
}
CLINICA_ID = {1: "guadalajara", 2: "mixcoac", 3: "monterrey", 4: "puebla", 5: "queretaro", 6: "satelite"}


def get_password(arg_pw):
    pw = arg_pw or os.environ.get("SOJASA_PROD_DB_PASSWORD")
    if not pw:
        sys.exit("ERROR: define SOJASA_PROD_DB_PASSWORD (o pasa --password). No está hardcodeada por seguridad.")
    return pw


def connect(site, pw, db_kind="sihowin", attempts=4):
    host, port, sdb = PROD[site]
    db = "formularios" if db_kind == "formularios" else sdb
    url = f"mssql+pyodbc://{USER}:{quote_plus(pw)}@{host}:{port}/{db}?driver={DRIVER}&TrustServerCertificate=yes"
    last = None
    for k in range(attempts):
        try:
            return create_engine(url, connect_args={"timeout": 35}).connect()
        except Exception as e:  # satélite IP directa puede fallar; reintentar
            last = e
            time.sleep(3)
    raise last


def run(site, sql, pw, db_kind="sihowin"):
    with connect(site, pw, db_kind) as c:
        rows = c.execute(text(sql)).fetchall()
        return [dict(r._mapping) for r in rows]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--site", choices=list(PROD))
    ap.add_argument("--all-sites", action="store_true")
    ap.add_argument("--sql")
    ap.add_argument("--phone", help="atajo: citas recientes por teléfono")
    ap.add_argument("--formularios", action="store_true", help="consultar la BD formularios (ENCUESTA, etc.)")
    ap.add_argument("--password")
    a = ap.parse_args()
    pw = get_password(a.password)
    db_kind = "formularios" if a.formularios else "sihowin"

    if a.phone:
        a.sql = ("SELECT TOP 8 CVE_CITA,CVE_MEDICO,FEC_INI,FEC_REG,DESC_PAC,APE_PAT_PAC,TEL_PAC,STATUS,OBSERVACIONES "
                 f"FROM HPAGENDACITAS WHERE TEL_PAC LIKE '%{a.phone}%' ORDER BY FEC_REG DESC")
    if not a.sql:
        sys.exit("ERROR: pasa --sql o --phone")

    sites = list(PROD) if a.all_sites else [a.site or sys.exit("ERROR: pasa --site o --all-sites")]
    for s in sites:
        try:
            rows = run(s, a.sql, pw, db_kind)
            print(f"\n=== {s}/{PROD[s][2] if db_kind=='sihowin' else 'formularios'}: {len(rows)} fila(s) ===")
            for r in rows:
                print("  " + " | ".join(f"{k}={(v.strip() if isinstance(v,str) else v)}" for k, v in r.items()))
        except Exception as e:
            print(f"  {s}: ERROR {str(e)[:80]}")


if __name__ == "__main__":
    main()
