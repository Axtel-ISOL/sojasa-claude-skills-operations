"""Arma la versión nueva de una skill exportada cuyos parámetros "path" no están en la URL de su herramienta.

Zoom descarta un parámetro de ruta si la URL no tiene su {marcador}: no llega a la API ni en la ruta ni en
el body. Así llegaba vacía la reagenda del agente de voz de pacientes existentes (reagendar_cita,
26/10/2026). En PUT/PATCH los parámetros van en el body (Zoom también descarta los de query).

Uso: python3 parametros_ruta_a_body.py <export.json> <salida.json> <sufijo> [<opcional> ...]
  - mueve al body los parámetros "path" sin marcador en la URL, en todas las herramientas;
  - renombra la skill y sus herramientas con el sufijo (una herramienta solo puede estar en una skill);
  - marca como opcionales los parámetros que se listen después del sufijo.
Formato compacto, como el resto de los JSON del repo sojasa-zcc.
"""
import json
import re
import sys

entrada, salida, sufijo, *opcionales = sys.argv[1:]
d = json.load(open(entrada, encoding="utf-8"))
nombres = {}
for tid, t in d["toolId2Map"].items():
    h = t["httpConfig"]
    marcadores = set(re.findall(r"\{(\w+)\}", h["basicInfo"]["url"]))
    for p in h["requestParameterList"]:
        if p.get("location") == "path" and p["name"] not in marcadores:
            p["location"] = "body"
            print(f"{t['basicInfo']['name']}: {p['name']} path -> body")
        if p["name"] in opcionales:
            p["required"] = False
            print(f"{t['basicInfo']['name']}: {p['name']} opcional")
    nombres[tid] = t["basicInfo"]["name"] + sufijo
    t["basicInfo"]["name"] = nombres[tid]

for sk in d["aiAgentVersionSkills"]:
    sk["name"] += sufijo
    ins = json.loads(sk["instructions"])
    for it in ins if isinstance(ins, list) else [ins]:
        rich = json.loads(it["richText"])
        for op in rich.get("ops", []):
            chip = op.get("insert", {}).get("slot-tool") if isinstance(op.get("insert"), dict) else None
            if chip and chip.get("id") in nombres:
                chip["name"] = nombres[chip["id"]]
        it["richText"] = json.dumps(rich, ensure_ascii=False, separators=(",", ":"))
    sk["instructions"] = json.dumps(ins, ensure_ascii=False, separators=(",", ":"))

open(salida, "w", encoding="utf-8").write(json.dumps(d, ensure_ascii=False, separators=(",", ":")))
print("ok", salida, "| skill", d["aiAgentVersionSkills"][0]["name"], "| herramientas", list(nombres.values()))
