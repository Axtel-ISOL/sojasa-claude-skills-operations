"""Replica en el JSON del repo sojasa-zcc un cambio de texto hecho en Zoom.
Uso: python3 editar_skill_repo.py <json> <viejo_instr> <nuevo_instr> [<herramienta> <parametro> <viejo_desc> <nuevo_desc>]
Cambia rawText y solo los ops de texto de richText (no toca chips) y, si se indica, la descripción de un parámetro."""
import json, sys
f, viejo, nuevo = sys.argv[1:4]
tool = sys.argv[4:8] if len(sys.argv) >= 8 else None
j = json.load(open(f, encoding='utf-8'))
cambios = 0
if viejo:
    for sk in j['aiAgentVersionSkills']:
        ins = json.loads(sk['instructions'])
        lst = ins if isinstance(ins, list) else [ins]
        for it in lst:
            n = it['rawText'].count(viejo); cambios += n
            it['rawText'] = it['rawText'].replace(viejo, nuevo)
            rich = json.loads(it['richText'])
            for op in rich.get('ops', []):
                if isinstance(op.get('insert'), str) and viejo in op['insert']:
                    op['insert'] = op['insert'].replace(viejo, nuevo); cambios += 1
            it['richText'] = json.dumps(rich, ensure_ascii=False, separators=(',', ':'))
        sk['instructions'] = json.dumps(lst if isinstance(ins, list) else lst[0], ensure_ascii=False, separators=(',', ':'))
if tool:
    nombre, param, vd, nd = tool
    for t in j.get('toolId2Map', {}).values():
        if t.get('basicInfo', {}).get('name') != nombre: continue
        def recorrer(o):
            global cambios
            if isinstance(o, dict):
                if o.get('name') == param and isinstance(o.get('description'), str) and vd in o['description']:
                    o['description'] = o['description'].replace(vd, nd); cambios += 1
                for v in o.values(): recorrer(v)
            elif isinstance(o, list):
                for v in o: recorrer(v)
        recorrer(t)
open(f, 'w', encoding='utf-8').write(json.dumps(j, ensure_ascii=False, separators=(',', ':')))
print('cambios aplicados:', cambios)
