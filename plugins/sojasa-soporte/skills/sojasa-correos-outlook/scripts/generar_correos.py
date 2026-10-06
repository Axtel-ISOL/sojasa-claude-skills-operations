#!/usr/bin/env python3
"""
Convierte los correos que pega Martin (bloques "RF…|SD…" o "IM…|SD…") en
asunto + HTML listos para crear borradores en Outlook con outlook_helpers.js.

Uso:
    python3 generar_correos.py pegado.txt [carpeta_salida]

Entrada (tal como la pega Martin; acepta varios bloques seguidos):

    RF0001615152 | SD0005734230
    1. Correo al cliente
    Para: Carlos Eduardo Hernández Nava — sist2.mex@centrodelacolumnavertebral.com.mx
    Asunto: Respuesta a reporte — Bot agenda a paciente existente … (ID YwqkyrJRQgCQ-8yLL9J3sQ)
    Buen día Carlos Eduardo,
    Concluimos el análisis del caso que nos reportó. Le comparto el resultado.
    Lo que ocurrió. …
    * viñeta
    1. lista numerada
    Sucursal<TAB>Médico          ← filas separadas por tabulador = tabla
    Quedo al pendiente de cualquier duda.
    Saludos cordiales,

Salida en carpeta_salida (por defecto ./salida_correos):
    correos.json        lista con sd, interno, subject, html, texto y avisos
    lote_01.js, …       `window.__Q = [...]` con 4 correos por lote, para pegar
                        en la página de Outlook (ver SKILL.md)

Reglas que aplica:
  * El asunto lleva SIEMPRE el ID SD del cliente después de "Respuesta a reporte",
    "Respuesta a solicitud" o "Reporte". Los IDs RF/IM son internos: nunca van
    al cliente (se quitan del asunto y se avisa si aparecen en el cuerpo).
  * Si el texto viene cortado ("Quedo al pendiente d") o le falta
    "Saludos cordiales,", lo completa y lo reporta como aviso.
  * Avisa (no corrige) frases a revisar: saludo sin nombre, "siguiente
    despliegue" (¿ya está en producción?), cuerpos idénticos entre correos,
    otro SD en el asunto.
"""
import html
import json
import os
import re
import sys

CIERRE = "Quedo al pendiente de cualquier duda."
DESPEDIDA = "Saludos cordiales,"
PREFIJOS = ("Respuesta a reporte", "Respuesta a solicitud", "Reporte")
RE_ENCABEZADO = re.compile(r"^\s*(?:((?:RF|IM)\d{6,})\s*\|\s*(SD\d{6,})|(SD\d{6,})\s*\|\s*((?:RF|IM)\d{6,})|(SD\d{6,}))\s*$")
RE_INTERNO = re.compile(r"\b(?:RF|IM)\d{6,}\b")
RE_SD = re.compile(r"\bSD\d{6,}\b")
# Secciones de otros entregables que pueden venir pegadas después del correo
RE_OTRA_SECCION = re.compile(r"^\s*(?:\d\.\s*)?(Comunicaci[oó]n con (el )?cliente|Log t[eé]cnico|Comunicaci[oó]n de [Vv]alidaci[oó]n|Validaci[oó]n y [Cc]ierre)\b")


def esc(t):
    return html.escape(t, quote=False)


def negrita_inicial(texto, es_vineta):
    """Pone en negritas la etiqueta inicial ("Lo que ocurrió.", "Filtros:")."""
    i_colon = texto.find(": ")
    m = re.match(r"^(.+?\.)\s", texto)
    i_punto = m.end(1) if m else -1
    if i_colon != -1 and (i_punto == -1 or i_colon < i_punto):
        etiqueta = texto[:i_colon]
        if len(etiqueta.split()) <= 5 or "(desde" in etiqueta:
            return f"<b>{esc(etiqueta)}:</b>{esc(texto[i_colon + 1:])}"
    if m:
        etiqueta = m.group(1)
        if len(etiqueta.split()) <= (8 if es_vineta else 6) and not etiqueta.endswith((" Dr.", " Dra.")):
            return f"<b>{esc(etiqueta)}</b>{esc(texto[i_punto:])}"
    # párrafo corto que es solo un título ("Correcciones aplicadas.", "Recomendaciones.")
    if not es_vineta and ((texto.endswith(".") and len(texto.split()) <= 3) or (texto.endswith(":") and len(texto.split()) <= 9)) \
            and not texto.startswith(("Quedo", "Le ofrecemos", "Las tres", "En cuanto", "Buen día")):
        return f"<b>{esc(texto)}</b>"
    return esc(texto)


