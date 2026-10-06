#!/usr/bin/env python3
"""
Huellas de un JSON de skill de Zoom AI Studio (export de sojasa-zcc), para comparar
contra lo que hay en Zoom con window.__huellas() de zoom_helpers.js.

Uso:  python3 huella_skill.py "ruta/a/Agendar_cita_whatsapp_v4.json"

Imprime, por skill, sha256[:16] del rawText de las instrucciones y el número de chips
(slot-tool / slot-tag) del richText, y la lista ordenada de herramientas con su huella.
Si al editar el JSON cambia el número de chips, se rompió el richText.
"""
import hashlib
import json
import sys


def sha(txt):
    return hashlib.sha256(txt.encode("utf-8")).hexdigest()[:16]


def contar_chips(rich):
    ops = (rich or {}).get("ops", []) if isinstance(rich, dict) else []
    n = 0
    for op in ops:
        ins = op.get("insert")
        if isinstance(ins, dict) and any(k.startswith("slot-") for k in ins):
            n += 1
    return n


def main():
    j = json.load(open(sys.argv[1], encoding="utf-8"))
    for sk in j.get("aiAgentVersionSkills", []):
        ins = sk.get("instructions")
        ins = json.loads(ins) if isinstance(ins, str) else (ins or {})
        if isinstance(ins, list):  # el export guarda una lista con un solo objeto {richText, rawText}
            ins = ins[0] if ins else {}
        rich = ins.get("richText")
        rich = json.loads(rich) if isinstance(rich, str) else rich
        print(f"skill {sk.get('name')!r}: rawText {sha(ins.get('rawText', ''))}  chips {contar_chips(rich)}")
    tools = sorted(t["basicInfo"]["name"] for t in (j.get("toolId2Map") or {}).values() if t.get("basicInfo"))
    print(f"tools {sha(json.dumps(tools, ensure_ascii=False, separators=(',', ':')))}: {', '.join(tools)}")


if __name__ == "__main__":
    main()
