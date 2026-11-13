#!/usr/bin/env python3
"""Convierte la nota de un ticket (texto plano por stdin) en los 4 archivos que se pegan en el Service Manager.

Uso: nota_texto IM000... | python3 -I nota_a_archivos.py IM000... [carpeta]
Genera <carpeta>/<IM>-cliente.txt, -log.txt, -cierre.txt, -comentarios.txt y <IM>-meta.json
(contacto, correo, SD). Avisa si el log trae patrones con forma de SQL (el WAF del SM los rechaza).
"""
import json
import re
import sys
from pathlib import Path

im = sys.argv[1]
carpeta = Path(sys.argv[2] if len(sys.argv) > 2 else "/tmp/sojasa-cap")
texto = sys.stdin.read()
lineas = [l.rstrip() for l in texto.splitlines()]

# título: "IM... | SD..."
m = re.search(r"((?:IM|RF)\d{10})\s*\|\s*(SD\d{10})", texto)
sd = m.group(2) if m else ""

# secciones numeradas "1. ...", "2. ...", "3. ...", "4. ..."
idx = {}
for i, l in enumerate(lineas):
    mm = re.match(r"^\s*([1-4])\.\s", l)
    if mm and int(mm.group(1)) not in idx:
        idx[int(mm.group(1))] = i
def seccion(n):
    if n not in idx:
        return ""
    fin = min([v for k, v in idx.items() if k > n], default=len(lineas))
    cuerpo = lineas[idx[n] + 1:fin]
    # quitar líneas vacías al inicio/fin
    while cuerpo and not cuerpo[0].strip():
        cuerpo.pop(0)
    while cuerpo and not cuerpo[-1].strip():
        cuerpo.pop()
    return "\n".join(cuerpo)

correo_sec = seccion(1)
mp = re.search(r"Para:\s*(.+?)\s*[—\-–]\s*([\w.+-]+@[\w.-]+)", correo_sec)
contacto = mp.group(1).strip() if mp else ""
email = mp.group(2).strip() if mp else ""

com = seccion(2).strip()
log = seccion(3).strip()
cierre = seccion(4).strip()

SEP = "_" * 75

def plantilla_cliente():
    return f"***  Nombre del contacto del cliente ***\n\n{contacto}\n{email}\n\n*** Asunto ***\n\n{com}\n{SEP}\n"

def plantilla_cierre():
    return f"*** Nombre del contacto del cliente con quien se valida ***\n\n{contacto}\n{email}\n\n*** Resultado de la interacción con el cliente ***\n\n{cierre}\n{SEP}\n"

def plantilla_log():
    return f"{log}\n{SEP}\n"

carpeta.mkdir(parents=True, exist_ok=True)
(carpeta / f"{im}-cliente.txt").write_text(plantilla_cliente(), encoding="utf-8")
(carpeta / f"{im}-log.txt").write_text(plantilla_log(), encoding="utf-8")
(carpeta / f"{im}-cierre.txt").write_text(plantilla_cierre(), encoding="utf-8")
(carpeta / f"{im}-comentarios.txt").write_text(com.replace("\n", " ") + "\n", encoding="utf-8")
(carpeta / f"{im}-meta.json").write_text(json.dumps({"im": im, "sd": sd, "contacto": contacto, "email": email}, ensure_ascii=False, indent=1), encoding="utf-8")

# avisos de SQL
sospechosos = []
for pat in [r"\bINSERT\b", r"\bSELECT\b", r"\bWHERE\b", r"\bUPDATE\b", r"\bDELETE\b", r"\bDROP\b", r"\bUNION\b", r"=\s*'", r"=\s*:", r"<script", r"\bEXEC\b"]:
    for mm in re.finditer(pat, log, flags=re.I):
        ini = max(0, mm.start() - 40); fin = min(len(log), mm.end() + 40)
        sospechosos.append(log[ini:fin].replace("\n", " "))
print(json.dumps({"im": im, "sd": sd, "contacto": contacto, "email": email,
                  "len": {"cliente": len(com), "log": len(log), "cierre": len(cierre)},
                  "sql_sospechoso": sospechosos}, ensure_ascii=False, indent=1))