def es_fila_tabla(linea):
    return "\t" in linea or linea.lstrip().startswith("|")


def celdas(linea):
    l = linea.strip()
    if l.startswith("|"):
        return [c.strip() for c in l.strip("|").split("|")]
    return [c.strip() for c in l.split("\t")]


def cuerpo_html(lineas):
    """Párrafos como <div> con una línea en blanco entre ellos (así los pinta Outlook)."""
    out, i = [], 0
    blanco = "<div><br></div>"
    while i < len(lineas):
        l = lineas[i].strip()
        if re.match(r"^[*•\-] ", l):
            items = []
            while i < len(lineas) and re.match(r"^[*•\-] ", lineas[i].strip()):
                items.append(negrita_inicial(lineas[i].strip()[2:].strip(), True)); i += 1
            out.append("<ul>" + "".join(f"<li>{x}</li>" for x in items) + "</ul>" + blanco)
            continue
        if re.match(r"^\d+\. ", l):
            items = []
            while i < len(lineas) and re.match(r"^\d+\. ", lineas[i].strip()):
                items.append(negrita_inicial(re.sub(r"^\d+\. ", "", lineas[i].strip()), True)); i += 1
            out.append("<ol>" + "".join(f"<li>{x}</li>" for x in items) + "</ol>" + blanco)
            continue
        if es_fila_tabla(lineas[i]):
            filas = []
            while i < len(lineas) and es_fila_tabla(lineas[i]):
                c = celdas(lineas[i]); i += 1
                if all(re.fullmatch(r":?-{2,}:?", x) for x in c if x):
                    continue  # separador de tabla markdown |---|---|
                filas.append(c)
            td = "border:1px solid #999999;padding:4px 10px;text-align:left"
            cab = "".join(f'<th style="{td}">{esc(c)}</th>' for c in filas[0])
            resto = "".join("<tr>" + "".join(f'<td style="{td}">{esc(c)}</td>' for c in f) + "</tr>" for f in filas[1:])
            out.append(f'<table style="border-collapse:collapse"><tr>{cab}</tr>{resto}</table>' + blanco)
            continue
        if l.startswith("Buen día") or l == DESPEDIDA:
            out.append(f"<div>{esc(l)}</div>" + blanco)
        else:
            out.append(f"<div>{negrita_inicial(l, False)}</div>" + blanco)
        i += 1
    return "".join(out)


def asunto_con_sd(asunto, sd, avisos):
    otros = [x for x in RE_SD.findall(asunto) if x != sd]
    if otros:
        avisos.append(f"El asunto traía otro SD ({', '.join(otros)}); se quitó. Confirmar con Martin.")
        for x in otros:
            asunto = re.sub(r"\s*\(?\b" + x + r"\b\)?", "", asunto)
    if RE_INTERNO.search(asunto):
        avisos.append("El asunto traía un ID interno RF/IM; se quitó.")
        asunto = re.sub(r"\s*\(?\b(?:RF|IM)\d{6,}\b\)?", "", asunto)
    asunto = re.sub(r"\s+", " ", asunto).strip()
    if sd in asunto:
        return asunto
    for pref in PREFIJOS:
        if asunto.startswith(pref + " — ") or asunto.startswith(pref + " - "):
            return f"{pref} {sd} — " + asunto[len(pref) + 3:].strip()
        if asunto.startswith(pref + ":"):
            return f"{pref} {sd} — " + asunto[len(pref) + 1:].strip()
    avisos.append("El asunto no empieza con 'Respuesta a reporte —'; se antepuso.")
    return f"Respuesta a reporte {sd} — {asunto}"


def normalizar(texto):
    texto = texto.replace(" ", "\n").replace("\r\n", "\n").replace("\r", "\n")
    lineas = []
    for l in texto.split("\n"):
        if re.match(r"^\s*</?pasted_content\b", l):
            continue
        lineas.append(l.rstrip())
    return lineas


def partir_bloques(lineas):
    bloques, actual = [], None
    for l in lineas:
        m = RE_ENCABEZADO.match(l)
        if m:
            g = m.groups()
            interno, sd = (g[0], g[1]) if g[1] else (g[3], g[2]) if g[2] else (None, g[4])
            actual = {"interno": interno, "sd": sd, "lineas": []}
            bloques.append(actual)
        elif actual is not None:
            actual["lineas"].append(l)
    return bloques


def procesar(bloque):
    avisos, asunto, cuerpo, en_cuerpo = [], None, [], False
    for l in bloque["lineas"]:
        if not en_cuerpo:
            if "Asunto:" in l:
                asunto = l.split("Asunto:", 1)[1].strip()
                en_cuerpo = True
            continue
        if RE_OTRA_SECCION.match(l):
            break
        if l.strip():
            cuerpo.append(l)
    if asunto is None:
        raise ValueError(f"{bloque['sd']}: no encontré la línea 'Asunto:'")
    if not cuerpo:
        raise ValueError(f"{bloque['sd']}: el cuerpo está vacío")

    # cierre cortado o faltante
    ultima = cuerpo[-1].strip()
    if ultima != DESPEDIDA:
        if CIERRE.startswith(ultima) and ultima != CIERRE:
            avisos.append(f"Texto cortado al final ('{ultima}'); se completó con '{CIERRE}' y '{DESPEDIDA}'.")
            cuerpo[-1] = CIERRE
        elif not re.search(r"[.,:;)?!»”]$", ultima):
            avisos.append(f"La última línea parece cortada: '{ultima[-60:]}'. Revisar.")
        avisos.append(f"Faltaba '{DESPEDIDA}'; se agregó.")
        cuerpo.append(DESPEDIDA)

    texto = "\n".join(cuerpo)
    if not cuerpo[0].startswith("Buen día"):
        avisos.append("El cuerpo no empieza con 'Buen día …'.")
    elif cuerpo[0].strip() == "Buen día,":
        avisos.append("Saludo sin nombre ('Buen día,'): agregar el nombre de quien reportó si se conoce.")
    if RE_INTERNO.search(texto):
        avisos.append("¡El cuerpo menciona un ID interno RF/IM! Quitarlo antes de crear el borrador.")
    if re.search(r"(siguiente|pr[oó]ximo) despliegue|sale a producci[oó]n|saldr[aá] a producci[oó]n", texto, re.I):
        avisos.append("Dice que la corrección 'sale a producción con el siguiente despliegue': verificar si ya está en producción.")

    sd = bloque["sd"]
    return {
        "sd": sd,
        "interno": bloque["interno"],
        "subject": asunto_con_sd(asunto, sd, avisos),
        "html": cuerpo_html(cuerpo),
        "texto": texto,
        "avisos": avisos,
    }


def main():
    if len(sys.argv) < 2:
        print(__doc__)
        sys.exit(1)
    entrada = sys.argv[1]
    salida = sys.argv[2] if len(sys.argv) > 2 else "salida_correos"
    os.makedirs(salida, exist_ok=True)

    bloques = partir_bloques(normalizar(open(entrada, encoding="utf-8").read()))
    if not bloques:
        sys.exit("No encontré encabezados 'RF…|SD…' / 'IM…|SD…' / 'SD…'.")
    correos = [procesar(b) for b in bloques]

    vistos = {}
    for c in correos:
        if c["sd"] in vistos:
            c["avisos"].append(f"SD repetido (ya venía en el correo #{vistos[c['sd']]}).")
        vistos.setdefault(c["sd"], correos.index(c) + 1)
    por_cuerpo = {}
    for c in correos:
        cuerpo = re.sub(r"^Buen día[^\n]*\n", "", c["texto"])
        if cuerpo in por_cuerpo:
            c["avisos"].append(f"Mismo texto que {por_cuerpo[cuerpo]} (¿reporte duplicado?).")
        else:
            por_cuerpo[cuerpo] = c["sd"]

    json.dump(correos, open(os.path.join(salida, "correos.json"), "w", encoding="utf-8"), ensure_ascii=False, indent=1)
    for n, i in enumerate(range(0, len(correos), 4), 1):
        lote = [{"subject": c["subject"], "html": c["html"]} for c in correos[i:i + 4]]
        with open(os.path.join(salida, f"lote_{n:02d}.js"), "w", encoding="utf-8") as fh:
            fh.write("window.__Q = " + json.dumps(lote, ensure_ascii=False) + ";\n")

    print(f"{len(correos)} correos → {salida}/correos.json y {salida}/lote_*.js\n")
    for n, c in enumerate(correos, 1):
        print(f"{n:2d}. {c['subject']}")
        for a in c["avisos"]:
            print(f"      ⚠ {a}")


if __name__ == "__main__":
    main()
